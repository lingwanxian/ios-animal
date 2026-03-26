import Foundation

struct BackendClient {
    struct ApiEnvelope<T: Decodable>: Decodable {
        let code: Int
        let message: String
        let data: T?
        let requestId: String
    }

    struct LoginData: Decodable {
        let userId: Int
        let accessToken: String
        let refreshToken: String
        let needSelectAnimal: Bool
    }

    struct AnimalDTO: Decodable {
        let id: Int
        let name: String
        let symbol: String
    }

    struct TimelineData: Decodable {
        let date: String
        let scale: String
        let timezone: String
        let items: [TimelineItem]
    }

    struct TimelineItem: Decodable {
        let id: Int
        let title: String
        let note: String?
        let startTime: String?
        let endTime: String?
        let allDay: Bool
        let completed: Bool
        let timezone: String?
    }

    struct AnniversaryDTO: Decodable {
        let id: Int
        let name: String
        let targetDate: String
        let type: String?
        let note: String?
        let remindRule: String?
        let countdownText: String
    }

    struct PrepDTO: Decodable {
        let id: Int
        let anniversaryId: Int
        let title: String
        let content: String
        let status: String
        let updatedAt: String?
    }

    struct SessionDTO: Decodable {
        let id: Int
        let mode: String
        let themeColor: String?
        let sessionDate: String
        let status: String
    }

    struct RecordDTO: Decodable {
        let id: Int
        let sessionId: Int
        let recordTitle: String?
        let recordText: String?
        let recordTime: String?
    }

    let baseURL: URL
    private let isoFormatter = ISO8601DateFormatter()

    func login(code: String) async throws -> LoginData {
        let payload = ["code": code]
        let body = try jsonData(payload)
        var request = URLRequest(url: baseURL.appending(path: "auth/wechat/login"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        let envelope: ApiEnvelope<LoginData> = try await send(request)
        guard let data = envelope.data else { throw URLError(.badServerResponse) }
        return data
    }

    func animals(token: String) async throws -> [Animal] {
        var request = URLRequest(url: baseURL.appending(path: "animals"))
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let envelope: ApiEnvelope<[AnimalDTO]> = try await send(request)
        return (envelope.data ?? []).map {
            Animal(id: UUID(), serverId: $0.id, name: $0.name, symbol: $0.symbol)
        }
    }

    func selectAnimal(token: String, animalId: Int) async throws {
        let payload = ["animalId": animalId]
        let body = try jsonData(payload)
        var request = URLRequest(url: baseURL.appending(path: "animals/select"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(UUID().uuidString, forHTTPHeaderField: "Idempotency-Key")
        request.httpBody = body
        let _: ApiEnvelope<AnimalDTO> = try await send(request)
    }

    func scheduleTimeline(token: String, scale: TimelineScale, date: Date) async throws -> [ScheduleItem] {
        let dateText = dateOnlyString(from: date)
        var components = URLComponents(url: baseURL.appending(path: "schedule/timeline"), resolvingAgainstBaseURL: false)
        components?.queryItems = [
            URLQueryItem(name: "date", value: dateText),
            URLQueryItem(name: "scale", value: scale.rawValue),
            URLQueryItem(name: "timezone", value: "Asia/Shanghai")
        ]
        var request = URLRequest(url: components!.url!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let envelope: ApiEnvelope<TimelineData> = try await send(request)
        return (envelope.data?.items ?? []).map { item in
            ScheduleItem(
                id: UUID(),
                serverId: item.id,
                title: item.title,
                note: item.note ?? "",
                startAt: parseOffset(item.startTime) ?? Date(),
                endAt: parseOffset(item.endTime),
                isAllDay: item.allDay,
                isCompleted: item.completed
            )
        }
    }

    func createScheduleTask(token: String, item: ScheduleItem) async throws -> ScheduleItem {
        let payload: [String: Any] = [
            "title": item.title,
            "note": item.note,
            "startTime": isoFormatter.string(from: item.startAt),
            "endTime": item.endAt.map { isoFormatter.string(from: $0) } as Any,
            "allDay": item.isAllDay,
            "timezone": "Asia/Shanghai"
        ]
        let body = try jsonData(payload)
        var request = URLRequest(url: baseURL.appending(path: "schedule/tasks"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(UUID().uuidString, forHTTPHeaderField: "Idempotency-Key")
        request.httpBody = body
        let envelope: ApiEnvelope<TimelineItem> = try await send(request)
        guard let raw = envelope.data else { throw URLError(.badServerResponse) }
        return ScheduleItem(
            id: UUID(),
            serverId: raw.id,
            title: raw.title,
            note: raw.note ?? "",
            startAt: parseOffset(raw.startTime) ?? item.startAt,
            endAt: parseOffset(raw.endTime),
            isAllDay: raw.allDay,
            isCompleted: raw.completed
        )
    }

    func updateScheduleTask(token: String, item: ScheduleItem) async throws {
        guard let serverId = item.serverId else { return }
        let payload: [String: Any] = [
            "title": item.title,
            "note": item.note,
            "startTime": isoFormatter.string(from: item.startAt),
            "endTime": item.endAt.map { isoFormatter.string(from: $0) } as Any,
            "allDay": item.isAllDay,
            "timezone": "Asia/Shanghai"
        ]
        let body = try jsonData(payload)
        var request = URLRequest(url: baseURL.appending(path: "schedule/tasks/\(serverId)"))
        request.httpMethod = "PUT"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(UUID().uuidString, forHTTPHeaderField: "Idempotency-Key")
        request.httpBody = body
        let _: ApiEnvelope<TimelineItem> = try await send(request)
    }

    func deleteScheduleTask(token: String, serverId: Int) async throws {
        var request = URLRequest(url: baseURL.appending(path: "schedule/tasks/\(serverId)"))
        request.httpMethod = "DELETE"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(UUID().uuidString, forHTTPHeaderField: "Idempotency-Key")
        let _: ApiEnvelope<EmptyData> = try await send(request)
    }

    func completeScheduleTask(token: String, serverId: Int, completed: Bool) async throws {
        let body = try jsonData(["completed": completed])
        var request = URLRequest(url: baseURL.appending(path: "schedule/tasks/\(serverId)/complete"))
        request.httpMethod = "PATCH"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(UUID().uuidString, forHTTPHeaderField: "Idempotency-Key")
        request.httpBody = body
        let _: ApiEnvelope<TimelineItem> = try await send(request)
    }

    func anniversaries(token: String) async throws -> [AnniversaryItem] {
        var request = URLRequest(url: baseURL.appending(path: "anniversaries"))
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let envelope: ApiEnvelope<[AnniversaryDTO]> = try await send(request)
        return (envelope.data ?? []).map {
            AnniversaryItem(
                id: UUID(),
                serverId: $0.id,
                name: $0.name,
                targetDate: parseDate($0.targetDate) ?? Date(),
                type: $0.type ?? "",
                note: $0.note ?? "",
                remindRule: $0.remindRule ?? "",
                countdownText: $0.countdownText
            )
        }
    }

    func createAnniversary(token: String, name: String, targetDate: Date, type: String, note: String, remindRule: String) async throws -> AnniversaryItem {
        let body = try jsonData([
            "name": name,
            "targetDate": dateOnlyString(from: targetDate),
            "type": type,
            "note": note,
            "remindRule": remindRule
        ])
        var request = URLRequest(url: baseURL.appending(path: "anniversaries"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(UUID().uuidString, forHTTPHeaderField: "Idempotency-Key")
        request.httpBody = body
        let envelope: ApiEnvelope<AnniversaryDTO> = try await send(request)
        guard let data = envelope.data else { throw URLError(.badServerResponse) }
        return AnniversaryItem(
            id: UUID(),
            serverId: data.id,
            name: data.name,
            targetDate: parseDate(data.targetDate) ?? Date(),
            type: data.type ?? "",
            note: data.note ?? "",
            remindRule: data.remindRule ?? "",
            countdownText: data.countdownText
        )
    }

    func updateAnniversary(token: String, item: AnniversaryItem) async throws {
        let body = try jsonData([
            "name": item.name,
            "targetDate": dateOnlyString(from: item.targetDate),
            "type": item.type,
            "note": item.note,
            "remindRule": item.remindRule
        ])
        var request = URLRequest(url: baseURL.appending(path: "anniversaries/\(item.serverId)"))
        request.httpMethod = "PUT"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(UUID().uuidString, forHTTPHeaderField: "Idempotency-Key")
        request.httpBody = body
        let _: ApiEnvelope<AnniversaryDTO> = try await send(request)
    }

    func deleteAnniversary(token: String, serverId: Int) async throws {
        var request = URLRequest(url: baseURL.appending(path: "anniversaries/\(serverId)"))
        request.httpMethod = "DELETE"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(UUID().uuidString, forHTTPHeaderField: "Idempotency-Key")
        let _: ApiEnvelope<EmptyData> = try await send(request)
    }

    func prepItems(token: String, anniversaryId: Int) async throws -> [PrepItem] {
        var request = URLRequest(url: baseURL.appending(path: "anniversaries/\(anniversaryId)/prep-items"))
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let envelope: ApiEnvelope<[PrepDTO]> = try await send(request)
        return (envelope.data ?? []).map {
            PrepItem(
                id: UUID(),
                serverId: $0.id,
                anniversaryServerId: $0.anniversaryId,
                title: $0.title,
                content: $0.content,
                status: $0.status,
                updatedAt: parseOffset($0.updatedAt)
            )
        }
    }

    func createPrepItem(token: String, anniversaryId: Int, title: String, content: String) async throws -> PrepItem {
        let body = try jsonData(["title": title, "content": content, "status": "todo"])
        var request = URLRequest(url: baseURL.appending(path: "anniversaries/\(anniversaryId)/prep-items"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(UUID().uuidString, forHTTPHeaderField: "Idempotency-Key")
        request.httpBody = body
        let envelope: ApiEnvelope<PrepDTO> = try await send(request)
        guard let data = envelope.data else { throw URLError(.badServerResponse) }
        return PrepItem(
            id: UUID(),
            serverId: data.id,
            anniversaryServerId: data.anniversaryId,
            title: data.title,
            content: data.content,
            status: data.status,
            updatedAt: parseOffset(data.updatedAt)
        )
    }

    func updatePrepItem(token: String, item: PrepItem) async throws {
        let body = try jsonData(["title": item.title, "content": item.content, "status": item.status])
        var request = URLRequest(url: baseURL.appending(path: "prep-items/\(item.serverId)"))
        request.httpMethod = "PUT"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(UUID().uuidString, forHTTPHeaderField: "Idempotency-Key")
        request.httpBody = body
        let _: ApiEnvelope<PrepDTO> = try await send(request)
    }

    func patchPrepStatus(token: String, prepId: Int, status: String) async throws {
        let body = try jsonData(["status": status])
        var request = URLRequest(url: baseURL.appending(path: "prep-items/\(prepId)/status"))
        request.httpMethod = "PATCH"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(UUID().uuidString, forHTTPHeaderField: "Idempotency-Key")
        request.httpBody = body
        let _: ApiEnvelope<PrepDTO> = try await send(request)
    }

    func deletePrepItem(token: String, prepId: Int) async throws {
        var request = URLRequest(url: baseURL.appending(path: "prep-items/\(prepId)"))
        request.httpMethod = "DELETE"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(UUID().uuidString, forHTTPHeaderField: "Idempotency-Key")
        let _: ApiEnvelope<EmptyData> = try await send(request)
    }

    func createFunSession(token: String, mode: String, color: String?) async throws -> SessionDTO {
        let body = try jsonData(["mode": mode, "themeColor": color as Any])
        var request = URLRequest(url: baseURL.appending(path: "fun/sessions"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(UUID().uuidString, forHTTPHeaderField: "Idempotency-Key")
        request.httpBody = body
        let envelope: ApiEnvelope<SessionDTO> = try await send(request)
        guard let data = envelope.data else { throw URLError(.badServerResponse) }
        return data
    }

    func createFunRecord(token: String, sessionId: Int, title: String, text: String) async throws {
        let body = try jsonData(["recordTitle": title, "recordText": text])
        var request = URLRequest(url: baseURL.appending(path: "fun/sessions/\(sessionId)/records"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(UUID().uuidString, forHTTPHeaderField: "Idempotency-Key")
        request.httpBody = body
        let _: ApiEnvelope<RecordDTO> = try await send(request)
    }

    private struct EmptyData: Decodable {}

    private func send<T: Decodable>(_ request: URLRequest) async throws -> ApiEnvelope<T> {
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode(ApiEnvelope<T>.self, from: data)
    }

    private func jsonData(_ object: Any) throws -> Data {
        try JSONSerialization.data(withJSONObject: object)
    }

    private func dateOnlyString(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    private func parseOffset(_ raw: String?) -> Date? {
        guard let raw else { return nil }
        if let date = isoFormatter.date(from: raw) { return date }
        return nil
    }

    private func parseDate(_ raw: String?) -> Date? {
        guard let raw else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: raw)
    }
}
