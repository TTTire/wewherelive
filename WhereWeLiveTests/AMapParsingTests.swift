import XCTest
@testable import WhereWeLive

final class AMapParsingTests: XCTestCase {
    func testParsesAmapCoordinateOrder() throws {
        let coordinate = try AMapWebService.parseCoordinate("121.4998,31.2397")

        XCTAssertEqual(coordinate.longitude, 121.4998, accuracy: 0.0001)
        XCTAssertEqual(coordinate.latitude, 31.2397, accuracy: 0.0001)
    }

    func testDecodesGeocodeResponseWithStringCityCode() throws {
        let json = """
        {
          "status": "1",
          "geocodes": [
            {
              "formatted_address": "上海市浦东新区陆家嘴",
              "country": "中国",
              "province": "上海市",
              "city": [],
              "citycode": "021",
              "adcode": "310115",
              "location": "121.4998,31.2397"
            }
          ]
        }
        """.data(using: .utf8)!

        let response = try JSONDecoder().decode(GeocodeResponse.self, from: json)

        XCTAssertEqual(response.geocodes.first?.citycode.value, "021")
        XCTAssertEqual(response.geocodes.first?.city.value, "")
    }

    func testDecodesTransitDurationAsString() throws {
        let json = """
        {
          "status": "1",
          "route": {
            "transits": [
              {
                "duration": "2700",
                "cost": "4",
                "segments": [
                  {
                    "bus": {
                      "buslines": [
                        { "name": "地铁2号线" }
                      ]
                    }
                  }
                ]
              }
            ]
          }
        }
        """.data(using: .utf8)!

        let response = try JSONDecoder().decode(TransitResponse.self, from: json)

        XCTAssertEqual(response.route.transits.first?.duration.seconds, 2700)
        XCTAssertEqual(response.route.transits.first?.summary(minutes: 45), "地铁2号线 等，约 45 分钟")
    }

    func testDeduplicatesStationCandidatesByNameAndLocation() {
        let station = CandidateStation(
            id: "a",
            name: "人民广场",
            coordinate: Coordinate(latitude: 31.2327, longitude: 121.4750),
            cityCode: "021"
        )
        let duplicate = CandidateStation(
            id: "b",
            name: "人民广场",
            coordinate: Coordinate(latitude: 31.23271, longitude: 121.47501),
            cityCode: "021"
        )

        XCTAssertEqual(AMapWebService.deduplicate([station, duplicate]).count, 1)
    }
}

