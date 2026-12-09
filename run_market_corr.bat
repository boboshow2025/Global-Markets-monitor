@echo off
REM Use the real Python even if PATH / app aliases change ("Python was not found", 2026-12-09)
set "PYDIR=%LOCALAPPDATA%\Python\pythoncore-3.14-64"
if exist "%PYDIR%\python.exe" set "PATH=%PYDIR%;%PYDIR%\Scripts;%LOCALAPPDATA%\Python\bin;%PATH%"
chcp 65001 >nul
setlocal
set "REPO=%~dp0"
set "PYEXE=python"
set "AUTO_PUSH=1"

cd /d "%REPO%" || exit /b 1
set PYTHONUTF8=1
set PYTHONIOENCODING=utf-8

REM Log every run to logs\corr_YYYYMMDD.log (logs\ is git-ignored)
if not exist logs mkdir logs
for /f %%i in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd"') do set TODAY=%%i
set "LOG=logs\corr_%TODAY%.log"
call :main >> "%LOG%" 2>&1
endlocal
exit /b

:main
echo.
echo ===== [%date% %time%] start =====

REM 1) pre-open signal (one retry after 60 s: TWSE / Yahoo sometimes time out)
"%PYEXE%" market_corr.py --out "data\correlations.json"
if errorlevel 1 (
    echo [warn] market_corr failed, retry in 60 s
    ping -n 61 127.0.0.1 >nul
    "%PYEXE%" market_corr.py --out "data\correlations.json"
    if errorlevel 1 echo [warn] market_corr failed again, keeping previous correlations.json
)

REM 2) panic gauge (VIX / foreign futures short / margin)
"%PYEXE%" panic_gauge.py --out "data\panic.json"
if errorlevel 1 echo [warn] panic_gauge failed, keeping previous panic.json

REM 3) data\rotation.json is written every evening by ETF-Tracker2 (Etf_tracker_v2.py)

REM 18:30 the stock-screener daily job also commits to this repo: wait (max ~2.5 min) if git is busy
set /a LOCKWAIT=0
:waitlock
if exist ".git\index.lock" if %LOCKWAIT% lss 30 (
    set /a LOCKWAIT+=1
    ping -n 6 127.0.0.1 >nul
    goto waitlock
)

if "%AUTO_PUSH%"=="1" (
    git add -A
    git diff --cached --quiet && (
        echo [info] no change, skip commit
    ) || (
        git commit -m "chore: update %date%"
        git pull --rebase --autostash
        git push
        if errorlevel 1 echo [warn] push failed, data written locally
    )
)

echo ===== [%date% %time%] done =====
exit /b 0
