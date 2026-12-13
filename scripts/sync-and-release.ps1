param(
  [string]$AddOnsPath = 'C:\My Files\Games\Wow Prime\Interface\AddOns',
  [string]$CommitMessage = '',
  [switch]$UpdateDate,
  [string]$CustomDate = '',
  [switch]$NoPush
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$env:PATH = "$env:LOCALAPPDATA\Programs\Git\cmd;$env:LOCALAPPDATA\Programs\gh\bin;$env:PATH"

$modules = @(
  'ElvUI',
  'ElvUI_AddOnSkins',
  'ElvUI_CustomPanels',
  'ElvUI_CustomTweaks',
  'ElvUI_DataTextColors',
  'ElvUI_DmgAtNameplates',
  'ElvUI_DTBars2',
  'ElvUI_Enhanced',
  'ElvUI_EnhancedFriendsList',
  'ElvUI_ExtraActionBars',
  'ElvUI_OptionsUI',
  'ElvUI_RaidMarkers',
  'ElvUI_SwingBar',
  'ElvUI_VisualProcs'
)

Write-Host "Синхронизация 14 папок ElvUI из: $AddOnsPath" -ForegroundColor Cyan
foreach ($mod in $modules) {
  $src = Join-Path $AddOnsPath $mod
  $dst = Join-Path $repoRoot $mod
  if (-not (Test-Path $src)) {
    Write-Warning "Папка не найдена в AddOns: $src (пропуск)"
    continue
  }
  robocopy $src $dst /MIR /NFL /NDL /NJH /NJS /NC /NS /NP /XF .DS_Store Thumbs.db *.bak | Out-Null
  if ($LASTEXITCODE -ge 8) {
    throw "Ошибка robocopy при синхронизации $mod (код $LASTEXITCODE)"
  }
}

$tocPath = Join-Path $repoRoot 'ElvUI\ElvUI.toc'
if ($UpdateDate -or $CustomDate) {
  $newDate = if ($CustomDate) { $CustomDate } else { (Get-Date).ToString('dd.MM.yyyy') }
  $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
  $tocContent = Get-Content -Raw -Path $tocPath
  $tocContent = [regex]::Replace($tocContent, '(?m)^## X-PrimeDate:.*$', "## X-PrimeDate: $newDate")
  [System.IO.File]::WriteAllText($tocPath, $tocContent, $utf8NoBom)
  $gameToc = Join-Path $AddOnsPath 'ElvUI\ElvUI.toc'
  if (Test-Path $gameToc) {
    [System.IO.File]::WriteAllText($gameToc, $tocContent, $utf8NoBom)
  }
  Write-Host "Обновлена дата в ElvUI.toc: $newDate" -ForegroundColor Green
}

Set-Location $repoRoot
$status = git status --short
if (-not $status) {
  Write-Host "Изменений нет — коммитить нечего." -ForegroundColor Yellow
  exit 0
}

Write-Host "`nИзменённые файлы:" -ForegroundColor Cyan
git status --short

if (-not $CommitMessage) {
  $tocDate = (Select-String -Path $tocPath -Pattern '^## X-PrimeDate:\s*(.+)$').Matches.Groups[1].Value.Trim()
  $CommitMessage = "Обновление ElvUI от $tocDate"
}

git add .
git commit -m $CommitMessage
if (-not $NoPush) {
  git push origin main
  Write-Host "`nГотово! Изменения отправлены в main — GitHub Actions автоматически соберёт .zip и .7z релиз." -ForegroundColor Green
}
