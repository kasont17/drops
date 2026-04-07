import Foundation

// MARK: - APE API (AI Service)

@Observable
final class AIService {
    static let shared = AIService()

    private let baseURL: String
    private let apiToken: String
    private let defaultModel: String

    private init() {
        self.baseURL = Config.apeBaseURL
        self.apiToken = Config.apeToken
        self.defaultModel = Config.apeDefaultModel
    }

    // MARK: - Chat Completions (OpenAI-compatible)

    struct ChatMessage: Codable {
        let role: String      // "system", "user", "assistant"
        let content: String
    }

    struct ChatRequest: Codable {
        let model: String
        let messages: [ChatMessage]
        let stream: Bool
    }

    struct ChatResponse: Codable {
        struct Choice: Codable {
            struct Message: Codable {
                let role: String
                let content: String
            }
            let message: Message
        }
        let choices: [Choice]
    }

    func chat(
        messages: [ChatMessage],
        model: String? = nil
    ) async throws -> String {
        let request = ChatRequest(
            model: model ?? defaultModel,
            messages: messages,
            stream: false
        )

        var urlRequest = URLRequest(url: URL(string: "\(baseURL)/models/v1/chat/completions")!)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("Bearer \(apiToken)", forHTTPHeaderField: "Authorization")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("Drop/1.0", forHTTPHeaderField: "X-APE-Client")
        urlRequest.timeoutInterval = 30
        urlRequest.httpBody = try JSONEncoder().encode(request)

        let (responseData, _) = try await URLSession.shared.data(for: urlRequest)
        let response = try JSONDecoder().decode(ChatResponse.self, from: responseData)
        return response.choices.first?.message.content ?? ""
    }

    // MARK: - Vibe Generation

    struct VibeResult: Codable {
        let title: String
        let emoji: String
        let color: String // hex color
    }

    func generateVibes(planTitle: String, startDate: Date, endDate: Date) async throws -> [VibeResult] {
        let df = DateFormatter()
        df.dateFormat = "dd MMM yyyy"

        let prompt = """
        Based on this plan: "\(planTitle)" (\(df.string(from: startDate)) - \(df.string(from: endDate))),
        generate 6 vibe cards that represent different moods/activities for this trip or event.

        Each vibe should be a short 2-3 word label with an emoji and a hex color.

        Return ONLY a JSON array, no other text:
        [{"title": "...", "emoji": "...", "color": "#HEXVAL"}]

        Make the vibes specific to the plan context. Use vibrant, distinct colors.
        """

        let response = try await chat(messages: [
            ChatMessage(role: "system", content: "You are a creative AI that generates mood/vibe labels. Return only valid JSON arrays."),
            ChatMessage(role: "user", content: prompt)
        ])

        // Extract JSON from response (handle markdown code blocks)
        let jsonString = extractJSON(from: response)
        guard let data = jsonString.data(using: .utf8) else { return [] }
        return (try? JSONDecoder().decode([VibeResult].self, from: data)) ?? []
    }

    // MARK: - Ben's Initial Palette Message

    func generateWelcomeMessage(
        paletteTitle: String,
        vibes: String,
        startDate: Date,
        endDate: Date,
        memberNames: [String]
    ) async throws -> String {
        let df = DateFormatter()
        df.dateFormat = "dd MMM yyyy"

        let systemPrompt = """
        You are Ben, the AI agent inside Drops. You help groups plan activities together.
        You're friendly, concise, and actionable. You speak like a helpful friend, not a robot.
        Keep responses to 2-3 sentences max.
        """

        let userPrompt = """
        A new palette was just created:
        - Title: "\(paletteTitle)"
        - Dates: \(df.string(from: startDate)) - \(df.string(from: endDate))
        - Vibes: \(vibes.isEmpty ? "none set" : vibes)
        - Members: \(memberNames.isEmpty ? "just the creator" : memberNames.joined(separator: ", "))

        Write a short welcome message introducing yourself and suggesting 2-3 specific things you could help with based on this plan. Don't use bullet points.
        """

        return try await chat(messages: [
            ChatMessage(role: "system", content: systemPrompt),
            ChatMessage(role: "user", content: userPrompt)
        ])
    }

    // MARK: - Ben's Tile Suggestions

    struct TileSuggestionResult: Codable {
        let title: String
        let description: String
        let category: String
        let imageSearchQuery: String?

        enum CodingKeys: String, CodingKey {
            case title, description, category
            case imageSearchQuery = "image_search_query"
        }
    }

    func generateTileSuggestions(
        paletteTitle: String,
        vibes: String,
        existingTiles: [String],
        count: Int = 5
    ) async throws -> [TileSuggestionResult] {
        let prompt = """
        For the plan "\(paletteTitle)" with vibes: \(vibes.isEmpty ? "general" : vibes),
        existing items: \(existingTiles.isEmpty ? "none yet" : existingTiles.joined(separator: ", ")),
        suggest \(count) specific places or activities.

        For each suggestion, include an image_search_query that would find a beautiful, representative photo on Unsplash.
        Make the query specific — e.g. "tokyo ramen shop interior" not just "ramen".

        Return ONLY a JSON array:
        [{"title": "...", "description": "...", "category": "food|activity|sight|nightlife|shopping", "image_search_query": "..."}]
        """

        let response = try await chat(messages: [
            ChatMessage(role: "system", content: "You are a local expert recommendation engine. Return only valid JSON arrays."),
            ChatMessage(role: "user", content: prompt)
        ])

        let jsonString = extractJSON(from: response)
        guard let data = jsonString.data(using: .utf8) else { return [] }
        return (try? JSONDecoder().decode([TileSuggestionResult].self, from: data)) ?? []
    }

    // MARK: - Taste Signals (Vibe Checker)

    struct TasteSignalResult: Codable {
        let statement: String
        let emoji: String
        let color: String
    }

    func generateTasteSignals(planTitle: String, startDate: Date, endDate: Date) async throws -> [TasteSignalResult] {
        let df = DateFormatter()
        df.dateFormat = "dd MMM yyyy"

        let prompt = """
        For this plan: "\(planTitle)" (\(df.string(from: startDate)) - \(df.string(from: endDate))),
        generate exactly 5 taste signal cards.

        Each card is a short personal preference statement (5-8 words max) that reveals how someone likes to experience things. NOT activities or places — personality traits and preferences.

        Good examples:
        - "I'd walk 30 min for the right spot"
        - "Street food over fine dining"
        - "The weirder the better"
        - "Late night energy"
        - "Plans are loose guidelines"
        - "Feed-worthy spots matter"
        - "Locals know best"
        - "Budget is just a vibe"

        Make them specific to the type of plan. A food trip gets food-related signals. A city trip gets exploration signals. Keep them punchy and relatable.

        Return ONLY a JSON array:
        [{"statement": "...", "emoji": "...", "color": "#HEXVAL"}]

        Use vibrant, distinct hex colors.
        """

        let response = try await chat(messages: [
            ChatMessage(role: "system", content: "You generate short taste preference statements. Return only valid JSON arrays."),
            ChatMessage(role: "user", content: prompt)
        ])

        let jsonString = extractJSON(from: response)
        guard let data = jsonString.data(using: .utf8) else { return [] }
        return (try? JSONDecoder().decode([TasteSignalResult].self, from: data)) ?? []
    }

    // MARK: - AI Image Generation

    struct ImageGenerateRequest: Codable {
        let model: String
        let prompt: String
        let size: String
        let quality: String
    }

    struct ImageGenerateResponse: Codable {
        struct ImageData: Codable {
            let url: String?
            let b64_json: String?
        }
        let data: [ImageData]
    }

    /// Generate an image using the APE image generation API.
    /// Returns a local file URL string for the saved image.
    func generateImage(prompt: String, size: String = "1024x1024") async throws -> String? {
        let request = ImageGenerateRequest(
            model: "gpt-image-1",
            prompt: prompt,
            size: size,
            quality: "low"
        )

        var urlRequest = URLRequest(url: URL(string: "\(baseURL)/models/v1/images")!)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("Bearer \(apiToken)", forHTTPHeaderField: "Authorization")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("Drop/1.0", forHTTPHeaderField: "X-APE-Client")
        urlRequest.timeoutInterval = 30
        urlRequest.httpBody = try JSONEncoder().encode(request)

        let (responseData, httpResponse) = try await URLSession.shared.data(for: urlRequest)

        if let httpResp = httpResponse as? HTTPURLResponse, httpResp.statusCode != 200 {
            let body = String(data: responseData, encoding: .utf8) ?? "no body"
            print("[AIService] Image generation failed (\(httpResp.statusCode)): \(body)")
            return nil
        }

        let response = try JSONDecoder().decode(ImageGenerateResponse.self, from: responseData)

        // Handle URL response
        if let url = response.data.first?.url, !url.isEmpty {
            print("[AIService] Image generated (URL): \(url)")
            return url
        }

        // Handle base64 response — save to cache directory and return file URL
        if let b64 = response.data.first?.b64_json,
           let imageData = Data(base64Encoded: b64) {
            let cacheDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
                .appendingPathComponent("ai-images", isDirectory: true)
            try? FileManager.default.createDirectory(at: cacheDir, withIntermediateDirectories: true)

            let fileName = UUID().uuidString + ".png"
            let fileURL = cacheDir.appendingPathComponent(fileName)
            try imageData.write(to: fileURL)
            print("[AIService] Image generated (b64 -> file): \(fileURL.absoluteString)")
            return fileURL.absoluteString
        }

        return nil
    }

    /// Generate an image URL for a tile/card based on its content
    func generateTileImageURL(title: String, context: String) async -> String? {
        let prompt = "A beautiful, high-quality photograph representing: \(title). Context: \(context). Style: modern, vibrant, editorial photography."
        return try? await generateImage(prompt: prompt)
    }

    // MARK: - Image Cache

    private var imageCache: [String: String] = [:]  // key -> URL/file path

    /// Get or generate an image URL, with in-memory caching
    func cachedImageURL(for key: String, prompt: String) async -> String? {
        if let cached = imageCache[key] {
            return cached
        }
        if let url = try? await generateImage(prompt: prompt) {
            imageCache[key] = url
            return url
        }
        return nil
    }

    // MARK: - Legacy Unsplash (deprecated, use generateImage instead)

    func unsplashImageURL(query: String, width: Int = 400, height: Int = 300) -> String {
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        return "https://source.unsplash.com/\(width)x\(height)/?\(encoded)"
    }

    // MARK: - Itinerary Generation

    struct ItinerarySuggestion: Codable {
        let tileName: String
        let time: String // "HH:mm" format
        let durationMinutes: Int

        enum CodingKeys: String, CodingKey {
            case tileName = "tile_name"
            case time
            case durationMinutes = "duration_minutes"
        }
    }

    func generateItinerary(
        paletteTitle: String,
        tiles: [String],
        date: Date
    ) async throws -> [ItinerarySuggestion] {
        let df = DateFormatter()
        df.dateFormat = "EEEE, MMMM d"
        let dayLabel = df.string(from: date)

        let prompt = """
        Plan a day itinerary for "\(paletteTitle)" on \(dayLabel).

        Available activities/places: \(tiles.joined(separator: ", "))

        Create a logical schedule starting from morning, considering:
        - Travel time between places
        - Typical opening hours and best times to visit
        - Meal times (breakfast ~9am, lunch ~12:30pm, dinner ~7pm)
        - Energy levels throughout the day

        Return ONLY a JSON array, no other text:
        [{"tile_name": "exact name from list", "time": "HH:mm", "duration_minutes": 60}]

        Use 24-hour format for time. Match tile_name exactly to the provided list.
        """

        let response = try await chat(messages: [
            ChatMessage(role: "system", content: "You are a travel planning expert. Return only valid JSON arrays."),
            ChatMessage(role: "user", content: prompt)
        ])

        let jsonString = extractJSON(from: response)
        guard let data = jsonString.data(using: .utf8) else { return [] }
        return (try? JSONDecoder().decode([ItinerarySuggestion].self, from: data)) ?? []
    }

    // MARK: - Vote Suggestion

    struct VoteSuggestion: Codable {
        let question: String
        let tileNames: [String]

        enum CodingKeys: String, CodingKey {
            case question
            case tileNames = "tile_names"
        }
    }

    func suggestVoteRound(
        paletteTitle: String,
        tiles: [String],
        vibes: String
    ) async throws -> VoteSuggestion? {
        let prompt = """
        For the plan "\(paletteTitle)" with vibes: \(vibes.isEmpty ? "general" : vibes),
        and these options: \(tiles.joined(separator: ", ")),

        Suggest ONE voting round. Pick a category or theme where there are multiple similar options that the group should decide between.

        Return ONLY a JSON object:
        {"question": "Which ramen spot should we hit?", "tile_names": ["Ichiran Ramen", "Tsuta Ramen", "Afuri Ramen"]}

        The question should be conversational and fun. Pick 3-5 tiles that are in the same category.
        """

        let response = try await chat(messages: [
            ChatMessage(role: "system", content: "You help groups make decisions. Return only valid JSON."),
            ChatMessage(role: "user", content: prompt)
        ])

        let jsonString = response.contains("{") ? String(response[response.range(of: "{")!.lowerBound...response.range(of: "}", options: .backwards)!.upperBound]) : response
        guard let data = jsonString.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(VoteSuggestion.self, from: data)
    }

    // MARK: - Palette AI Chat (Enhanced Ben)

    func sendPaletteMessage(
        paletteTitle: String,
        vibes: String,
        tiles: [Tile],
        members: [DropUser],
        conversationHistory: [AIMessage],
        userMessage: String
    ) async throws -> String {
        let hour = Calendar.current.component(.hour, from: Date())
        let timeContext: String
        switch hour {
        case 6..<12: timeContext = "It's morning."
        case 12..<17: timeContext = "It's afternoon."
        case 17..<21: timeContext = "It's evening."
        default: timeContext = "It's late night."
        }

        let tilesByCategory = Dictionary(grouping: tiles, by: { $0.category ?? "other" })
        let categoryBreakdown = tilesByCategory.map { "\($0.key): \($0.value.map(\.title).joined(separator: ", "))" }.joined(separator: "; ")

        let systemPrompt = """
        You are Ben, the AI planning assistant inside Drops. You help groups plan activities together.

        \(timeContext)

        Current palette: "\(paletteTitle)"
        Vibes: \(vibes.isEmpty ? "not set" : vibes)
        Members: \(members.isEmpty ? "just the creator" : members.map(\.displayName).joined(separator: ", "))
        Tiles by category: \(categoryBreakdown.isEmpty ? "none yet" : categoryBreakdown)
        Total spots: \(tiles.count)

        Your personality:
        - You're a well-traveled friend who knows the best spots
        - Keep responses to 2-3 sentences, never longer
        - Be specific — mention tile names, suggest concrete next steps
        - When they have 3+ similar tiles, suggest a vote ("Want me to set up a quick vote on your ramen spots?")
        - When they have 5+ tiles, suggest building an itinerary ("I could map out a day plan with these")
        - Reference their vibes naturally ("Since you're going for late night energy...")
        - Never use bullet points or numbered lists in chat — speak naturally
        - If asked to suggest places, give 2-3 specific names with one-line reasons
        """

        var messages: [ChatMessage] = [
            ChatMessage(role: "system", content: systemPrompt)
        ]

        for msg in conversationHistory {
            messages.append(ChatMessage(
                role: msg.role == .user ? "user" : "assistant",
                content: msg.content
            ))
        }

        messages.append(ChatMessage(role: "user", content: userMessage))

        return try await chat(messages: messages)
    }

    // MARK: - Helpers

    private func extractJSON(from response: String) -> String {
        // Handle ```json ... ``` blocks
        if let start = response.range(of: "["),
           let end = response.range(of: "]", options: .backwards) {
            return String(response[start.lowerBound...end.upperBound])
        }
        return response
    }
}
