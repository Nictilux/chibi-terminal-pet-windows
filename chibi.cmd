@echo off
powershell.exe -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0chibi.ps1" %*
exit /b %errorlevel%
