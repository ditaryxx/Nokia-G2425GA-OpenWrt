@echo off
setlocal EnableExtensions
cd /d "%~dp0"

rem Find a Python 3 interpreter. Prefer the Windows launcher.
set "PYTHON="
py -3 -c "import sys; assert sys.version_info[0] == 3" >nul 2>nul && set "PYTHON=py -3"
if not defined PYTHON (
    python -c "import sys; assert sys.version_info[0] == 3" >nul 2>nul && set "PYTHON=python"
)
if not defined PYTHON (
    python3 -c "import sys; assert sys.version_info[0] == 3" >nul 2>nul && set "PYTHON=python3"
)

if not defined PYTHON (
    echo.
    echo ERROR: Python 3 was not found.
    echo.
    echo Install Python 3 from https://www.python.org/downloads/
    echo and enable "Add python.exe to PATH" during installation.
    echo.
    pause
    exit /b 1
)

echo Starting Nokia G-2425G-A firmware server with %PYTHON% ...
echo.
%PYTHON% "serve-firmware.py" %*
set "RC=%ERRORLEVEL%"

echo.
if not "%RC%"=="0" echo The server exited with error code %RC%.
echo Server stopped. You can close this window now.
pause
exit /b %RC%
