import Foundation

@MainActor
final class HomeViewModel: ObservableObject {
    @Published var mineAddress: String
    @Published var partnerAddress: String
    @Published var maxCommuteMinutes: Double
    @Published private(set) var mineWorkplace: Workplace?
    @Published private(set) var partnerWorkplace: Workplace?
    @Published private(set) var recommendations: [Recommendation]
    @Published private(set) var isLoading = false
    @Published private(set) var statusMessage: String
    @Published private(set) var progressText: String?

    private let service: MapDataServing
    private let store: LocalPreferencesStoring
    private let engine: RecommendationEngine

    init(
        service: MapDataServing = AMapWebService(config: .load()),
        store: LocalPreferencesStoring = UserDefaultsPreferencesStore(),
        engine: RecommendationEngine = RecommendationEngine()
    ) {
        self.service = service
        self.store = store
        self.engine = engine

        if let saved = store.load() {
            mineAddress = saved.mineAddress
            partnerAddress = saved.partnerAddress
            maxCommuteMinutes = Double(saved.maxCommuteMinutes)
            mineWorkplace = saved.mineWorkplace
            partnerWorkplace = saved.partnerWorkplace
            recommendations = saved.recommendations
            statusMessage = saved.recommendations.isEmpty ? "输入公司地址后开始推荐" : "已恢复上次推荐"
        } else {
            mineAddress = ""
            partnerAddress = ""
            maxCommuteMinutes = 60
            recommendations = []
            statusMessage = "输入公司地址后开始推荐"
        }
    }

    var roundedMaxCommuteMinutes: Int {
        Int(maxCommuteMinutes.rounded())
    }

    var canRecommend: Bool {
        !mineAddress.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !partnerAddress.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !isLoading
    }

    func recommend() {
        guard canRecommend else { return }

        isLoading = true
        recommendations = []
        statusMessage = "正在定位公司地址"
        progressText = nil

        Task {
            do {
                let maxCommute = roundedMaxCommuteMinutes
                async let resolvedMine = service.resolveWorkplace(address: mineAddress, role: .mine)
                async let resolvedPartner = service.resolveWorkplace(address: partnerAddress, role: .partner)

                let mine = try await resolvedMine
                let partner = try await resolvedPartner

                guard mine.cityCode == partner.cityCode else {
                    throw HomeRecommendationError.crossCity
                }

                mineWorkplace = mine
                partnerWorkplace = partner
                statusMessage = "正在寻找地铁站候选"

                let midpoint = Coordinate.midpoint(mine.coordinate, partner.coordinate)
                let stations = try await service.searchStations(near: midpoint, cityCode: mine.cityCode)

                statusMessage = "正在计算地铁公交通勤"
                var estimates: [CandidateStation.ID: [WorkplaceRole: CommuteEstimate]] = [:]

                for (index, station) in stations.enumerated() {
                    progressText = "\(index + 1)/\(stations.count)"

                    do {
                        async let mineEstimate = service.commuteEstimate(from: station, to: mine, maxCommuteMinutes: maxCommute)
                        async let partnerEstimate = service.commuteEstimate(from: station, to: partner, maxCommuteMinutes: maxCommute)
                        let pair = try await [mineEstimate, partnerEstimate]

                        estimates[station.id] = Dictionary(uniqueKeysWithValues: pair.map { ($0.workplaceRole, $0) })
                    } catch {
                        continue
                    }
                }

                let ranked = engine.makeRecommendations(
                    stations: stations,
                    estimates: estimates,
                    maxCommuteMinutes: maxCommute
                )

                recommendations = Array(ranked.prefix(20))
                statusMessage = recommendations.isEmpty ? "没有找到满足通勤上限的地铁站" : "找到 \(recommendations.count) 个可重点看的区域"
                progressText = nil
                saveCurrentState()
            } catch {
                recommendations = []
                progressText = nil
                statusMessage = error.localizedDescription
            }

            isLoading = false
        }
    }

    func saveCurrentState() {
        store.save(
            SavedHomeState(
                mineAddress: mineAddress,
                partnerAddress: partnerAddress,
                maxCommuteMinutes: roundedMaxCommuteMinutes,
                mineWorkplace: mineWorkplace,
                partnerWorkplace: partnerWorkplace,
                recommendations: recommendations
            )
        )
    }
}

enum HomeRecommendationError: LocalizedError {
    case crossCity

    var errorDescription: String? {
        switch self {
        case .crossCity:
            return "两家公司不在同一个城市，第一版暂不支持跨城推荐"
        }
    }
}

