import Foundation

struct AMapConfig: Equatable {
    var iosKey: String
    var webServiceKey: String

    var hasIOSKey: Bool { !iosKey.isEmpty }
    var hasWebServiceKey: Bool { !webServiceKey.isEmpty }

    static func load(bundle: Bundle = .main) -> AMapConfig {
        AMapConfig(
            iosKey: clean(bundle.object(forInfoDictionaryKey: "AMapIOSKey")),
            webServiceKey: clean(bundle.object(forInfoDictionaryKey: "AMapWebServiceKey"))
        )
    }

    private static func clean(_ rawValue: Any?) -> String {
        guard let value = rawValue as? String else { return "" }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)

        if trimmed.isEmpty || trimmed.hasPrefix("$(") || trimmed.contains("your-") {
            return ""
        }

        return trimmed
    }
}

