import Foundation
import SwiftUI

// MARK: - Palette Store (Central State Manager)

@Observable
final class PaletteStore {
    // Home screen state
    var palettes: [Palette] = []
    var isLoadingPalettes = false
    var palettesError: String?

    // Pinned palettes (stored property so @Observable tracks changes, synced to UserDefaults)
    var pinnedPaletteIds: Set<UUID> = {
        let strings = UserDefaults.standard.stringArray(forKey: "pinnedPaletteIds") ?? []
        return Set(strings.compactMap { UUID(uuidString: $0) })
    }() {
        didSet {
            UserDefaults.standard.set(pinnedPaletteIds.map(\.uuidString), forKey: "pinnedPaletteIds")
        }
    }

    // Current palette state
    var currentPalette: Palette?
    var currentTiles: [Tile] = []
    var isLoadingPalette = false

    // AI Chat state
    var chatMessages: [ChatDisplayMessage] = []
    var isAIThinking = false
    var currentConversationId: UUID?

    private let supabase = SupabaseService.shared
    private let ai = AIService.shared

    func togglePin(_ id: UUID) {
        if pinnedPaletteIds.contains(id) {
            pinnedPaletteIds.remove(id)
        } else {
            pinnedPaletteIds.insert(id)
        }
    }

    // MARK: - Home: Fetch All Palettes

    private var hasLoadedPalettes = false

    func loadPalettes() async {
        // Skip if already loaded to prevent images flickering on re-navigation
        guard !hasLoadedPalettes else { return }
        isLoadingPalettes = true
        palettesError = nil

        do {
            let fetched = try await supabase.fetchPalettes()
            if !fetched.isEmpty {
                // Merge: keep any locally-created palettes not in the DB result
                let fetchedIds = Set(fetched.map(\.id))
                let localOnly = palettes.filter { !fetchedIds.contains($0.id) }
                palettes = localOnly + fetched
            }
            // If fetched is empty, keep existing local palettes
        } catch {
            palettesError = error.localizedDescription
            // Keep existing local palettes on error
            print("[PaletteStore] Failed to load palettes: \(error)")
        }

        hasLoadedPalettes = true
        isLoadingPalettes = false
    }

    func refreshPalettes() async {
        hasLoadedPalettes = false
        await loadPalettes()
    }

    // MARK: - Create Palette Flow

    func createPalette(
        title: String,
        startDate: Date,
        endDate: Date,
        vibes: String,
        memberIds: [String]
    ) async throws -> UUID {
        // Create a local palette immediately so it always shows up
        let localPalette = Palette(
            id: UUID(),
            title: title,
            createdBy: supabase.currentUser?.id ?? UUID(),
            startDate: startDate,
            endDate: endDate,
            vibes: vibes,
            status: .active,
            createdAt: Date(),
            updatedAt: Date()
        )

        var palette = localPalette

        // Try to persist to Supabase (best-effort)
        do {
            palette = try await supabase.createPalette(
                title: title,
                startDate: startDate,
                endDate: endDate,
                vibes: vibes,
                memberIds: memberIds
            )
        } catch {
            print("[PaletteStore] Supabase create failed, using local palette: \(error)")
        }

        // Add to local list
        palettes.insert(palette, at: 0)

        // Kick off Ben's welcome message + tile suggestions in background
        let paletteId = palette.id
        Task {
            await initializeBenForPalette(
                paletteId: paletteId,
                title: title,
                vibes: vibes,
                startDate: startDate,
                endDate: endDate
            )
        }

        return palette.id
    }

    // MARK: - Load Single Palette

    func loadPalette(id: UUID) async {
        isLoadingPalette = true

        // Check if we already have this palette locally (just created)
        if let local = palettes.first(where: { $0.id == id }) {
            currentPalette = local
            currentTiles = local.tiles ?? []
        }

        do {
            currentPalette = try await supabase.fetchPaletteDetail(id: id)
            currentTiles = currentPalette?.tiles ?? []
        } catch {
            print("[PaletteStore] Failed to load palette: \(error)")
            // If we have no palette at all, create a placeholder
            if currentPalette == nil {
                currentPalette = Palette(
                    id: id,
                    title: "New Palette",
                    createdBy: UUID(),
                    status: .active,
                    createdAt: Date(),
                    updatedAt: Date()
                )
            }
        }

        isLoadingPalette = false
    }

    // MARK: - Ben's Initialization

    private func initializeBenForPalette(
        paletteId: UUID,
        title: String,
        vibes: String,
        startDate: Date,
        endDate: Date
    ) async {
        do {
            // 1. Create AI conversation
            let conversation = try await supabase.createConversation(paletteId: paletteId)

            // 2. Generate welcome message
            let welcomeMsg = try await ai.generateWelcomeMessage(
                paletteTitle: title,
                vibes: vibes,
                startDate: startDate,
                endDate: endDate,
                memberNames: []
            )

            // 3. Save to database
            _ = try await supabase.saveMessage(
                conversationId: conversation.id,
                role: .ai,
                content: welcomeMsg
            )

            // 4. Generate initial tile suggestions
            let suggestions = try await ai.generateTileSuggestions(
                paletteTitle: title,
                vibes: vibes,
                existingTiles: []
            )

            // 5. Add tiles to palette (with AI-generated images)
            var tilesToAdd: [(title: String, description: String?, imageURL: String?, category: String?)] = []
            for s in suggestions {
                let imageURL = await ai.generateTileImageURL(title: s.title, context: title)
                tilesToAdd.append((title: s.title, description: s.description as String?, imageURL: imageURL, category: s.category as String?))
            }
            let newTiles = try await supabase.addTileBatch(paletteId: paletteId, tiles: tilesToAdd)

            // 6. Update local state if we're viewing this palette
            if currentPalette?.id == paletteId {
                currentTiles.append(contentsOf: newTiles)
            }

            // 7. Save a follow-up message about the suggestions
            let suggestionNames = suggestions.map(\.title).joined(separator: ", ")
            let followUp = "Here are some suggestions to get you started: \(suggestionNames). Feel free to keep or skip any of them!"
            _ = try await supabase.saveMessage(
                conversationId: conversation.id,
                role: .ai,
                content: followUp
            )

        } catch {
            print("[PaletteStore] Ben init failed: \(error)")
        }
    }

    // MARK: - AI Chat

    func loadChat(paletteId: UUID) async {
        chatMessages = []
        currentConversationId = nil

        do {
            // Find or create conversation
            var conversation = try await supabase.fetchConversation(paletteId: paletteId)
            if conversation == nil {
                conversation = try await supabase.createConversation(paletteId: paletteId)
            }

            guard let conv = conversation else { return }
            currentConversationId = conv.id

            // Load existing messages
            let messages = try await supabase.fetchMessages(conversationId: conv.id)
            chatMessages = messages.map { msg in
                ChatDisplayMessage(
                    role: msg.role == .user ? .user : .ai,
                    content: msg.content,
                    suggestions: nil
                )
            }

            // If no messages, generate a welcome
            if chatMessages.isEmpty {
                isAIThinking = true
                let palette = currentPalette
                let welcome = try await ai.generateWelcomeMessage(
                    paletteTitle: palette?.title ?? "your plan",
                    vibes: palette?.vibes ?? "",
                    startDate: palette?.startDate ?? Date(),
                    endDate: palette?.endDate ?? Date(),
                    memberNames: []
                )
                _ = try await supabase.saveMessage(
                    conversationId: conv.id,
                    role: .ai,
                    content: welcome
                )
                chatMessages.append(ChatDisplayMessage(role: .ai, content: welcome, suggestions: nil))
                isAIThinking = false
            }
        } catch {
            print("[PaletteStore] Chat load failed: \(error)")
        }
    }

    func sendChatMessage(_ text: String) async {
        guard let convId = currentConversationId else { return }
        let palette = currentPalette

        // Add user message immediately
        chatMessages.append(ChatDisplayMessage(role: .user, content: text, suggestions: nil))

        // Save to DB
        let userId = supabase.currentUser?.id
        _ = try? await supabase.saveMessage(conversationId: convId, role: .user, content: text, userId: userId)

        // Get AI response
        isAIThinking = true

        do {
            let history = chatMessages.map { msg in
                AIMessage(
                    id: UUID(),
                    conversationId: convId,
                    role: msg.role == .user ? .user : .ai,
                    content: msg.content,
                    createdAt: Date()
                )
            }

            let response = try await ai.sendPaletteMessage(
                paletteTitle: palette?.title ?? "",
                vibes: palette?.vibes ?? "",
                tiles: currentTiles,
                members: [],
                conversationHistory: history,
                userMessage: text
            )

            // Save AI response
            _ = try? await supabase.saveMessage(conversationId: convId, role: .ai, content: response)

            chatMessages.append(ChatDisplayMessage(role: .ai, content: response, suggestions: nil))
        } catch {
            chatMessages.append(ChatDisplayMessage(
                role: .ai,
                content: "Sorry, I had trouble thinking about that. Try again?",
                suggestions: nil
            ))
        }

        isAIThinking = false
    }

    // MARK: - Vote Actions

    var currentVoteRoundId: UUID?

    func startVoteRound() async -> UUID {
        let roundId = UUID()
        currentVoteRoundId = roundId
        return roundId
    }

    // MARK: - Tile Actions

    func addTile(title: String, description: String? = nil) async {
        guard let paletteId = currentPalette?.id else { return }
        do {
            let tile = try await supabase.addTile(
                paletteId: paletteId,
                title: title,
                description: description,
                sortOrder: currentTiles.count
            )
            currentTiles.append(tile)
        } catch {
            print("[PaletteStore] Add tile failed: \(error)")
        }
    }
}

// MARK: - Chat Display Model

struct ChatDisplayMessage: Identifiable {
    let id = UUID()
    let role: Role
    let content: String
    let suggestions: [ChatTileSuggestion]?

    enum Role {
        case user, ai
    }
}
