@echo off
rem Startar appen Spotpriser och oppnar den i webblasaren. Stang fonstret for att stoppa.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Spotpriser-server.ps1" %*
pause
