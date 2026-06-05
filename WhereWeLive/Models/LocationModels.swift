import Foundation
import CoreLocation

enum WorkplaceRole: String, Codable, CaseIterable, Identifiable {
    case mine
    case partner

    var id: String { rawValue }

    var title: String {
        switch self {
        case .mine:
            return "我公司"
        case .partner:
            return "她公司"
        }
    }
}

struct Coordinate: Codable, Equatable, Hashable {
    var latitude: Double
    var longitude: Double

    var clLocationCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    static func midpoint(_ lhs: Coordinate, _ rhs: Coordinate) -> Coordinate {
        Coordinate(
            latitude: (lhs.latitude + rhs.latitude) / 2,
            longitude: (lhs.longitude + rhs.longitude) / 2
        )
    }
}

struct Workplace: Codable, Equatable, Identifiable {
    var id: String { poiID.isEmpty ? "\(role.rawValue)-\(address)" : poiID }

    var role: WorkplaceRole
    var name: String
    var address: String
    var poiID: String
    var coordinate: Coordinate
    var cityCode: String
}

struct CandidateStation: Codable, Equatable, Hashable, Identifiable {
    var id: String
    var name: String
    var coordinate: Coordinate
    var cityCode: String
}

struct CommuteEstimate: Codable, Equatable {
    var stationID: CandidateStation.ID
    var workplaceRole: WorkplaceRole
    var minutes: Int
    var routeSummary: String
    var exceedsLimit: Bool
}

enum RecommendationTag: String, Codable {
    case recommended
    case considerable

    var title: String {
        switch self {
        case .recommended:
            return "很合适"
        case .considerable:
            return "可考虑"
        }
    }
}

struct Recommendation: Codable, Equatable, Identifiable {
    var id: CandidateStation.ID { station.id }

    var station: CandidateStation
    var mineMinutes: Int
    var partnerMinutes: Int
    var differenceMinutes: Int
    var score: Double
    var tag: RecommendationTag

    var maxCommuteMinutes: Int {
        max(mineMinutes, partnerMinutes)
    }
}

