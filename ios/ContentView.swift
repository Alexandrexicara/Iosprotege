import SwiftUI

struct ContentView: View {
    @StateObject private var location = LocationService()
    @State private var pairingCode = ""
    @State private var pairingMessage = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.system(size: 52)).foregroundStyle(.green)
                Text("ProtegePhone").font(.largeTitle.bold())
                Text("Proteção e localização do seu iPhone").foregroundStyle(.secondary)

                VStack(alignment: .leading, spacing: 10) {
                    Label(location.isPaired ? "iPhone vinculado" : "Vincule à sua central",
                          systemImage: location.isPaired ? "checkmark.shield.fill" : "link")
                        .font(.headline)
                    if !location.isPaired {
                        Text("Na central web, escolha “Vincular novo iPhone” e digite o código de seis números abaixo.")
                            .font(.footnote).foregroundStyle(.secondary)
                        TextField("Código de 6 dígitos", text: $pairingCode)
                            .keyboardType(.numberPad).textFieldStyle(.roundedBorder)
                        Button("Vincular iPhone") {
                            Task {
                                do {
                                    try await location.pair(code: pairingCode)
                                    pairingMessage = "Vinculação concluída."
                                } catch { pairingMessage = "Código inválido, expirado ou sem conexão." }
                            }
                        }.buttonStyle(.borderedProminent).tint(.green)
                        Text(pairingMessage).font(.caption)
                    }
                }.frame(maxWidth: .infinity, alignment: .leading).padding()
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))

                VStack(alignment: .leading, spacing: 8) {
                    Label(location.statusText, systemImage: "location.circle")
                    if let c = location.lastLocation {
                        Text(String(format: "%.5f, %.5f", c.latitude, c.longitude))
                            .font(.system(.caption, design: .monospaced))
                    } else {
                        Text("Aguardando uma posição autorizada.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }.frame(maxWidth: .infinity, alignment: .leading).padding()
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))

                Button {
                    location.requestPermissionAndStart()
                } label: {
                    Label("Ativar proteção e localização", systemImage: "location.fill")
                        .frame(maxWidth: .infinity)
                }.buttonStyle(.borderedProminent).tint(.green)
                    .disabled(!location.isPaired)

                Button(role: .destructive) {
                    location.stopSharing()
                } label: {
                    Label("Pausar compartilhamento", systemImage: "pause.circle")
                        .frame(maxWidth: .infinity)
                }.buttonStyle(.bordered).disabled(!location.sharingEnabled)

                Text("A localização é enviada à sua central após autorização. O iOS controla permissões, execução em segundo plano e reprodução de sons; o titular pode alterar essas permissões nos Ajustes.")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                Spacer()
            }.padding().navigationBarTitleDisplayMode(.inline)
        }
    }
}
