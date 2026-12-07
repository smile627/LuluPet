@echo off
setlocal
set "LROOT=%~dp0.."
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -ExecutionPolicy Bypass -Command "$root=(Resolve-Path -LiteralPath $env:LROOT).Path; Get-CimInstance Win32_Process -Filter \"Name=powershell.exe\" | Where-Object { $_.CommandLine -and ($_.CommandLine.Contains((Join-Path $root LuluHost.ps1)) -or $_.CommandLine.Contains((Join-Path $root LuluPet.ps1))) } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }"
endlocal
exit /b 0
