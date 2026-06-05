import Foundation

struct PreviewMapDataService: MapDataServing {
    func resolveWorkplace(address: String, role: WorkplaceRole) async throws -> Workplace {
        switch role {
        case .mine:
            return Workplace(
                role: .mine,
                name: "陆家嘴中心",
                address: address,
                poiID: "preview-mine",
                coordinate: Coordinate(latitude: 31.2397, longitude: 121.4998),
                cityCode: "021"
            )
        case .partner:
            return Workplace(
                role: .partner,
                name: "静安嘉里中心",
                address: address,
                poiID: "preview-partner",
                coordinate: Coordinate(latitude: 31.2252, longitude: 121.4586),
                cityCode: "021"
            )
        }
    }

    func searchStations(near coordinate: Coordinate, cityCode: String) async throws -> [CandidateStation] {
        [
            CandidateStation(id: "preview-1", name: "南京东路", coordinate: Coordinate(latitude: 31.2385, longitude: 121.4845), cityCode: cityCode),
            CandidateStation(id: "preview-2", name: "人民广场", coordinate: Coordinate(latitude: 31.2327, longitude: 121.4750), cityCode: cityCode),
            CandidateStation(id: "preview-3", name: "汉中路", coordinate: Coordinate(latitude: 31.2417, longitude: 121.4598), cityCode: cityCode)
        ]
    }

    func commuteEstimate(from station: CandidateStation, to workplace: Workplace, maxCommuteMinutes: Int) async throws -> CommuteEstimate {
        let minutes: Int

        switch (station.id, workplace.role) {
        case ("preview-1", .mine):
            minutes = 18
        case ("preview-1", .partner):
            minutes = 23
        case ("preview-2", .mine):
            minutes = 24
        case ("preview-2", .partner):
            minutes = 18
        case ("preview-3", .mine):
            minutes = 34
        default:
            minutes = 15
        }

        return CommuteEstimate(
            stationID: station.id,
            workplaceRole: workplace.role,
            minutes: minutes,
            routeSummary: "预览路线约 \(minutes) 分钟",
            exceedsLimit: minutes > maxCommuteMinutes
        )
    }
}

