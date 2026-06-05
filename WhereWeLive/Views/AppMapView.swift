import SwiftUI
import MapKit

#if canImport(MAMapKit)
import MAMapKit
#endif

struct AppMapView: View {
    var mineWorkplace: Workplace?
    var partnerWorkplace: Workplace?
    var recommendations: [Recommendation]

    var body: some View {
        #if canImport(MAMapKit)
        AMapNativeMapView(
            mineWorkplace: mineWorkplace,
            partnerWorkplace: partnerWorkplace,
            recommendations: recommendations
        )
        #else
        AppleMapFallbackView(
            mineWorkplace: mineWorkplace,
            partnerWorkplace: partnerWorkplace,
            recommendations: recommendations
        )
        #endif
    }
}

private struct AppleMapFallbackView: View {
    var mineWorkplace: Workplace?
    var partnerWorkplace: Workplace?
    var recommendations: [Recommendation]

    @State private var position: MapCameraPosition = .automatic

    var body: some View {
        Map(position: $position) { mapContent }
        .mapStyle(.standard(elevation: .flat, emphasis: .muted))
        .onAppear {
            updateCamera()
        }
        .onChange(of: mineWorkplace) { _, _ in updateCamera() }
        .onChange(of: partnerWorkplace) { _, _ in updateCamera() }
        .onChange(of: recommendations) { _, _ in updateCamera() }
    }

    @MapContentBuilder
    private var mapContent: some MapContent {
        heatZones
        workplaceMarkers
        stationMarkers
    }

    @MapContentBuilder
    private var heatZones: some MapContent {
        ForEach(Array(recommendations.prefix(8))) { recommendation in
            MapCircle(
                center: recommendation.station.coordinate.clLocationCoordinate,
                radius: recommendation.tag == .recommended ? 1_200 : 850
            )
            .foregroundStyle((recommendation.tag == .recommended ? AppPalette.mint : AppPalette.honey).opacity(0.14))
            .mapOverlayLevel(level: .aboveRoads)
        }
    }

    @MapContentBuilder
    private var workplaceMarkers: some MapContent {
        if let mineWorkplace {
            Annotation(mineWorkplace.role.title, coordinate: mineWorkplace.coordinate.clLocationCoordinate) {
                MapPin(systemName: "briefcase.fill", color: AppPalette.mint)
            }
        }

        if let partnerWorkplace {
            Annotation(partnerWorkplace.role.title, coordinate: partnerWorkplace.coordinate.clLocationCoordinate) {
                MapPin(systemName: "heart.fill", color: AppPalette.coral)
            }
        }
    }

    @MapContentBuilder
    private var stationMarkers: some MapContent {
        ForEach(Array(recommendations.prefix(12))) { recommendation in
            Annotation(recommendation.station.name, coordinate: recommendation.station.coordinate.clLocationCoordinate) {
                StationMarker(recommendation: recommendation)
            }
        }
    }

    private func updateCamera() {
        let coordinates = focusCoordinates

        if let region = Self.region(containing: coordinates) {
            position = .region(region)
        }
    }

    private var focusCoordinates: [Coordinate] {
        var coordinates: [Coordinate] = []

        if let mineWorkplace {
            coordinates.append(mineWorkplace.coordinate)
        }

        if let partnerWorkplace {
            coordinates.append(partnerWorkplace.coordinate)
        }

        coordinates.append(contentsOf: recommendations.prefix(8).map(\.station.coordinate))
        return coordinates
    }

    private static func region(containing coordinates: [Coordinate]) -> MKCoordinateRegion? {
        guard let first = coordinates.first else {
            return MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 31.2304, longitude: 121.4737),
                span: MKCoordinateSpan(latitudeDelta: 0.16, longitudeDelta: 0.16)
            )
        }

        let latitudes = coordinates.map(\.latitude)
        let longitudes = coordinates.map(\.longitude)
        let minLatitude = latitudes.min() ?? first.latitude
        let maxLatitude = latitudes.max() ?? first.latitude
        let minLongitude = longitudes.min() ?? first.longitude
        let maxLongitude = longitudes.max() ?? first.longitude

        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(
                latitude: (minLatitude + maxLatitude) / 2,
                longitude: (minLongitude + maxLongitude) / 2
            ),
            span: MKCoordinateSpan(
                latitudeDelta: max(0.045, (maxLatitude - minLatitude) * 1.7),
                longitudeDelta: max(0.045, (maxLongitude - minLongitude) * 1.7)
            )
        )
    }
}

private struct MapPin: View {
    var systemName: String
    var color: Color

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 34, height: 34)
            .background(color, in: Circle())
            .shadow(color: .black.opacity(0.2), radius: 6, x: 0, y: 3)
    }
}

private struct StationMarker: View {
    var recommendation: Recommendation

    var body: some View {
        VStack(spacing: 3) {
            Text(recommendation.station.name)
                .font(.caption2.weight(.bold))
                .foregroundStyle(AppPalette.ink)
                .padding(.horizontal, 7)
                .padding(.vertical, 4)
                .background(.regularMaterial, in: Capsule())
                .lineLimit(1)

            Circle()
                .fill(recommendation.tag == .recommended ? AppPalette.mint : AppPalette.honey)
                .frame(width: 13, height: 13)
                .overlay(Circle().stroke(.white, lineWidth: 2))
        }
    }

}

#if canImport(MAMapKit)
private struct AMapNativeMapView: UIViewRepresentable {
    var mineWorkplace: Workplace?
    var partnerWorkplace: Workplace?
    var recommendations: [Recommendation]

    func makeUIView(context: Context) -> MAMapView {
        let mapView = MAMapView(frame: .zero)
        mapView.delegate = context.coordinator
        mapView.showsUserLocation = false
        mapView.isRotateEnabled = false
        mapView.isRotateCameraEnabled = false
        return mapView
    }

    func updateUIView(_ mapView: MAMapView, context: Context) {
        if !mapView.annotations.isEmpty {
            mapView.removeAnnotations(mapView.annotations)
        }

        if !mapView.overlays.isEmpty {
            mapView.removeOverlays(mapView.overlays)
        }

        var annotations: [MAPointAnnotation] = []

        if let mineWorkplace {
            annotations.append(Self.annotation(title: mineWorkplace.role.title, coordinate: mineWorkplace.coordinate))
        }

        if let partnerWorkplace {
            annotations.append(Self.annotation(title: partnerWorkplace.role.title, coordinate: partnerWorkplace.coordinate))
        }

        for recommendation in recommendations.prefix(12) {
            annotations.append(Self.annotation(title: recommendation.station.name, coordinate: recommendation.station.coordinate))
            mapView.addOverlay(MACircle(
                center: recommendation.station.coordinate.clLocationCoordinate,
                radius: recommendation.tag == .recommended ? 1_200 : 850
            ))
        }

        mapView.addAnnotations(annotations)

        if !annotations.isEmpty {
            mapView.showAnnotations(annotations, animated: true)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    private static func annotation(title: String, coordinate: Coordinate) -> MAPointAnnotation {
        let annotation = MAPointAnnotation()
        annotation.title = title
        annotation.coordinate = coordinate.clLocationCoordinate
        return annotation
    }

    final class Coordinator: NSObject, MAMapViewDelegate {
        func mapView(_ mapView: MAMapView!, viewFor annotation: MAAnnotation!) -> MAAnnotationView! {
            let identifier = "marker"
            let view = mapView.dequeueReusableAnnotationView(withIdentifier: identifier) ?? MAAnnotationView(annotation: annotation, reuseIdentifier: identifier)
            view.annotation = annotation
            view.canShowCallout = true
            view.image = UIImage(systemName: "mappin.circle.fill")
            return view
        }

        func mapView(_ mapView: MAMapView!, rendererFor overlay: MAOverlay!) -> MAOverlayRenderer! {
            guard let circle = overlay as? MACircle else { return nil }
            let renderer = MACircleRenderer(circle: circle)
            renderer.fillColor = UIColor.systemMint.withAlphaComponent(0.16)
            renderer.strokeColor = UIColor.systemMint.withAlphaComponent(0.42)
            renderer.lineWidth = 1
            return renderer
        }
    }
}
#endif
