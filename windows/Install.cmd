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
if exist "%TEMP%\dmt-setup" rd /s /q "%TEMP%\dmt-setup"
md "%TEMP%\dmt-setup"
for %%f in (Setup.ps1 App.cs trainer.ico Microsoft.Web.WebView2.Core.dll Microsoft.Web.WebView2.WinForms.dll WebView2Loader.dll WebView2-LICENSE.txt) do copy /y "%~dp0%%f" "%TEMP%\dmt-setup\" >nul
cd /d "%TEMP%"
start "" /min powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%TEMP%\dmt-setup\Setup.ps1" -Source "%~dp0." & exit
