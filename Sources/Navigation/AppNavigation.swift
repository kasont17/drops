import SwiftUI
import Observation

// MARK: - App Navigation

enum AppRoute: Hashable {
    case home
    case create
    case createDates(title: String)
    case createDetails(title: String, startDate: Date, endDate: Date)
    case createInvite(title: String, startDate: Date, endDate: Date, details: String)
    case palette(id: UUID)
    case aiChat(paletteId: UUID)
    case voteRound(roundId: UUID)
    case voteResult(roundId: UUID)
    case decision(decisionId: UUID)
    case map(paletteId: UUID)
    case timeline(paletteId: UUID)
    case profile(userId: UUID?)
    case invite(code: String)
}

@Observable
final class AppRouter {
    var path = NavigationPath()

    func navigate(to route: AppRoute) {
        path.append(route)
    }

    func goBack() {
        if !path.isEmpty {
            path.removeLast()
        }
    }

    func goToRoot() {
        path = NavigationPath()
    }
}
