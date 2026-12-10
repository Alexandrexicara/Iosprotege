# ProtegePhone iOS

Projeto de proteção e recuperação de iPhones com aplicativo iOS, serviço de localização consentida e central web.

## Escopo realista

- Aplicativo iOS instalado por distribuição oficial/ad hoc autorizada e assinado pela Apple.
- Instalação e preparação pelo Windows: o computador pode detectar o iPhone conectado por USB, orientar o pareamento e abrir o fluxo de instalação suportado. O Windows não pode instalar silenciosamente um agente privilegiado nem tornar um app impossível de remover.
- Localização compartilhada pelo próprio iOS, com autorização explícita e indicadores/controles do sistema.
- Central própria para receber posições, mostrar última localização, histórico e estado de conexão.
- Alarme remoto somente quando o app e o iOS permitirem receber e executar o comando.
- Integração MDM/Apple Business Manager somente para dispositivos supervisionados e organizações elegíveis. Não é um mecanismo universal para iPhones pessoais.
- Integração com Buscar/Find My não presume acesso de terceiros à rede privada da Apple.

## Estrutura

- `ios/`: aplicativo iOS em SwiftUI (projeto Xcode a ser aberto/compilado em macOS).
- `server/`: API da central.
- `installer-windows/`: assistente Windows para detectar/conectar o iPhone e orientar a instalação suportada.
- `docs/`: arquitetura, privacidade e limites da plataforma.

## Estado inicial

Este repositório inicia a estrutura e a especificação. Ainda não há binário iOS instalável nem instalador Windows compilado. A compilação e assinatura do app iOS exigem Xcode em um Mac e credenciais/certificados Apple apropriados.

## Segurança e privacidade

O produto deve ser visível ao titular, baseado em consentimento informado, revogável conforme as regras do iOS, protegido por autenticação e criptografia, e cumprir a LGPD. Não implementar rastreamento oculto, persistência contra o controle legítimo do dono, bypass de Activation Lock ou coleta sem autorização.
