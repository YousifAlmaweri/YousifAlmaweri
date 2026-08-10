import Foundation
import SwiftData

@Model
public final class WaterEntry {
    @Attribute(.unique) public var id: UUID
    public var date: Date
    public var amountML: Int
    /// Which device logged it — useful for debugging sync, shown nowhere critical.
    public var source: String

    public init(id: UUID = UUID(), date: Date = Date(), amountML: Int, source: String) {
        self.id = id
        self.date = date
        self.amountML = amountML
        self.source = source
    }
}

public extension Array where Element == WaterEntry {
    func total(on day: Date = Date(), calendar: Calendar = .current) -> Int {
        filter { calendar.isDate($0.date, inSameDayAs: day) }
            .reduce(0) { $0 + $1.amountML }
    }
}
