# Aplicativo ProtegePhone iOS

App SwiftUI implementado com:
- Pareamento usando código temporário emitido pela central.
- Token do aparelho armazenado no Keychain.
- Permissão de localização solicitada ao titular.
- Envio de coordenadas para a API.
- Consulta periódica da fila de alarme enquanto o app estiver executando e a localização estiver ativa.

## Configuração necessária
Configure `PROTEGE_API_URL` no Info.plist com a URL HTTPS real do serviço Render. O valor atual é um placeholder.

## Build e assinatura
Este diretório contém código-fonte Swift, não um projeto Xcode completo nem um IPA. Para compilar, criar o target iOS, ativar Background Modes > Location updates, assinar e distribuir, é necessário Xcode em macOS e as credenciais/distribuição Apple correspondentes. Um PC Windows não substitui Xcode nem consegue assinar um app iOS por conta própria.

A execução em segundo plano é controlada pelo iOS e depende das permissões e condições do aparelho. O titular pode revogar a autorização e desinstalar o aplicativo.
