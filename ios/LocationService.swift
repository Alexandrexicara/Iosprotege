import AudioToolbox
import Combine
import CoreLocation
import Foundation

@MainActor
final class LocationService: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var lastLocation: CLLocationCoordinate2D?
    @Published private(set) var statusText = "Vincule este iPhone à sua conta"
    @Published private(set) var isPaired = UserDefaults.standard.string(forKey: "protege.deviceToken") != nil
    @Published private(set) var sharingEnabled = false

    private let manager = CLLocationManager()
    private var commandTask: Task<Void, Never>?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        manager.distanceFilter = 50
        manager.allowsBackgroundLocationUpdates = true
        manager.pausesLocationUpdatesAutomatically = true
    }

    func pair(code: String) async throws {
        try await APIClient.shared.pair(code: code)
        isPaired = true
        statusText = "iPhone vinculado à sua conta"
    }

    func requestPermissionAndStart() {
        guard isPaired else { statusText = "Vincule o iPhone antes de ativar"; return }
        statusText = "Solicitando autorização de localização"
        manager.requestAlwaysAuthorization()
    }

    func stopSharing() {
        sharingEnabled = false
        commandTask?.cancel()
        manager.stopUpdatingLocation()
        statusText = "Compartilhamento pausado por você"
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            guard isPaired else { statusText = "iPhone vinculado necessário"; return }
            sharingEnabled = true
            manager.startUpdatingLocation()
            statusText = manager.authorizationStatus == .authorizedAlways
                ? "Localização autorizada; atualizações em segundo plano sujeitas ao iOS"
                : "Localização autorizada durante o uso"
            startCommandPolling()
        case .denied, .restricted:
            sharingEnabled = false
            statusText = "Permissão não concedida. Verifique os Ajustes do iPhone."
        case .notDetermined:
            statusText = "Aguardando autorização do iOS"
        @unknown default:
            statusText = "Estado de autorização desconhecido"
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard sharingEnabled, let location = locations.last else { return }
        lastLocation = location.coordinate
        statusText = "Enviando localização autorizada para a central"
        Task {
            do {
                try await APIClient.shared.send(latitude: location.coordinate.latitude,
                    longitude: location.coordinate.longitude,
                    accuracy: location.horizontalAccuracy, recordedAt: location.timestamp)
                statusText = "Localização enviada à central"
            } catch { statusText = "Sem conexão com a central; nova tentativa na próxima atualização" }
        }
    }

    private func startCommandPolling() {
        commandTask?.cancel()
        commandTask = Task {
            while !Task.isCancelled && sharingEnabled {
                do {
                    let commands = try await APIClient.shared.pendingCommands()
                    for command in commands where command.command == "alarm" {
                        AudioServicesPlaySystemSound(1005)
                        try? await APIClient.shared.acknowledge(commandId: command.id)
                    }
                } catch { /* A próxima tentativa ocorre no próximo ciclo. */ }
                try? await Task.sleep(for: .seconds(20))
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        statusText = "Não foi possível atualizar a localização"
    }
}
