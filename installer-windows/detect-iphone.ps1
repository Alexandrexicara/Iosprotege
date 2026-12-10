$ErrorActionPreference = "Stop"

Write-Host ""
Write-Host "ProtegePhone - Assistente de conexao USB" -ForegroundColor Green
Write-Host "Este assistente apenas verifica a conexao. Ele nao instala software oculto."
Write-Host ""

$devices = Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue |
  Where-Object {
    $_.FriendlyName -match "Apple iPhone|Apple Mobile Device|iPhone"
  }

if ($devices) {
  Write-Host "Dispositivo Apple detectado:" -ForegroundColor Green
  $devices | Format-Table Status, Class, FriendlyName -AutoSize
  Write-Host "Desbloqueie o iPhone e confirme 'Confiar neste computador' se solicitado."
  Write-Host "A instalacao do app deve ocorrer por um canal de distribuicao Apple autorizado."
} else {
  Write-Host "Nenhum iPhone detectado." -ForegroundColor Yellow
  Write-Host "Verifique o cabo USB, desbloqueie o aparelho e instale os drivers oficiais da Apple."
}

Write-Host ""
Write-Host "Consulte installer-windows/README.md para os proximos passos."
