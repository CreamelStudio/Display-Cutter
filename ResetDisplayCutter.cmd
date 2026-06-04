@echo off
setlocal
pushd "%~dp0"
if exist "%~dp0ResetDisplayCutter.ps1" (
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0ResetDisplayCutter.ps1"
) else (
  powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Remove-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'DisplayCutter' -ErrorAction SilentlyContinue; Remove-Item -LiteralPath (Join-Path $env:APPDATA 'DisplayCutter') -Recurse -Force -ErrorAction SilentlyContinue; Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match 'DisplayCutter\.ps1|DisplayCutter\.vbs' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }; Get-Process explorer -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep -Seconds 2; Start-Process explorer.exe; Write-Host 'Display Cutter reset done. Sign out and back in if the screen area is still unavailable.'"
)
popd
pause
