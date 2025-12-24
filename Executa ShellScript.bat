@echo off
setlocal

:: Caminho completo do script PowerShell
set "SCRIPT=%~dp0CreateAPI.ps1"

:: Executa o script usando PowerShell
powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%"

pause
