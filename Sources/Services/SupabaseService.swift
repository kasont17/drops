import Foundation
import Observation

// MARK: - Supabase REST Client

@Observable
final class SupabaseService {
    static let shared = SupabaseService()

    private let baseURL: String
    private let apiKey: String
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder

    // Current user — set after auth
    var currentUser: DropUser?
    var isAuthenticated: Bool { currentUser != nil }

    private init() {
        self.baseURL = Config.supabaseURL
        self.apiKey = Config.supabaseAnonKey

        self.decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let string = try container.decode(String.self)
            // Try ISO 8601 with fractional seconds first
            let iso = ISO8601DateFormatter()
            iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = iso.date(from: string) { return date }
            // Try without fractional seconds
            iso.formatOptions = [.withInternetDateTime]
            if let date = iso.date(from: string) { return date }
            // Try date-only
            let df = DateFormatter()
            df.dateFormat = "yyyy-MM-dd"
            if let date = df.date(from: string) { return date }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Cannot decode date: \(string)")
        }

        self.encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
    }

    // MARK: - HTTP Helpers

    private func request(
        path: String,
        method: String = "GET",
        body: [String: Any]? = nil,
        query: [String: String]? = nil
    ) async throws -> Data {
        var urlString = "\(baseURL)/rest/v1/\(path)"
        if let query, !query.isEmpty {
            let qs = query.map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? $0.value)" }
                .joined(separator: "&")
            urlString += "?\(qs)"
        }

        var urlRequest = URLRequest(url: URL(string: urlString)!)
        urlRequest.httpMethod = method
        urlRequest.setValue(apiKey, forHTTPHeaderField: "apikey")
        urlRequest.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")

        // For inserts, request the created row back
        if method == "POST" {
            urlRequest.setValue("return=representation", forHTTPHeaderField: "Prefer")
        }
        if method == "PATCH" {
            urlRequest.setValue("return=representation", forHTTPHeaderField: "Prefer")
        }

        if let body {
            urlRequest.httpBody = try JSONSerialization.data(withJSONObject: body)
        }

        let (data, response) = try await URLSession.shared.data(for: urlRequest)

        if let httpResponse = response as? HTTPURLResponse,
           !(200...299).contains(httpResponse.statusCode) {
            let errorBody = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw SupabaseError.apiError(status: httpResponse.statusCode, message: errorBody)
        }

        return data
    }

    private func decodeArray<T: Decodable>(_ type: T.Type, from data: Data) throws -> [T] {
        try decoder.decode([T].self, from: data)
    }

    private func decodeSingle<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        let array = try decoder.decode([T].self, from: data)
        guard let first = array.first else {
            throw SupabaseError.notFound
        }
        return first
    }

    // MARK: - Auth (simplified — uses mock user for demo)

    func signInDemo() {
        // Create a demo user so the app works without auth UI
        currentUser = DropUser(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
            username: "demo",
            displayName: "You",
            avatarURL: nil,
            createdAt: Date()
        )
    }

    func signOut() {
        currentUser = nil
    }

    // MARK: - Palettes

    func fetchPalettes() async throws -> [Palette] {
        // Fetch palettes where user is a member
        guard let userId = currentUser?.id else { return [] }

        // First get palette IDs the user belongs to
        let memberData = try await request(
            path: "palette_members",
            query: ["user_id": "eq.\(userId.uuidString)", "select": "palette_id"]
        )

        struct MemberRow: Decodable {
            let palette_id: UUID
        }
        let memberRows = try decoder.decode([MemberRow].self, from: memberData)

        if memberRows.isEmpty { return [] }

        // Now fetch those palettes
        let paletteIds = memberRows.map { $0.palette_id.uuidString }
        let idsFilter = "in.(\(paletteIds.joined(separator: ",")))"

        let data = try await request(
            path: "palettes",
            query: [
                "id": idsFilter,
                "select": "*",
                "order": "updated_at.desc"
            ]
        )

        var palettes = try decodeArray(Palette.self, from: data)

        // Fetch members + tiles count for each palette
        for i in palettes.indices {
            palettes[i].members = try await fetchMembers(paletteId: palettes[i].id)
            palettes[i].tiles = try await fetchTiles(paletteId: palettes[i].id)
        }

        return palettes
    }

    func createPalette(
        title: String,
        startDate: Date,
        endDate: Date,
        vibes: String,
        memberIds: [String]
    ) async throws -> Palette {
        guard let userId = currentUser?.id else {
            throw SupabaseError.notAuthenticated
        }

        let paletteId = UUID()
        let now = ISO8601DateFormatter().string(from: Date())
        let startStr = ISO8601DateFormatter().string(from: startDate)
        let endStr = ISO8601DateFormatter().string(from: endDate)

        // Insert palette
        let paletteBody: [String: Any] = [
            "id": paletteId.uuidString,
            "title": title,
            "created_by": userId.uuidString,
            "start_date": startStr,
            "end_date": endStr,
            "vibes": vibes,
            "status": "active",
            "created_at": now,
            "updated_at": now
        ]
        let paletteData = try await request(path: "palettes", method: "POST", body: paletteBody)
        var palette = try decodeSingle(Palette.self, from: paletteData)

        // Add creator as owner
        let ownerBody: [String: Any] = [
            "palette_id": paletteId.uuidString,
            "user_id": userId.uuidString,
            "role": "owner",
            "joined_at": now
        ]
        _ = try await request(path: "palette_members", method: "POST", body: ownerBody)

        // Add invited members
        for memberId in memberIds {
            let memberBody: [String: Any] = [
                "palette_id": paletteId.uuidString,
                "user_id": memberId,
                "role": "member",
                "joined_at": now
            ]
            _ = try? await request(path: "palette_members", method: "POST", body: memberBody)
        }

        palette.members = try await fetchMembers(paletteId: paletteId)
        return palette
    }

    func fetchPaletteDetail(id: UUID) async throws -> Palette {
        let data = try await request(
            path: "palettes",
            query: ["id": "eq.\(id.uuidString)", "select": "*"]
        )
        var palette = try decodeSingle(Palette.self, from: data)
        palette.members = try await fetchMembers(paletteId: id)
        palette.tiles = try await fetchTiles(paletteId: id)
        return palette
    }

    // MARK: - Members

    func fetchMembers(paletteId: UUID) async throws -> [PaletteMember] {
        let data = try await request(
            path: "palette_members",
            query: [
                "palette_id": "eq.\(paletteId.uuidString)",
                "select": "*"
            ]
        )
        return try decodeArray(PaletteMember.self, from: data)
    }

    // MARK: - Tiles

    func fetchTiles(paletteId: UUID) async throws -> [Tile] {
        let data = try await request(
            path: "tiles",
            query: [
                "palette_id": "eq.\(paletteId.uuidString)",
                "select": "*",
                "order": "sort_order.asc"
            ]
        )
        return try decodeArray(Tile.self, from: data)
    }

    func addTile(
        paletteId: UUID,
        title: String,
        description: String? = nil,
        imageURL: URL? = nil,
        category: String? = nil,
        source: Tile.TileSource = .user,
        sortOrder: Int = 0
    ) async throws -> Tile {
        guard let userId = currentUser?.id else {
            throw SupabaseError.notAuthenticated
        }

        let now = ISO8601DateFormatter().string(from: Date())
        var body: [String: Any] = [
            "id": UUID().uuidString,
            "palette_id": paletteId.uuidString,
            "added_by": userId.uuidString,
            "source": source.rawValue,
            "title": title,
            "status": "active",
            "sort_order": sortOrder,
            "created_at": now
        ]
        if let description { body["description"] = description }
        if let imageURL { body["image_url"] = imageURL.absoluteString }
        if let category { body["category"] = category }

        let data = try await request(path: "tiles", method: "POST", body: body)
        return try decodeSingle(Tile.self, from: data)
    }

    func addTileBatch(paletteId: UUID, tiles: [(title: String, description: String?, imageURL: String?, category: String?)]) async throws -> [Tile] {
        var result: [Tile] = []
        for (i, t) in tiles.enumerated() {
            let tile = try await addTile(
                paletteId: paletteId,
                title: t.title,
                description: t.description,
                imageURL: t.imageURL.flatMap { URL(string: $0) },
                category: t.category,
                source: .ai,
                sortOrder: i
            )
            result.append(tile)
        }
        return result
    }

    // MARK: - AI Conversations

    func createConversation(paletteId: UUID) async throws -> AIConversation {
        let now = ISO8601DateFormatter().string(from: Date())
        let convId = UUID()
        let body: [String: Any] = [
            "id": convId.uuidString,
            "palette_id": paletteId.uuidString,
            "created_at": now
        ]
        let data = try await request(path: "ai_conversations", method: "POST", body: body)
        return try decodeSingle(AIConversation.self, from: data)
    }

    func fetchConversation(paletteId: UUID) async throws -> AIConversation? {
        let data = try await request(
            path: "ai_conversations",
            query: [
                "palette_id": "eq.\(paletteId.uuidString)",
                "select": "*",
                "order": "created_at.desc",
                "limit": "1"
            ]
        )
        return try? decodeSingle(AIConversation.self, from: data)
    }

    func saveMessage(conversationId: UUID, role: AIMessage.MessageRole, content: String, userId: UUID? = nil) async throws -> AIMessage {
        let now = ISO8601DateFormatter().string(from: Date())
        var body: [String: Any] = [
            "id": UUID().uuidString,
            "conversation_id": conversationId.uuidString,
            "role": role.rawValue,
            "content": content,
            "created_at": now
        ]
        if let userId { body["user_id"] = userId.uuidString }

        let data = try await request(path: "ai_messages", method: "POST", body: body)
        return try decodeSingle(AIMessage.self, from: data)
    }

    func fetchMessages(conversationId: UUID) async throws -> [AIMessage] {
        let data = try await request(
            path: "ai_messages",
            query: [
                "conversation_id": "eq.\(conversationId.uuidString)",
                "select": "*",
                "order": "created_at.asc"
            ]
        )
        return try decodeArray(AIMessage.self, from: data)
    }

    // MARK: - Invites

    func createInvite(paletteId: UUID) async throws -> PaletteInvite {
        guard let userId = currentUser?.id else {
            throw SupabaseError.notAuthenticated
        }

        let now = ISO8601DateFormatter().string(from: Date())
        let code = String((0..<8).map { _ in "abcdefghijklmnopqrstuvwxyz0123456789".randomElement()! })
        let body: [String: Any] = [
            "id": UUID().uuidString,
            "palette_id": paletteId.uuidString,
            "invited_by": userId.uuidString,
            "invite_code": code,
            "invite_type": "link",
            "status": "pending",
            "uses": 0,
            "created_at": now
        ]
        let data = try await request(path: "palette_invites", method: "POST", body: body)
        return try decodeSingle(PaletteInvite.self, from: data)
    }

    // MARK: - Friends

    func fetchFriends() async throws -> [DropUser] {
        // For demo, return some users from the users table
        let data = try await request(
            path: "users",
            query: ["select": "*", "limit": "20"]
        )
        return try decodeArray(DropUser.self, from: data)
    }
}

// MARK: - Errors

enum SupabaseError: LocalizedError {
    case notAuthenticated
    case notFound
    case apiError(status: Int, message: String)

    var errorDescription: String? {
        switch self {
        case .notAuthenticated: return "Not signed in"
        case .notFound: return "Not found"
        case .apiError(let status, let message): return "API error \(status): \(message)"
        }
    }
}
