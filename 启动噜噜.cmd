@echo off
setlocal
if not exist "%~dp0app\logs" mkdir "%~dp0app\logs" >nul 2>&1
> "%~dp0app\logs\cmd_trace.txt" echo cmd_started %date% %time%
"%SystemRoot%\System32\wscript.exe" "%~dp0app\LuluLauncher.js"
>> "%~dp0app\logs\cmd_trace.txt" echo wscript_errorlevel=%errorlevel%
endlocal
exit /b 0
