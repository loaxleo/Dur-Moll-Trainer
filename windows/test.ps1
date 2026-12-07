# Laeuft auf GitHub: installiert aus der echten ZIP-Datei und prueft Verknuepfungen und Loeschen.
$ErrorActionPreference = 'Stop'
$dl = "$env:USERPROFILE\Downloads"; New-Item -ItemType Directory $dl -Force | Out-Null
$lnk = "$([Environment]::GetFolderPath('Desktop'))\Dur-Moll-Trainer.lnk"
function Check($ok, $text) { if (-not $ok) { throw "FEHLER: $text" }; Write-Host "ok: $text" }
function Install($folder) {
    Expand-Archive Dur-Moll-Trainer.zip $folder -Force
    Start-Process "$folder\Install.cmd"
    for ($i = 0; $i -lt 40 -and (Test-Path "$folder\Setup.ps1"); $i++) { Start-Sleep 1 }
    Start-Sleep 5
}
'fremd' | Set-Content "$dl\fremd.txt"; Compress-Archive "$dl\fremd.txt" "$dl\fremd.zip" -Force
Copy-Item Dur-Moll-Trainer.zip "$dl\Dur-Moll-Trainer (1).zip"

Install "$dl\Dur-Moll-Trainer (1)"
Check (-not (Test-Path "$dl\Dur-Moll-Trainer (1)")) 'Ordner geloescht'
Check (-not (Test-Path "$dl\Dur-Moll-Trainer (1).zip")) 'ZIP geloescht'
Check (Test-Path "$dl\fremd.zip") 'fremde ZIP noch da'
Check (Test-Path $lnk) 'Verknuepfung auf dem Desktop'
$s = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
Check ($s.TargetPath -like '*\Dur-Moll-Trainer.exe' -and (Test-Path $s.TargetPath)) 'Verknuepfung zeigt auf das eigene Programm'
Start-Sleep 15
$app = Get-Process Dur-Moll-Trainer
Check ($app.MainWindowTitle -eq 'Dur-Moll-Trainer') 'Programm laeuft mit eigenem Fenster'
Check (@(Get-CimInstance Win32_Process -Filter "Name='msedgewebview2.exe'" | Where-Object { $_.CommandLine -like '*Dur-Moll-Trainer*' }).Count -gt 0) 'App-Inhalt laeuft im Fenster'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$b = [Windows.Forms.Screen]::PrimaryScreen.Bounds
$bmp = New-Object Drawing.Bitmap $b.Width, $b.Height
[Drawing.Graphics]::FromImage($bmp).CopyFromScreen(0, 0, 0, 0, $bmp.Size); $bmp.Save("$PWD\fenster.png")
[Drawing.Icon]::ExtractAssociatedIcon($s.TargetPath).ToBitmap().Save("$PWD\icon.png")

# zweite Installation ueber die laufende App, direkt in den Download-Ordner entpackt
Install $dl
Check (Test-Path "$dl\fremd.txt") 'fremde Dateien im Ordner noch da'
Check (-not (Test-Path "$dl\Install.cmd")) 'eigene Dateien geloescht'

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\Programs\Dur-Moll-Trainer\Setup.ps1" -Uninstall
Check (-not (Test-Path $lnk)) 'Deinstallation: Verknuepfung weg'
Check (-not (Test-Path "$env:LOCALAPPDATA\Programs\Dur-Moll-Trainer")) 'Deinstallation: Programmordner weg'
