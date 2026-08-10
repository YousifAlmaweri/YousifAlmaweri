import Foundation
import WatchConnectivity

/// Keeps water entries and settings in sync between the iPhone and the
/// Watch. Runs on both platforms — WCSession is available in both
/// UIKit/SwiftUI-on-iOS and WatchKit-on-watchOS.
///
/// Sync strategy:
/// - `transferUserInfo` for individual water entries: queued and delivered
///   in the background even if the peer isn't reachable right now (e.g.
///   Watch off-wrist, iPhone in your pocket across the room).
/// - `updateApplicationContext` for settings: only the latest value matters,
///   so overwrite-in-place is correct and avoids replaying stale edits.
@MainActor
public final class WatchConnectivityBridge: NSObject {
    public static let shared = WatchConnectivityBridge()

    /// Set by the app at launch so incoming entries can be merged into the
    /// on-device store and incoming settings can trigger a reschedule.
    public var onEntryReceived: ((UUID, Date, Int, String) -> Void)?
    public var onSettingsReceived: ((HydrationSettings) -> Void)?

    private override init() {
        super.init()
    }

    public func activate() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    public func sendEntry(id: UUID, date: Date, amountML: Int, source: String) {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated else { return }
        let payload: [String: Any] = [
            "kind": "entry",
            "id": id.uuidString,
            "date": date.timeIntervalSince1970,
            "amountML": amountML,
            "source": source
        ]
        WCSession.default.transferUserInfo(payload)
    }

    public func sendSettings(_ settings: HydrationSettings) {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated else { return }
        guard let data = try? JSONEncoder().encode(settings) else { return }
        try? WCSession.default.updateApplicationContext([
            "kind": "settings",
            "payload": data
        ])
    }
}

extension WatchConnectivityBridge: WCSessionDelegate {
    public nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {}

    #if os(iOS)
    public nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}
    public nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
    #endif

    public nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        guard userInfo["kind"] as? String == "entry",
              let idString = userInfo["id"] as? String,
              let id = UUID(uuidString: idString),
              let timestamp = userInfo["date"] as? TimeInterval,
              let amountML = userInfo["amountML"] as? Int,
              let source = userInfo["source"] as? String
        else { return }
        let date = Date(timeIntervalSince1970: timestamp)
        Task { @MainActor in
            self.onEntryReceived?(id, date, amountML, source)
        }
    }

    public nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any] = [:]) {
        guard applicationContext["kind"] as? String == "settings",
              let data = applicationContext["payload"] as? Data,
              let settings = try? JSONDecoder().decode(HydrationSettings.self, from: data)
        else { return }
        Task { @MainActor in
            self.onSettingsReceived?(settings)
        }
    }
}
