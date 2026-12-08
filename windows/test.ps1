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
function HasColor($img, $hex, $min) {
    # zaehlt Bildpunkte, die der Farbe sehr nahe kommen
    $c = [Drawing.ColorTranslator]::FromHtml($hex); $n = 0
    for ($x = 0; $x -lt $img.Width; $x += $step) { for ($y = 0; $y -lt $img.Height; $y += $step) {
        $q = $img.GetPixel($x, $y)
        if ([Math]::Abs($q.R - $c.R) + [Math]::Abs($q.G - $c.G) + [Math]::Abs($q.B - $c.B) -lt 24) { $n++ }
    } }
    Write-Host "    $hex $n"; return $n -ge $min
}
$step = 1
$icon = [Drawing.Icon]::ExtractAssociatedIcon($s.TargetPath).ToBitmap()
Check ((HasColor $icon '#161616' 100) -and (HasColor $icon '#ffd400' 200)) 'Programm traegt das Klavier-Logo'
Add-Type 'using System;using System.Runtime.InteropServices;public class U{[DllImport("user32.dll")]public static extern IntPtr SendMessage(IntPtr h,int m,IntPtr w,IntPtr l);}'
$h = [U]::SendMessage($app.MainWindowHandle, 0x7F, [IntPtr]1, [IntPtr]0)
$size = [Drawing.Icon]::FromHandle($h).Width
Check ($size -eq 24) "Symbol in Taskleisten-Groesse ($size px)"
$b = [Windows.Forms.Screen]::PrimaryScreen.Bounds
$bmp = New-Object Drawing.Bitmap $b.Width, $b.Height
[Drawing.Graphics]::FromImage($bmp).CopyFromScreen(0, 0, 0, 0, $bmp.Size)
$step = 4
# Das Fenster zeigt die veroeffentlichte Seite, beim Testen also noch die vorherige Version (bis 1.2 gelb)
Check ((HasColor $bmp '#ff5a1f' 60) -or (HasColor $bmp '#ffc933' 60)) 'App ist im Fenster sichtbar'

Check ((Select-String index.html -Pattern 'name="shell" content="(\d+)"').Matches[0].Groups[1].Value -eq (Select-String windows/App.cs -Pattern 'const int Shell = (\d+)').Matches[0].Groups[1].Value) 'Programmstand in index.html und App.cs gleich'

# Selbst-Update: laedt das veroeffentlichte Release und installiert es ueber die laufende App
$before = (Get-Item $s.TargetPath).LastWriteTime
Start-Process $s.TargetPath '--update'
for ($i = 0; $i -lt 40 -and ((Get-Item $s.TargetPath -ErrorAction SilentlyContinue).LastWriteTime -eq $before); $i++) { Start-Sleep 1 }
Start-Sleep 8
Check ((Get-Item $s.TargetPath).LastWriteTime -gt $before) 'Selbst-Update installiert'
Check ([bool](Get-Process Dur-Moll-Trainer -ErrorAction SilentlyContinue)) 'App laeuft nach dem Update wieder'

# dritte Installation ueber die laufende App, direkt in den Download-Ordner entpackt
Install $dl
Check (Test-Path "$dl\fremd.txt") 'fremde Dateien im Ordner noch da'
Check (-not (Test-Path "$dl\Install.cmd")) 'eigene Dateien geloescht'

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\Programs\Dur-Moll-Trainer\Setup.ps1" -Uninstall
Check (-not (Test-Path $lnk)) 'Deinstallation: Verknuepfung weg'
Check (-not (Test-Path "$env:LOCALAPPDATA\Programs\Dur-Moll-Trainer")) 'Deinstallation: Programmordner weg'
