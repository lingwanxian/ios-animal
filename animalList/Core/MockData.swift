import Foundation

enum MockData {
    static let animals: [Animal] = [
        Animal(id: UUID(), serverId: 1, name: "Fox", symbol: "hare.fill"),
        Animal(id: UUID(), serverId: 2, name: "Cat", symbol: "pawprint.fill"),
        Animal(id: UUID(), serverId: 3, name: "Koala", symbol: "leaf.fill"),
        Animal(id: UUID(), serverId: 4, name: "Panda", symbol: "pawprint.fill"),
        Animal(id: UUID(), serverId: 5, name: "Dog", symbol: "tortoise.fill")
    ]

    static let schedule: [ScheduleItem] = [
        ScheduleItem(
            id: UUID(),
            serverId: nil,
            title: "Morning workout",
            note: "30 min run",
            startAt: Date(),
            endAt: nil,
            isAllDay: false,
            isCompleted: false
        )
    ]

    static let anniversaries: [AnniversaryItem] = [
        AnniversaryItem(
            id: UUID(),
            serverId: 1,
            name: "Birthday",
            targetDate: Calendar.current.date(byAdding: .day, value: 26, to: Date()) ?? Date(),
            type: "birthday",
            note: "Prepare cake",
            remindRule: "before_1d",
            countdownText: "in 26 days"
        )
    ]
}
