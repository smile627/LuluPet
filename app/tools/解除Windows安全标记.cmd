@echo off
setlocal
set "LROOT=%~dp0..\.."
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -ExecutionPolicy Bypass -Command "Get-ChildItem -LiteralPath $env:LROOT -Recurse -File | Unblock-File -ErrorAction SilentlyContinue"
endlocal
echo Done.
pause
