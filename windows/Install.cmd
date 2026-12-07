@echo off
rem Dur-Moll-Trainer - Installation
if not exist "%~dp0Setup.ps1" (
  echo.
  echo   Bitte die ZIP-Datei zuerst entpacken: Rechtsklick ^> Alle extrahieren.
  echo.
  pause
  exit /b 1
)
rem Das Setup laeuft aus dem Temp-Ordner, damit es den Download-Ordner loeschen kann.
copy /y "%~dp0Setup.ps1" "%TEMP%\dmt-Setup.ps1" >nul
copy /y "%~dp0trainer.ico" "%TEMP%\dmt-trainer.ico" >nul
cd /d "%TEMP%"
start "" /min powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%TEMP%\dmt-Setup.ps1" -Source "%~dp0." & exit
