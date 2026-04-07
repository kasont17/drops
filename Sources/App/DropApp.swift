import SwiftUI

@main
struct DropsApp: App {
    @State private var router = AppRouter()
    @State private var store = PaletteStore()

    var body: some Scene {
        WindowGroup {
            @Bindable var router = router

            NavigationStack(path: $router.path) {
                HomeView()
                    .navigationDestination(for: AppRoute.self) { route in
                        routeView(for: route)
                    }
            }
            .environment(router)
            .environment(store)
            .tint(.dropAccentSolid)
            .onAppear {
                // Auto sign-in for demo
                SupabaseService.shared.signInDemo()
            }
        }
    }

    @ViewBuilder
    private func routeView(for route: AppRoute) -> some View {
        switch route {
        case .home:
            HomeView()
        case .create:
            CreateView()
        case .createDates(let title):
            CreateDatesView(paletteTitle: title)
        case .createDetails(let title, let startDate, let endDate):
            CreateDetailsView(paletteTitle: title, startDate: startDate, endDate: endDate)
        case .createInvite(let title, let startDate, let endDate, let details):
            CreateInviteView(paletteTitle: title, startDate: startDate, endDate: endDate, details: details)
        case .palette(let id):
            PaletteView(paletteId: id)
        case .aiChat(let paletteId):
            AIChatView(paletteId: paletteId)
        case .voteRound(let roundId):
            VoteRoundView(roundId: roundId)
        case .voteResult(let roundId):
            VoteResultView(roundId: roundId)
        case .decision(let decisionId):
            DecisionCardView(decisionId: decisionId)
        case .map(let paletteId):
            PaletteMapView(paletteId: paletteId)
        case .timeline(let paletteId):
            PaletteTimelineView(paletteId: paletteId)
        case .profile(let userId):
            ProfileView(userId: userId)
        case .invite(let code):
            InviteAcceptView(code: code)
        }
    }
}
