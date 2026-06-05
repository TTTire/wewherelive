import Foundation

struct SavedHomeState: Codable, Equatable {
    var mineAddress: String
    var partnerAddress: String
    var maxCommuteMinutes: Int
    var mineWorkplace: Workplace?
    var partnerWorkplace: Workplace?
    var recommendations: [Recommendation]
}

protocol LocalPreferencesStoring {
    func load() -> SavedHomeState?
    func save(_ state: SavedHomeState)
}

struct UserDefaultsPreferencesStore: LocalPreferencesStoring {
    private let defaults: UserDefaults
    private let key = "where-we-live.saved-home-state"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> SavedHomeState? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(SavedHomeState.self, from: data)
    }

    func save(_ state: SavedHomeState) {
        guard let data = try? JSONEncoder().encode(state) else { return }
        defaults.set(data, forKey: key)
    }
}

