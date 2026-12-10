# Arquitetura inicial

## Componentes

1. **App iOS (SwiftUI + Core Location)**
   - Onboarding com explicação clara e consentimento.
   - Login e registro do dispositivo.
   - Solicitação de autorização de localização pelo fluxo nativo do iOS.
   - Envio de localização somente conforme autorização e políticas de execução do iOS.
   - Tela de status, pausa e encerramento do compartilhamento.
   - Notificações push para avisos; som remoto não é garantido quando o app está suspenso/encerrado.

2. **API**
   - Autenticação por token.
   - Registro de dispositivos e sessões.
   - Recebimento de posições e armazenamento com retenção limitada.
   - Consulta da última posição e histórico autorizado.
   - Auditoria de acesso e comandos.

3. **Central web**
   - Conta do titular.
   - Mapa da última posição conhecida.
   - Histórico e estado de atualização.
   - Ação de alerta/notificação quando suportada.

4. **Assistente Windows USB**
   - Detecta conexão do iPhone usando ferramentas e drivers oficiais.
   - Explica como confiar no computador e concluir a instalação por um canal Apple suportado.
   - Não desbloqueia o aparelho, não burla a assinatura, não instala perfil oculto e não remove controles do titular.

## Limites importantes do iOS

- Um app comum não pode se instalar como serviço de sistema oculto.
- Não existe API pública para um app de terceiros rastrear continuamente um iPhone bloqueado/desligado ou consultar a rede Buscar da Apple.
- O iOS controla execução em segundo plano, permissões, localização e reprodução de som.
- Modo Perdido Gerenciado é recurso de gerenciamento para dispositivos supervisionados, não uma função universal para aparelhos pessoais.
- USB em um PC Windows não substitui Xcode/assinatura/distribuição Apple para compilar e instalar qualquer app.
- Nenhuma promessa de “nunca desinstala” ou “localiza sempre” deve ser feita.

## Fluxo de instalação previsto

1. Usuário instala/abre o assistente Windows.
2. Conecta e desbloqueia o iPhone, confirma confiança no computador.
3. Assistente mostra as opções de distribuição disponíveis para aquele dispositivo.
4. Usuário instala o app por canal autorizado e conclui onboarding.
5. App solicita permissões nativas e explica o que cada uma permite.
6. Titular vincula o aparelho à conta e ativa o plano.

## Segurança mínima

- HTTPS em todas as comunicações.
- Tokens curtos e renovação segura.
- Segredos somente no servidor.
- Rate limiting e trilha de auditoria.
- Retenção mínima e exclusão/exportação de dados.
- Verificação de titularidade antes de ações sensíveis.
