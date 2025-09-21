import Foundation

enum APIError: LocalizedError {
    case unauthorized
    case networkUnavailable
    case serverError(Int)
    case decodingError
    case validationError([String: String])
    case invalidURL
    case connectionFailed

    var errorDescription: String? {
        switch self {
        case .unauthorized:
            return "Authentication required"
        case .networkUnavailable:
            return "Network connection unavailable"
        case .serverError(let code):
            return "Server error: \(code)"
        case .decodingError:
            return "Failed to decode response"
        case .validationError(let errors):
            return "Validation failed: \(errors.values.joined(separator: ", "))"
        case .invalidURL:
            return "Invalid server URL"
        case .connectionFailed:
            return "Failed to connect to server"
        }
    }
}

struct TodayResponse: Codable {
    let activities: [ActivityDTO]
    let contexts: [ContextDTO]
    let day: DayDTO?
}

struct ActivityDTO: Codable {
    let id: String
    let title: String
    let notes: String?
    let status: String
    let time: Int?
    let date: String
    let contextId: String?
    let createdAt: String?
    let updatedAt: String?

    enum CodingKeys: String, CodingKey {
        case id, title, notes, status, time, date
        case contextId = "context_id"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        id = try container.decode(String.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        notes = try? container.decode(String.self, forKey: .notes)
        status = try container.decode(String.self, forKey: .status)
        time = try? container.decode(Int.self, forKey: .time)
        date = try container.decode(String.self, forKey: .date)
        createdAt = try? container.decode(String.self, forKey: .createdAt)
        updatedAt = try? container.decode(String.self, forKey: .updatedAt)

        // Handle context_id as either string or int
        if let contextIdString = try? container.decode(String.self, forKey: .contextId) {
            self.contextId = contextIdString
        } else if let contextIdInt = try? container.decode(Int.self, forKey: .contextId) {
            self.contextId = String(contextIdInt)
        } else {
            self.contextId = nil
        }
    }
}

struct ContextDTO: Codable {
    let id: Int
    let name: String
    let icon: String?
    let color: String?
    let sortOrder: Int?
    let createdAt: String?
    let updatedAt: String?

    enum CodingKeys: String, CodingKey {
        case id, name, icon, color
        case sortOrder = "sort_order"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct DayDTO: Codable {
    let date: String
    let notes: String?
    let mood: Int?
    let createdAt: String
    let updatedAt: String

    enum CodingKeys: String, CodingKey {
        case date, notes, mood
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct VoiceResponse: Codable {
    let title: String
    let notes: String?
    let context: String?
    let suggestedTime: Int?

    enum CodingKeys: String, CodingKey {
        case title, notes, context
        case suggestedTime = "suggested_time"
    }
}

struct UserDTO: Codable {
    let id: String?
    let name: String
    let email: String
    let createdAt: String?
    let updatedAt: String?

    enum CodingKeys: String, CodingKey {
        case id, name, email
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    // Custom init to handle various response formats
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        // Try to decode id as string or int
        if let idString = try? container.decode(String.self, forKey: .id) {
            self.id = idString
        } else if let idInt = try? container.decode(Int.self, forKey: .id) {
            self.id = String(idInt)
        } else {
            self.id = nil
        }

        self.name = try container.decode(String.self, forKey: .name)
        self.email = try container.decode(String.self, forKey: .email)
        self.createdAt = try? container.decode(String.self, forKey: .createdAt)
        self.updatedAt = try? container.decode(String.self, forKey: .updatedAt)
    }
}

class APIClient {
    static let shared = APIClient()
    private var baseURL: URL
    private let session: URLSession
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder

    init() {
        let serverURL = UserDefaults.standard.string(forKey: "serverURL") ?? "https://api.lifebuffer.com"
        self.baseURL = URL(string: serverURL)!
        self.session = URLSession.shared

        self.decoder = JSONDecoder()
        self.decoder.dateDecodingStrategy = .iso8601

        self.encoder = JSONEncoder()
        self.encoder.dateEncodingStrategy = .iso8601

        // Listen for server URL changes
        NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.updateBaseURLFromUserDefaults()
        }
    }

    private func updateBaseURLFromUserDefaults() {
        let serverURL = UserDefaults.standard.string(forKey: "serverURL") ?? "https://api.lifebuffer.com"
        if let url = URL(string: serverURL) {
            self.baseURL = url
        }
    }

    func updateServerURL(_ urlString: String) throws {
        guard let url = URL(string: urlString) else {
            throw APIError.invalidURL
        }
        self.baseURL = url
        UserDefaults.standard.set(urlString, forKey: "serverURL")
    }

    private func authenticatedRequest(for path: String, method: String = "GET") -> URLRequest? {
        guard let accessToken = KeychainHelper.load("accessToken") else {
            return nil
        }

        let url = baseURL.appendingPathComponent(path)
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }

    func fetchToday(date: Date) async throws -> TodayResponse {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let dateString = formatter.string(from: date)

        guard var request = authenticatedRequest(for: "api/today/\(dateString)") else {
            throw APIError.unauthorized
        }

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.networkUnavailable
        }

        if httpResponse.statusCode == 401 {
            throw APIError.unauthorized
        } else if httpResponse.statusCode >= 500 {
            throw APIError.serverError(httpResponse.statusCode)
        } else if httpResponse.statusCode != 200 {
            throw APIError.connectionFailed
        }

        return try decoder.decode(TodayResponse.self, from: data)
    }

    func createActivity(_ activity: Activity) async throws -> ActivityDTO {
        guard var request = authenticatedRequest(for: "api/activities", method: "POST") else {
            throw APIError.unauthorized
        }

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let dateString = formatter.string(from: activity.date)

        var activityData: [String: Any] = [
            "title": activity.title,
            "notes": activity.notes ?? "",
            "status": activity.activityStatus.rawValue,
            "time": activity.timeInMinutes,
            "date": dateString
        ]

        // Only include context_id if there's a valid serverId
        if let contextServerId = activity.context?.serverId {
            activityData["context_id"] = contextServerId
        }

        request.httpBody = try JSONSerialization.data(withJSONObject: activityData)

        // Debug logging
        print("APIClient: Creating activity with data: \(activityData)")
        if let jsonData = request.httpBody,
           let jsonString = String(data: jsonData, encoding: .utf8) {
            print("APIClient: JSON payload: \(jsonString)")
        }

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.networkUnavailable
        }

        if httpResponse.statusCode == 401 {
            throw APIError.unauthorized
        } else if httpResponse.statusCode != 201 {
            throw APIError.serverError(httpResponse.statusCode)
        }

        return try decoder.decode(ActivityDTO.self, from: data)
    }

    func updateActivity(id: String, _ activity: Activity) async throws -> ActivityDTO {
        guard var request = authenticatedRequest(for: "api/activities/\(id)", method: "PUT") else {
            throw APIError.unauthorized
        }

        var activityData: [String: Any] = [
            "title": activity.title,
            "notes": activity.notes ?? "",
            "status": activity.activityStatus.rawValue,
            "time": activity.timeInMinutes
        ]

        // Only include context_id if there's a valid serverId
        if let contextServerId = activity.context?.serverId {
            activityData["context_id"] = contextServerId
        }

        request.httpBody = try JSONSerialization.data(withJSONObject: activityData)

        // Debug logging
        print("APIClient: Updating activity \(id) with data: \(activityData)")
        if let jsonData = request.httpBody,
           let jsonString = String(data: jsonData, encoding: .utf8) {
            print("APIClient: JSON payload: \(jsonString)")
        }

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.networkUnavailable
        }

        if httpResponse.statusCode == 401 {
            throw APIError.unauthorized
        } else if httpResponse.statusCode != 200 {
            throw APIError.serverError(httpResponse.statusCode)
        }

        return try decoder.decode(ActivityDTO.self, from: data)
    }

    func deleteActivity(id: String) async throws {
        guard let request = authenticatedRequest(for: "api/activities/\(id)", method: "DELETE") else {
            throw APIError.unauthorized
        }

        let (_, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.networkUnavailable
        }

        if httpResponse.statusCode == 401 {
            throw APIError.unauthorized
        } else if httpResponse.statusCode != 204 {
            throw APIError.serverError(httpResponse.statusCode)
        }
    }

    func processVoice(audioData: Data) async throws -> VoiceResponse {
        guard var request = authenticatedRequest(for: "api/activities/voice", method: "POST") else {
            throw APIError.unauthorized
        }

        let boundary = UUID().uuidString
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"audio\"; filename=\"recording.m4a\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: audio/m4a\r\n\r\n".data(using: .utf8)!)
        body.append(audioData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)

        request.httpBody = body

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.networkUnavailable
        }

        if httpResponse.statusCode == 401 {
            throw APIError.unauthorized
        } else if httpResponse.statusCode != 200 {
            throw APIError.serverError(httpResponse.statusCode)
        }

        return try decoder.decode(VoiceResponse.self, from: data)
    }

    func fetchContexts() async throws -> [ContextDTO] {
        guard let request = authenticatedRequest(for: "api/contexts") else {
            throw APIError.unauthorized
        }

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.networkUnavailable
        }

        if httpResponse.statusCode == 401 {
            throw APIError.unauthorized
        } else if httpResponse.statusCode != 200 {
            throw APIError.serverError(httpResponse.statusCode)
        }

        return try decoder.decode([ContextDTO].self, from: data)
    }

    func fetchUserProfile() async throws -> UserDTO {
        print("APIClient: Fetching user profile...")
        guard let request = authenticatedRequest(for: "api/profile") else {
            print("APIClient: No valid access token found")
            throw APIError.unauthorized
        }

        print("APIClient: Making request to \(request.url?.absoluteString ?? "unknown URL")")
        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            print("APIClient: Invalid HTTP response")
            throw APIError.networkUnavailable
        }

        print("APIClient: Received response with status code: \(httpResponse.statusCode)")
        if httpResponse.statusCode == 401 {
            print("APIClient: Unauthorized - token may be invalid")
            throw APIError.unauthorized
        } else if httpResponse.statusCode != 200 {
            print("APIClient: Server error: \(httpResponse.statusCode)")
            throw APIError.serverError(httpResponse.statusCode)
        }

        print("APIClient: Decoding user profile data...")
        print("APIClient: Raw response data: \(String(data: data, encoding: .utf8) ?? "Unable to decode data as string")")

        do {
            let userDTO = try decoder.decode(UserDTO.self, from: data)
            print("APIClient: Successfully decoded user: \(userDTO)")
            return userDTO
        } catch {
            print("APIClient: Decoding error: \(error)")
            if let decodingError = error as? DecodingError {
                switch decodingError {
                case .keyNotFound(let key, let context):
                    print("APIClient: Missing key '\(key.stringValue)' in \(context.debugDescription)")
                case .typeMismatch(let type, let context):
                    print("APIClient: Type mismatch for type \(type) in \(context.debugDescription)")
                case .valueNotFound(let type, let context):
                    print("APIClient: Value not found for type \(type) in \(context.debugDescription)")
                case .dataCorrupted(let context):
                    print("APIClient: Data corrupted: \(context.debugDescription)")
                @unknown default:
                    print("APIClient: Unknown decoding error")
                }
            }
            throw APIError.decodingError
        }
    }

    func testConnection() async throws -> Bool {
        let url = baseURL.appendingPathComponent("api/health")
        var request = URLRequest(url: url)
        request.timeoutInterval = 5

        do {
            let (_, response) = try await session.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                return false
            }
            return httpResponse.statusCode == 200
        } catch {
            throw APIError.connectionFailed
        }
    }
}