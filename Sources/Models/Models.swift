import Foundation

// MARK: - User

struct DropUser: Identifiable, Codable, Hashable {
    let id: UUID
    var username: String
    var displayName: String
    var avatarURL: URL?
    var createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, username
        case displayName = "display_name"
        case avatarURL = "avatar_url"
        case createdAt = "created_at"
    }
}

// MARK: - Friendship

struct Friendship: Identifiable, Codable {
    let id: UUID
    let userId: UUID
    let friendId: UUID
    var status: FriendshipStatus
    var createdAt: Date

    enum FriendshipStatus: String, Codable {
        case pending, accepted
    }
}

// MARK: - Palette

struct Palette: Identifiable, Codable {
    let id: UUID
    var title: String
    let createdBy: UUID
    var startDate: Date?
    var endDate: Date?
    var vibes: String?
    var status: PaletteStatus
    var createdAt: Date
    var updatedAt: Date

    // Joined data (not stored, populated by queries)
    var members: [PaletteMember]?
    var tiles: [Tile]?
    var recentActivity: String?

    enum PaletteStatus: String, Codable {
        case active, voting, decided, archived
    }

    enum CodingKeys: String, CodingKey {
        case id, title
        case createdBy = "created_by"
        case startDate = "start_date"
        case endDate = "end_date"
        case vibes, status
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case members, tiles, recentActivity
    }
}

struct PaletteMember: Identifiable, Codable, Hashable {
    var id: UUID { userId }
    let paletteId: UUID
    let userId: UUID
    var role: Role
    var joinedAt: Date
    var user: DropUser?

    enum Role: String, Codable {
        case owner, member
    }

    enum CodingKeys: String, CodingKey {
        case paletteId = "palette_id"
        case userId = "user_id"
        case role
        case joinedAt = "joined_at"
        case user
    }
}

// MARK: - Tile

struct Tile: Identifiable, Codable {
    let id: UUID
    let paletteId: UUID
    var addedBy: UUID?
    var source: TileSource
    var title: String
    var description: String?
    var imageURL: URL?
    var category: String?
    var location: TileLocation?
    var metadata: TileMetadata?
    var status: TileStatus
    var position: TilePosition?
    var sortOrder: Int
    var createdAt: Date

    // Joined
    var addedByUser: DropUser?
    var reactions: [Reaction]?

    enum TileSource: String, Codable {
        case user, ai
    }

    enum TileStatus: String, Codable {
        case active, kept, dismissed
    }

    enum CodingKeys: String, CodingKey {
        case id
        case paletteId = "palette_id"
        case addedBy = "added_by"
        case source, title, description
        case imageURL = "image_url"
        case category, location, metadata, status, position
        case sortOrder = "sort_order"
        case createdAt = "created_at"
        case addedByUser, reactions
    }
}

struct TileLocation: Codable, Hashable {
    var lat: Double
    var lng: Double
    var address: String?
    var area: String?
}

struct TileMetadata: Codable {
    var priceRange: String?
    var hours: String?
    var rating: Double?
    var url: URL?
}

struct TilePosition: Codable {
    var x: CGFloat
    var y: CGFloat
    var w: CGFloat
    var h: CGFloat
    var rotation: Double
}

// MARK: - Reaction

struct Reaction: Identifiable, Codable {
    let id: UUID
    let tileId: UUID
    let userId: UUID
    var emoji: String
    var createdAt: Date
    var user: DropUser?
}

// MARK: - Voting

struct VoteRound: Identifiable, Codable {
    let id: UUID
    let paletteId: UUID
    var roundNumber: Int
    var status: VoteRoundStatus
    var createdAt: Date
    var tiles: [Tile]?
    var votes: [Vote]?

    enum VoteRoundStatus: String, Codable {
        case active, completed
    }
}

struct Vote: Identifiable, Codable {
    let id: UUID
    let roundId: UUID
    let tileId: UUID
    let userId: UUID
    var vote: VoteChoice
    var createdAt: Date

    enum VoteChoice: String, Codable {
        case pass, intoIt = "into_it"
    }
}

struct Decision: Identifiable, Codable {
    let id: UUID
    let paletteId: UUID
    let roundId: UUID
    let winningTileId: UUID
    var createdAt: Date
    var winningTile: Tile?
}

// MARK: - Timeline

struct TimelineEntry: Identifiable, Codable {
    let id: UUID
    let paletteId: UUID
    var tileId: UUID?
    var title: String
    var scheduledAt: Date?
    var durationMinutes: Int?
    var addedBy: UUID?
    var sortOrder: Int
    var createdAt: Date
    var tile: Tile?
    var addedByUser: DropUser?
}

// MARK: - AI

struct AIConversation: Identifiable, Codable {
    let id: UUID
    let paletteId: UUID
    var apeConversationId: String?
    var createdAt: Date
    var messages: [AIMessage]?

    enum CodingKeys: String, CodingKey {
        case id
        case paletteId = "palette_id"
        case apeConversationId = "ape_conversation_id"
        case createdAt = "created_at"
        case messages
    }
}

struct AIMessage: Identifiable, Codable {
    let id: UUID
    let conversationId: UUID
    var role: MessageRole
    var content: String
    var userId: UUID?
    var actionTaken: AIAction?
    var createdAt: Date

    enum MessageRole: String, Codable {
        case user, ai
    }

    enum CodingKeys: String, CodingKey {
        case id
        case conversationId = "conversation_id"
        case role, content
        case userId = "user_id"
        case actionTaken = "action_taken"
        case createdAt = "created_at"
    }
}

struct AIAction: Codable {
    var type: String           // "add_tiles", "remove_tiles", "suggest_timeline"
    var tileIds: [UUID]?
}

// MARK: - Sharing

struct PaletteInvite: Identifiable, Codable {
    let id: UUID
    let paletteId: UUID
    let invitedBy: UUID
    var inviteCode: String
    var inviteType: InviteType
    var invitedUserId: UUID?
    var invitedPhone: String?
    var status: InviteStatus
    var maxUses: Int?
    var uses: Int
    var expiresAt: Date?
    var createdAt: Date

    enum InviteType: String, Codable {
        case link, direct
    }

    enum InviteStatus: String, Codable {
        case pending, accepted, expired
    }

    var shareURL: URL {
        URL(string: "https://drop.app/join/\(inviteCode)")!
    }
}

// MARK: - Notifications

struct DropNotification: Identifiable, Codable {
    let id: UUID
    let userId: UUID
    var type: NotificationType
    var title: String
    var body: String?
    var paletteId: UUID?
    var tileId: UUID?
    var fromUserId: UUID?
    var read: Bool
    var createdAt: Date

    enum NotificationType: String, Codable {
        case invite, reaction, voteReady = "vote_ready"
        case voteComplete = "vote_complete", decision
        case friendAddedTile = "friend_added_tile"
        case friendJoined = "friend_joined"
        case aiSuggestion = "ai_suggestion"
    }
}
