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
Write-Host "    $($s.TargetPath) $($s.Arguments)"
Check ($s.Arguments -like '*loaxleo.github.io/Dur-Moll-Trainer/*') 'Verknuepfung oeffnet die App'

Install $dl   # direkt in den Download-Ordner entpackt
Check (Test-Path "$dl\fremd.txt") 'fremde Dateien im Ordner noch da'
Check (-not (Test-Path "$dl\Install.cmd")) 'eigene Dateien geloescht'

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\Programs\Dur-Moll-Trainer\Setup.ps1" -Uninstall
Check (-not (Test-Path $lnk)) 'Deinstallation: Verknuepfung weg'
Check (-not (Test-Path "$env:LOCALAPPDATA\Programs\Dur-Moll-Trainer")) 'Deinstallation: Programmordner weg'
