# Assistente USB para Windows

Este componente será um assistente de conexão, não um instalador privilegiado.

## Funções previstas

- Detectar que um iPhone foi conectado.
- Orientar o usuário a desbloquear o aparelho e confirmar “Confiar neste computador”.
- Verificar pré-requisitos e abrir instruções oficiais de instalação/distribuição.
- Exibir o estado do processo e erros de driver/conexão.

## Limites

O assistente não pode instalar silenciosamente um app iOS arbitrário por USB, assinar código sem credenciais Apple, contornar o bloqueio de ativação, instalar um daemon oculto ou tornar o app impossível de remover. A instalação deve usar um canal Apple autorizado e consentido.

A implementação do executável Windows será adicionada após definir o canal de distribuição iOS (TestFlight/App Store ou distribuição empresarial elegível).
