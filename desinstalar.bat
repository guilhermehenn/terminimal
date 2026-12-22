@echo off
rem Terminimal - desinstalador. De dois cliques ou rode: desinstalar.bat -Ajuda
setlocal
cd /d "%~dp0"
if not exist "%~dp0scripts\desinstalar.ps1" (
    echo.
    echo   [x] A pasta scripts nao esta ao lado deste arquivo.
    echo       Extraia o ZIP inteiro numa pasta e rode o desinstalar.bat de dentro dela.
    echo.
    if not defined CI pause
    exit /b 1
)
rem Aberto a partir do PowerShell 7, o 5.1 herdaria a pasta de modulos dele.
set "PSModulePath="
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\desinstalar.ps1" %*
set "CODIGO=%ERRORLEVEL%"
echo.
if not defined CI pause
exit /b %CODIGO%
