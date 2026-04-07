import Foundation

// MARK: - App Configuration
// TODO: Move secrets to .xcconfig or environment variables before shipping

enum Config {
    // MARK: Supabase
    // 1. Go to https://supabase.com/dashboard
    // 2. Create a new project (or use existing)
    // 3. Go to Settings → API
    // 4. Copy the URL and anon key below

    static let supabaseURL = "https://ygtrhlkuzqsdmgwnpfzk.supabase.co"
    static let supabaseAnonKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InlndHJobGt1enFzZG1nd25wZnprIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzQ1MDc5MTcsImV4cCI6MjA5MDA4MzkxN30.1adbRq2pECGWd-wqDkGRZy8tNXjAYnyHUzBZ1xzdeqg"

    // MARK: APE API
    // Using the wearables-ape.io API for AI features
    // Token from: https://api.wearables-ape.io/docs

    static let apeBaseURL = "https://api.wearables-ape.io"
    static let apeToken = "61ae71e7-fbc1-492a-b51d-b7d3eddc6330"
    static let apeDefaultModel = "claude-sonnet-4.6"

    // MARK: Deep Links
    static let appScheme = "drops"
    static let webDomain = "drops.app"
    static let inviteBasePath = "/join/"
}
