@echo off
rem Terminimal - roda os testes no Windows PowerShell 5.1 e, se houver, no PowerShell 7.
setlocal
cd /d "%~dp0"
set "CODIGO=0"
rem Aberto a partir do PowerShell 7, o 5.1 herdaria a pasta de modulos dele.
set "PSModulePath="
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tests\executar.ps1" %*
if errorlevel 1 set "CODIGO=1"
rem Sem isto, o cmd rodaria um pwsh.exe que estivesse nesta pasta antes do instalado no Windows.
set "NoDefaultCurrentDirectoryInExePath=1"
where pwsh >nul 2>nul
if errorlevel 1 goto fim
pwsh -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tests\executar.ps1" %*
if errorlevel 1 set "CODIGO=1"
:fim
echo.
if not defined CI pause
exit /b %CODIGO%
