import Foundation

struct RecommendationEngine {
    var balanceThresholdMinutes: Int = 15

    func makeRecommendations(
        stations: [CandidateStation],
        estimates: [CandidateStation.ID: [WorkplaceRole: CommuteEstimate]],
        maxCommuteMinutes: Int
    ) -> [Recommendation] {
        stations.compactMap { station in
            guard
                let stationEstimates = estimates[station.id],
                let mine = stationEstimates[.mine],
                let partner = stationEstimates[.partner],
                mine.minutes <= maxCommuteMinutes,
                partner.minutes <= maxCommuteMinutes
            else {
                return nil
            }

            let difference = abs(mine.minutes - partner.minutes)
            let maxCommute = max(mine.minutes, partner.minutes)
            let totalCommute = mine.minutes + partner.minutes
            let tag: RecommendationTag = difference <= balanceThresholdMinutes ? .recommended : .considerable
            let score = Double(maxCommute) + Double(difference) * 0.75 + Double(totalCommute) * 0.15

            return Recommendation(
                station: station,
                mineMinutes: mine.minutes,
                partnerMinutes: partner.minutes,
                differenceMinutes: difference,
                score: score,
                tag: tag
            )
        }
        .sorted { lhs, rhs in
            if lhs.tag != rhs.tag {
                return lhs.tag == .recommended
            }

            if lhs.score != rhs.score {
                return lhs.score < rhs.score
            }

            return lhs.station.name.localizedStandardCompare(rhs.station.name) == .orderedAscending
        }
    }
}

