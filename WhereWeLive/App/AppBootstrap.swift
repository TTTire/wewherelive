import Foundation

#if canImport(AMapFoundationKit)
import AMapFoundationKit
#endif

#if canImport(MAMapKit)
import MAMapKit
#endif

enum AppBootstrap {
    static func configureAMapIfAvailable(config: AMapConfig) {
        #if canImport(MAMapKit)
        MAMapView.updatePrivacyShow(.didShow, privacyInfo: .didContain)
        MAMapView.updatePrivacyAgree(.didAgree)
        #endif

        #if canImport(AMapFoundationKit)
        if config.hasIOSKey {
            AMapServices.shared().apiKey = config.iosKey
        }
        #endif
    }
}

