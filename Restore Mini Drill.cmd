@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0src\Mute-MiniDrill.ps1" -Restore
echo.
pause
