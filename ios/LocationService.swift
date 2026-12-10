import Combine
import CoreLocation
import Foundation

@MainActor
final class LocationService: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var lastLocation: CLLocationCoordinate2D?
    @Published private(set) var statusText = "Compartilhamento desativado"

    private let manager = CLLocationManager()
    private var sharingEnabled = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        manager.distanceFilter = 50
    }

    func requestPermissionAndStart() {
        statusText = "Aguardando autorização do iOS"
        manager.requestWhenInUseAuthorization()
    }

    func stopSharing() {
        sharingEnabled = false
        manager.stopUpdatingLocation()
        statusText = "Compartilhamento pausado"
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard sharingEnabled == false else { return }
        switch manager.authorizationStatus {
        case .authorizedAlways:
            sharingEnabled = true
            manager.startUpdatingLocation()
            statusText = "Localização autorizada"
        case .authorizedWhenInUse:
            sharingEnabled = true
            manager.startUpdatingLocation()
            statusText = "Localização autorizada enquanto o app está em uso"
        case .denied, .restricted:
            statusText = "Permissão não concedida. Altere nos Ajustes se desejar."
        case .notDetermined:
            statusText = "Aguardando autorização"
        @unknown default:
            statusText = "Estado de autorização desconhecido"
        }
    }

    func locationManager(_ manager: CLLocationManager,
                         didUpdateLocations locations: [CLLocation]) {
        guard sharingEnabled, let location = locations.last else { return }
        lastLocation = location.coordinate
        statusText = "Localização atualizada"
        // TODO: Send through an authenticated API client after account/device
        // enrollment is implemented. Never transmit without clear opt-in.
    }

    func locationManager(_ manager: CLLocationManager,
                         didFailWithError error: Error) {
        statusText = "Não foi possível atualizar a localização"
    }
}
