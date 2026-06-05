import SwiftUI

@main
struct WhereWeLiveApp: App {
    private let config = AMapConfig.load()

    init() {
        AppBootstrap.configureAMapIfAvailable(config: AMapConfig.load())
    }

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: HomeViewModel(service: AMapWebService(config: config)))
        }
    }
}

