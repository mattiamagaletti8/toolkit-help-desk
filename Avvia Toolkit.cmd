@echo off
setlocal
set "ps=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if /i "%~1"=="verifica" (
  "%ps%" -NoProfile -STA -File "%~dp0Interfaccia.ps1" -Verifica
  exit /b
)
"%ps%" -NoProfile -STA -File "%~dp0Interfaccia.ps1"
