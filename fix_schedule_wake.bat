@echo off
REM Add "run when missed" + "wake to run" to the run_market_corr.bat tasks (double-click once)
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0fix_schedule_wake.ps1"
pause
