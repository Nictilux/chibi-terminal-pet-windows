@echo off
setlocal

echo Importing Xiao...
powershell.exe -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0import-shimeji.ps1" -Character xiao
if errorlevel 1 goto failed

echo Importing Venti...
powershell.exe -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0import-shimeji.ps1" -Character venti
if errorlevel 1 goto failed

call "%~dp0chibi.cmd" --install
if errorlevel 1 goto failed

echo Restart Windows Terminal, then pick Chibi - Xiao or Chibi - Venti.
pause
exit /b 0

:failed
echo Setup failed. See the message above. If PowerShell blocked the downloaded scripts, unblock the ZIP in Properties and extract it again.
pause
exit /b 1
