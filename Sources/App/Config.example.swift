import Foundation

// MARK: - App Configuration
// Copy this file to Config.swift and fill in your keys.
// Config.swift is gitignored and will not be committed.

enum Config {
    // MARK: Supabase
    // 1. Go to https://supabase.com/dashboard
    // 2. Create a new project (or use existing)
    // 3. Go to Settings → API
    // 4. Copy the URL and anon key below

    static let supabaseURL = "YOUR_SUPABASE_URL"
    static let supabaseAnonKey = "YOUR_SUPABASE_ANON_KEY"

    // MARK: APE API
    // Using the wearables-ape.io API for AI features
    // Token from: https://api.wearables-ape.io/docs

    static let apeBaseURL = "https://api.wearables-ape.io"
    static let apeToken = "YOUR_APE_TOKEN"
    static let apeDefaultModel = "claude-sonnet-4.6"

    // MARK: Deep Links
    static let appScheme = "drops"
    static let webDomain = "drops.app"
    static let inviteBasePath = "/join/"
}
