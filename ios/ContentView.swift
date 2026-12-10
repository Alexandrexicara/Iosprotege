import SwiftUI

struct ContentView: View {
    @StateObject private var location = LocationService()
    @State private var accountEmail = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.system(size: 52))
                    .foregroundStyle(.green)

                Text("ProtegePhone")
                    .font(.largeTitle.bold())

                Text("Proteção e localização do seu iPhone")
                    .foregroundStyle(.secondary)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Conta do titular")
                        .font(.headline)
                    TextField("E-mail da conta", text: $accountEmail)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.emailAddress)
                        .autocorrectionDisabled()
                        .textFieldStyle(.roundedBorder)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Label(location.statusText, systemImage: "location.circle")
                    if let coordinate = location.lastLocation {
                        Text(String(format: "%.5f, %.5f",
                                    coordinate.latitude, coordinate.longitude))
                            .font(.system(.caption, design: .monospaced))
                    } else {
                        Text("Nenhuma localização recebida nesta sessão.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))

                Button {
                    location.requestPermissionAndStart()
                } label: {
                    Label("Ativar compartilhamento de localização",
                          systemImage: "location.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)

                Button(role: .destructive) {
                    location.stopSharing()
                } label: {
                    Label("Pausar compartilhamento", systemImage: "pause.circle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Text("O iOS controla quando a localização pode ser coletada e enviada. Você pode revisar ou alterar as permissões nos Ajustes.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                Spacer()
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
