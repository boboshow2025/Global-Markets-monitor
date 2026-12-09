@echo off
REM Put the real Python back at the front of the user PATH (double-click once)
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0fix_python_path.ps1"
pause
