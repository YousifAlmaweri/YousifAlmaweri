import SwiftUI

/// Shared progress ring used by the iOS app, the iOS widget, the Watch app,
/// and the Watch complication so they all look and behave the same.
public struct ProgressRing: View {
    public let progress: Double // 0...1
    public let lineWidth: CGFloat
    public let tint: Color

    public init(progress: Double, lineWidth: CGFloat = 14, tint: Color = .cyan) {
        self.progress = min(max(progress, 0), 1)
        self.lineWidth = lineWidth
        self.tint = tint
    }

    public var body: some View {
        ZStack {
            Circle()
                .stroke(tint.opacity(0.2), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.4), value: progress)
        }
    }
}

public extension Int {
    /// "1250ml" / "1.3L" style formatting for display.
    var mlDisplay: String {
        self >= 1000 ? String(format: "%.1fL", Double(self) / 1000) : "\(self)ml"
    }
}
