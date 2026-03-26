import Foundation

enum TimelineScale: String, CaseIterable, Identifiable {
    case day
    case month
    case year

    var id: String { rawValue }

    var title: String {
        switch self {
        case .day: return "Day"
        case .month: return "Month"
        case .year: return "Year"
        }
    }

    static func fromZoom(_ zoom: Double) -> TimelineScale {
        if zoom < 0.8 { return .year }
        if zoom < 1.6 { return .month }
        return .day
    }

    var zoomHint: String {
        switch self {
        case .day: return "Fine"
        case .month: return "Medium"
        case .year: return "Overview"
        }
    }
}

struct Animal: Identifiable, Hashable {
    let id: UUID
    let serverId: Int?
    let name: String
    let symbol: String
}

struct ScheduleItem: Identifiable, Hashable {
    let id: UUID
    let serverId: Int?
    var title: String
    var note: String
    var startAt: Date
    var endAt: Date?
    var isAllDay: Bool
    var isCompleted: Bool

    var timeLabel: String {
        let formatter = DateFormatter()
        formatter.dateFormat = isAllDay ? "yyyy-MM-dd" : "MM-dd HH:mm"
        return formatter.string(from: startAt)
    }
}

struct AnniversaryItem: Identifiable, Hashable {
    let id: UUID
    let serverId: Int
    var name: String
    var targetDate: Date
    var type: String
    var note: String
    var remindRule: String
    var countdownText: String
}

struct PrepItem: Identifiable, Hashable {
    let id: UUID
    let serverId: Int
    var anniversaryServerId: Int
    var title: String
    var content: String
    var status: String
    var updatedAt: Date?

    var isDone: Bool { status == "done" }
}

struct FunSessionItem: Identifiable, Hashable {
    let id: UUID
    let serverId: Int?
    let mode: String
    let text: String
}

struct FunRecordItem: Identifiable, Hashable {
    let id: UUID
    var nameOrTitle: String
    var note: String
    var color: String?
    var createdAt: Date
    var imageData: Data?
}
