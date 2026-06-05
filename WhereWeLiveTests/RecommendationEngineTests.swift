import XCTest
@testable import WhereWeLive

final class RecommendationEngineTests: XCTestCase {
    func testRanksBalancedStationsBeforeConsiderableStations() {
        let engine = RecommendationEngine(balanceThresholdMinutes: 15)
        let balanced = station(id: "balanced", name: "人民广场")
        let uneven = station(id: "uneven", name: "远一点")

        let result = engine.makeRecommendations(
            stations: [uneven, balanced],
            estimates: [
                balanced.id: [
                    .mine: estimate(stationID: balanced.id, role: .mine, minutes: 35),
                    .partner: estimate(stationID: balanced.id, role: .partner, minutes: 45)
                ],
                uneven.id: [
                    .mine: estimate(stationID: uneven.id, role: .mine, minutes: 20),
                    .partner: estimate(stationID: uneven.id, role: .partner, minutes: 50)
                ]
            ],
            maxCommuteMinutes: 60
        )

        XCTAssertEqual(result.map(\.station.id), ["balanced", "uneven"])
        XCTAssertEqual(result[0].tag, .recommended)
        XCTAssertEqual(result[1].tag, .considerable)
    }

    func testFiltersStationsOverCommuteLimit() {
        let engine = RecommendationEngine(balanceThresholdMinutes: 15)
        let station = station(id: "over-limit", name: "太远站")

        let result = engine.makeRecommendations(
            stations: [station],
            estimates: [
                station.id: [
                    .mine: estimate(stationID: station.id, role: .mine, minutes: 61),
                    .partner: estimate(stationID: station.id, role: .partner, minutes: 40)
                ]
            ],
            maxCommuteMinutes: 60
        )

        XCTAssertTrue(result.isEmpty)
    }

    func testCalculatesDifferenceAndScore() {
        let engine = RecommendationEngine(balanceThresholdMinutes: 15)
        let station = station(id: "score", name: "南京东路")

        let result = engine.makeRecommendations(
            stations: [station],
            estimates: [
                station.id: [
                    .mine: estimate(stationID: station.id, role: .mine, minutes: 30),
                    .partner: estimate(stationID: station.id, role: .partner, minutes: 42)
                ]
            ],
            maxCommuteMinutes: 60
        )

        XCTAssertEqual(result.first?.differenceMinutes, 12)
        XCTAssertEqual(result.first?.maxCommuteMinutes, 42)
        XCTAssertEqual(result.first?.tag, .recommended)
        XCTAssertEqual(result.first?.score ?? 0, 42 + 12 * 0.75 + 72 * 0.15, accuracy: 0.001)
    }

    private func station(id: String, name: String) -> CandidateStation {
        CandidateStation(
            id: id,
            name: name,
            coordinate: Coordinate(latitude: 31.2, longitude: 121.4),
            cityCode: "021"
        )
    }

    private func estimate(stationID: CandidateStation.ID, role: WorkplaceRole, minutes: Int) -> CommuteEstimate {
        CommuteEstimate(
            stationID: stationID,
            workplaceRole: role,
            minutes: minutes,
            routeSummary: "约 \(minutes) 分钟",
            exceedsLimit: false
        )
    }
}

