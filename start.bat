@echo off
rem PacoChat for Windows: double-click this file.
cd /d "%~dp0"
if not exist ".venv\Scripts\python.exe" (
  python -c "import sys; sys.exit(sys.version_info < (3, 10))" >nul 2>&1
  if errorlevel 1 goto nopython
  echo Setting up PacoChat for the first time. This takes a minute...
  python -m venv .venv
  if errorlevel 1 goto novenv
)
".venv\Scripts\python.exe" -m pip install --quiet --disable-pip-version-check -r requirements.txt
if errorlevel 1 goto failed
".venv\Scripts\python.exe" app.py --open
pause
exit /b 0

:nopython
echo.
echo PacoChat needs Python 3.10 or newer. Install it from https://www.python.org/downloads/
echo (tick "Add python.exe to PATH" during setup), then double-click start.bat again.
pause
exit /b 1

:novenv
if exist ".venv" rmdir /s /q ".venv"
echo.
echo Could not create the Python environment. Reinstall Python from https://www.python.org/downloads/
echo and double-click start.bat again.
pause
exit /b 1

:failed
echo.
echo Installing the packages failed. Check your internet connection and double-click start.bat again.
pause
exit /b 1
