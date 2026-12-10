# ProtegePhone — proteção e localização consentida de iPhones

O repositório agora contém a primeira implementação integrada do produto:

- API Node.js/Express com PostgreSQL (Neon), cadastro, login, tokens JWT e isolamento de dados por titular.
- Pareamento do iPhone por código temporário de seis dígitos, de uso único e válido por 15 minutos.
- Armazenamento de posições, consulta da última posição e histórico.
- Fila de comandos para solicitar alarme remoto quando o aplicativo conseguir consultar a central.
- Central web com cadastro/login, mapa OpenStreetMap, aparelhos vinculados, histórico e botão de alarme.
- App SwiftUI com pareamento, permissão Core Location, envio de posição e consulta da fila de comandos.
- Configuração de deploy para Render e Netlify e workflow de build do servidor.

## Links e pastas

- Repositório: https://github.com/Alexandrexicara/Iosprotege
- API: `server/`
- Central: `dashboard/`
- App iOS: `ios/`
- Assistente Windows: `installer-windows/`
- Arquitetura: `docs/architecture.md`

## O que ainda exige configuração externa

1. Criar/conectar um banco PostgreSQL no Neon e configurar `DATABASE_URL` no Render.
2. Criar o serviço web no Render a partir de `render.yaml`, configurar `CORS_ORIGIN` com a URL final da central e publicar.
3. Alterar a URL da API no painel web (`dashboard/index.html`) e no Info.plist do app (`PROTEGE_API_URL`).
4. Publicar a pasta `dashboard/` no Netlify.
5. Abrir e assinar o app iOS em Xcode num Mac com os certificados e a distribuição Apple adequados. Este repositório não contém um IPA assinado nem um instalador Windows capaz de instalar o app no iPhone.
6. Definir e configurar o provedor e o valor da assinatura mensal antes de cobrar clientes. A cobrança recorrente ainda não está conectada.

## Limites obrigatórios do iOS

O app solicita autorização de localização de forma explícita. O iOS pode suspender aplicativos, limitar atualizações em segundo plano e impedir execução de sons quando o app não estiver ativo. Um app comum não pode ser ocultado, tornado impossível de desinstalar ou colocado acima dos controles do proprietário. O alarme remoto é uma solicitação em fila, não uma garantia de reprodução instantânea.

A implementação deve permanecer transparente, consentida e compatível com a LGPD e as regras da Apple.
