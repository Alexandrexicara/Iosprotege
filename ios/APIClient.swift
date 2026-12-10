import Foundation

struct PairResponse: Decodable {
    struct Device: Decodable { let id: String; let name: String }
    let device: Device
    let deviceToken: String
}
struct CommandsResponse: Decodable {
    struct Command: Decodable { let id: Int; let command: String }
    let commands: [Command]
}

enum ProtegeAPIError: Error { case invalidURL, invalidResponse, rejected }

final class APIClient {
    static let shared = APIClient()
    // Configure PROTEGE_API_URL in the Xcode target's Info.plist before building.
    private var baseURL: String {
        Bundle.main.object(forInfoDictionaryKey: "PROTEGE_API_URL") as? String ?? "https://CONFIGURE-SUA-API.onrender.com"
    }
    private let defaults = UserDefaults.standard
    private var deviceToken: String? { defaults.string(forKey: "protege.deviceToken") }

    func pair(code: String) async throws {
        guard let url = URL(string: baseURL + "/v1/device/pair") else { throw ProtegeAPIError.invalidURL }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: ["code": code])
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw ProtegeAPIError.rejected }
        let result = try JSONDecoder().decode(PairResponse.self, from: data)
        defaults.set(result.deviceToken, forKey: "protege.deviceToken")
        defaults.set(result.device.id, forKey: "protege.deviceId")
    }

    func send(latitude: Double, longitude: Double, accuracy: Double, recordedAt: Date) async throws {
        try await authorizedRequest(path: "/v1/device/location", method: "POST", body: [
            "latitude": latitude, "longitude": longitude,
            "accuracyMeters": accuracy,
            "recordedAt": ISO8601DateFormatter().string(from: recordedAt)
        ])
    }

    func pendingCommands() async throws -> [CommandsResponse.Command] {
        guard let url = URL(string: baseURL + "/v1/device/commands") else { throw ProtegeAPIError.invalidURL }
        var request = URLRequest(url: url)
        request.setValue("Bearer " + (deviceToken ?? ""), forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw ProtegeAPIError.rejected }
        return try JSONDecoder().decode(CommandsResponse.self, from: data).commands
    }

    func acknowledge(commandId: Int) async throws {
        try await authorizedRequest(path: "/v1/device/commands/\(commandId)/ack", method: "POST", body: [:])
    }

    private func authorizedRequest(path: String, method: String, body: [String: Any]) async throws {
        guard let url = URL(string: baseURL + path), let deviceToken else { throw ProtegeAPIError.invalidURL }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Bearer " + deviceToken, forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (_, response) = try await URLSession.shared.data(for: request)
        guard let status = (response as? HTTPURLResponse)?.statusCode, (200..<300).contains(status) else {
            throw ProtegeAPIError.rejected
        }
    }
}
