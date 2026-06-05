import Foundation

protocol MapDataServing {
    func resolveWorkplace(address: String, role: WorkplaceRole) async throws -> Workplace
    func searchStations(near coordinate: Coordinate, cityCode: String) async throws -> [CandidateStation]
    func commuteEstimate(from station: CandidateStation, to workplace: Workplace, maxCommuteMinutes: Int) async throws -> CommuteEstimate
}

enum AMapAPIError: LocalizedError, Equatable {
    case missingWebServiceKey
    case invalidURL
    case requestFailed(String)
    case emptyGeocodeResult
    case emptyStationResult
    case emptyTransitResult
    case invalidCoordinate(String)

    var errorDescription: String? {
        switch self {
        case .missingWebServiceKey:
            return "还没有配置高德 Web 服务 Key"
        case .invalidURL:
            return "高德请求地址无效"
        case .requestFailed(let message):
            return message
        case .emptyGeocodeResult:
            return "没有找到这个公司地址"
        case .emptyStationResult:
            return "附近没有找到地铁站候选"
        case .emptyTransitResult:
            return "没有找到可用的地铁公交路线"
        case .invalidCoordinate:
            return "高德返回了无法识别的坐标"
        }
    }
}

struct AMapWebService: MapDataServing {
    private let config: AMapConfig
    private let session: URLSession
    private let decoder = JSONDecoder()
    private let baseURL = URL(string: "https://restapi.amap.com")!

    init(config: AMapConfig, session: URLSession = .shared) {
        self.config = config
        self.session = session
    }

    func resolveWorkplace(address: String, role: WorkplaceRole) async throws -> Workplace {
        guard config.hasWebServiceKey else { throw AMapAPIError.missingWebServiceKey }

        let response: GeocodeResponse = try await get(
            path: "/v3/geocode/geo",
            queryItems: [
                URLQueryItem(name: "address", value: address),
                URLQueryItem(name: "output", value: "JSON")
            ]
        )

        guard let geocode = response.geocodes.first else {
            throw AMapAPIError.emptyGeocodeResult
        }

        let coordinate = try Self.parseCoordinate(geocode.location)
        let displayName = geocode.formattedAddress.isEmpty ? role.title : geocode.formattedAddress
        let cityCode = geocode.citycode.value.isEmpty ? geocode.adcode : geocode.citycode.value

        return Workplace(
            role: role,
            name: displayName,
            address: address,
            poiID: "\(role.rawValue)-\(geocode.adcode)-\(geocode.location)",
            coordinate: coordinate,
            cityCode: cityCode
        )
    }

    func searchStations(near coordinate: Coordinate, cityCode: String) async throws -> [CandidateStation] {
        guard config.hasWebServiceKey else { throw AMapAPIError.missingWebServiceKey }

        var stations: [CandidateStation] = []

        for page in 1...3 {
            let response: PlaceAroundResponse = try await get(
                path: "/v3/place/around",
                queryItems: [
                    URLQueryItem(name: "location", value: Self.formatCoordinate(coordinate)),
                    URLQueryItem(name: "keywords", value: "地铁站"),
                    URLQueryItem(name: "types", value: "150500"),
                    URLQueryItem(name: "city", value: cityCode),
                    URLQueryItem(name: "citylimit", value: "true"),
                    URLQueryItem(name: "radius", value: "30000"),
                    URLQueryItem(name: "offset", value: "25"),
                    URLQueryItem(name: "page", value: "\(page)"),
                    URLQueryItem(name: "sortrule", value: "distance"),
                    URLQueryItem(name: "output", value: "JSON")
                ]
            )

            let pageStations = try response.pois.compactMap { poi -> CandidateStation? in
                guard !poi.name.isEmpty else { return nil }
                let coordinate = try Self.parseCoordinate(poi.location)
                return CandidateStation(
                    id: poi.id.isEmpty ? "\(poi.name)-\(poi.location)" : poi.id,
                    name: Self.cleanedStationName(poi.name),
                    coordinate: coordinate,
                    cityCode: poi.citycode.value.isEmpty ? cityCode : poi.citycode.value
                )
            }

            stations.append(contentsOf: pageStations)
        }

        let deduped = Self.deduplicate(stations).prefix(60)
        let result = Array(deduped)

        if result.isEmpty {
            throw AMapAPIError.emptyStationResult
        }

        return result
    }

    func commuteEstimate(from station: CandidateStation, to workplace: Workplace, maxCommuteMinutes: Int) async throws -> CommuteEstimate {
        guard config.hasWebServiceKey else { throw AMapAPIError.missingWebServiceKey }

        let response: TransitResponse = try await get(
            path: "/v5/direction/transit/integrated",
            queryItems: [
                URLQueryItem(name: "origin", value: Self.formatCoordinate(station.coordinate)),
                URLQueryItem(name: "destination", value: Self.formatCoordinate(workplace.coordinate)),
                URLQueryItem(name: "city1", value: station.cityCode),
                URLQueryItem(name: "city2", value: workplace.cityCode),
                URLQueryItem(name: "date", value: Self.nextWeekdayDateString()),
                URLQueryItem(name: "time", value: "08:30"),
                URLQueryItem(name: "strategy", value: "0"),
                URLQueryItem(name: "show_fields", value: "cost,navi")
            ]
        )

        guard let transit = response.route.transits.min(by: { $0.duration.seconds < $1.duration.seconds }) else {
            throw AMapAPIError.emptyTransitResult
        }

        let minutes = max(1, Int(ceil(Double(transit.duration.seconds) / 60.0)))

        return CommuteEstimate(
            stationID: station.id,
            workplaceRole: workplace.role,
            minutes: minutes,
            routeSummary: transit.summary(minutes: minutes),
            exceedsLimit: minutes > maxCommuteMinutes
        )
    }

    private func get<T: Decodable>(path: String, queryItems: [URLQueryItem]) async throws -> T {
        var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)
        components?.queryItems = [URLQueryItem(name: "key", value: config.webServiceKey)] + queryItems

        guard let url = components?.url else { throw AMapAPIError.invalidURL }

        let (data, response) = try await session.data(from: url)

        if let httpResponse = response as? HTTPURLResponse, !(200..<300).contains(httpResponse.statusCode) {
            throw AMapAPIError.requestFailed("高德请求失败：HTTP \(httpResponse.statusCode)")
        }

        let envelope = try decoder.decode(StatusEnvelope.self, from: data)
        guard envelope.status == "1" else {
            throw AMapAPIError.requestFailed(envelope.info ?? "高德请求失败")
        }

        return try decoder.decode(T.self, from: data)
    }
}

extension AMapWebService {
    static func parseCoordinate(_ value: String) throws -> Coordinate {
        let parts = value.split(separator: ",").map(String.init)

        guard
            parts.count == 2,
            let longitude = Double(parts[0]),
            let latitude = Double(parts[1])
        else {
            throw AMapAPIError.invalidCoordinate(value)
        }

        return Coordinate(latitude: latitude, longitude: longitude)
    }

    static func formatCoordinate(_ coordinate: Coordinate) -> String {
        "\(coordinate.longitude),\(coordinate.latitude)"
    }

    static func cleanedStationName(_ name: String) -> String {
        name
            .replacingOccurrences(of: "(地铁站)", with: "")
            .replacingOccurrences(of: "地铁站", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func deduplicate(_ stations: [CandidateStation]) -> [CandidateStation] {
        var seen = Set<String>()
        var result: [CandidateStation] = []

        for station in stations {
            let key = "\(station.name)-\(String(format: "%.4f", station.coordinate.latitude))-\(String(format: "%.4f", station.coordinate.longitude))"
            guard !seen.contains(key) else { continue }
            seen.insert(key)
            result.append(station)
        }

        return result
    }

    static func nextWeekdayDateString(today: Date = Date(), calendar: Calendar = .current) -> String {
        var nextDate = today

        repeat {
            nextDate = calendar.date(byAdding: .day, value: 1, to: nextDate) ?? nextDate
        } while calendar.isDateInWeekend(nextDate)

        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: nextDate)
    }
}

struct FlexibleString: Decodable, Equatable {
    var value: String

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()

        if let string = try? container.decode(String.self) {
            value = string
        } else if let strings = try? container.decode([String].self) {
            value = strings.first ?? ""
        } else if let int = try? container.decode(Int.self) {
            value = "\(int)"
        } else {
            value = ""
        }
    }
}

struct FlexibleSeconds: Decodable, Equatable {
    var seconds: Int

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()

        if let int = try? container.decode(Int.self) {
            seconds = int
        } else if let string = try? container.decode(String.self), let int = Int(string) {
            seconds = int
        } else {
            seconds = 0
        }
    }
}

struct StatusEnvelope: Decodable {
    var status: String
    var info: String?
}

struct GeocodeResponse: Decodable {
    var status: String
    var geocodes: [Geocode]
}

struct Geocode: Decodable {
    var formattedAddress: String
    var country: String
    var province: FlexibleString
    var city: FlexibleString
    var citycode: FlexibleString
    var adcode: String
    var location: String

    private enum CodingKeys: String, CodingKey {
        case formattedAddress = "formatted_address"
        case country
        case province
        case city
        case citycode
        case adcode
        case location
    }
}

struct PlaceAroundResponse: Decodable {
    var status: String
    var pois: [POI]
}

struct POI: Decodable {
    var id: String
    var name: String
    var type: String
    var citycode: FlexibleString
    var adcode: String
    var location: String
}

struct TransitResponse: Decodable {
    var status: String
    var route: TransitRoute
}

struct TransitRoute: Decodable {
    var transits: [TransitOption]
}

struct TransitOption: Decodable {
    var duration: FlexibleSeconds
    var cost: FlexibleString?
    var segments: [TransitSegment]?

    func summary(minutes: Int) -> String {
        guard let firstLine = segments?
            .compactMap({ $0.bus?.buslines?.first?.name })
            .first(where: { !$0.isEmpty })
        else {
            return "公交/地铁约 \(minutes) 分钟"
        }

        return "\(firstLine) 等，约 \(minutes) 分钟"
    }
}

struct TransitSegment: Decodable {
    var bus: TransitBus?
}

struct TransitBus: Decodable {
    var buslines: [TransitBusline]?
}

struct TransitBusline: Decodable {
    var name: String?
}

