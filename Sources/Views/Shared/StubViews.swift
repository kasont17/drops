import SwiftUI

// MARK: - Stub Views (to be implemented)

struct MapOverviewView: View {
    var body: some View {
        Text("Map Overview")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.dropBackground)
            .navigationBarHidden(true)
    }
}

struct InviteAcceptView: View {
    let code: String
    var body: some View {
        Text("Joining palette...")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.dropBackground)
            .navigationBarHidden(true)
    }
}
