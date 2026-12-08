# Dur-Moll-Trainer - Installation fuer Windows (ohne Adminrechte)
# Baut das Programm aus App.cs, legt Verknuepfungen an, oeffnet die App und loescht danach ZIP-Datei und entpackten Ordner.
param([string]$Source = '', [switch]$Uninstall)

$ErrorActionPreference = 'Stop'
$Name  = 'Dur-Moll-Trainer'
$Dir   = Join-Path $env:LOCALAPPDATA "Programs\$Name"
$Exe   = Join-Path $Dir "$Name.exe"
$Temp  = Join-Path $env:TEMP 'dmt-setup'
$Key   = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\$Name"
$Links = @((Join-Path ([Environment]::GetFolderPath('Programs')) "$Name.lnk"),
           (Join-Path ([Environment]::GetFolderPath('Desktop'))  "$Name.lnk"))
$Parts = 'Setup.ps1', 'App.cs', 'trainer.ico', 'Microsoft.Web.WebView2.Core.dll', 'Microsoft.Web.WebView2.WinForms.dll', 'WebView2Loader.dll', 'WebView2-LICENSE.txt'
$Files = @('Install.cmd') + $Parts   # genau diese Dateien liegen im Download
$PsExe = "$env:WINDIR\System32\WindowsPowerShell\v1.0\powershell.exe"

function Stop-App {
    $run = @(Get-Process -Name $Name -ErrorAction SilentlyContinue)
    foreach ($p in $run) { [void]$p.CloseMainWindow() }
    foreach ($p in $run) { if (-not $p.WaitForExit(5000)) { $p.Kill(); [void]$p.WaitForExit(5000) } }
}

function Build-App {
    # mit dem C#-Compiler, der in Windows enthalten ist (.NET Framework 4)
    $fx  = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319"
    $out = & "$fx\csc.exe" /nologo /target:winexe /platform:x64 /optimize+ "/out:$Exe" "/win32icon:$Dir\trainer.ico" `
        "/r:$Dir\Microsoft.Web.WebView2.Core.dll" "/r:$Dir\Microsoft.Web.WebView2.WinForms.dll" `
        /r:System.Windows.Forms.dll /r:System.Drawing.dll /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll "$Dir\App.cs"
    if ($LASTEXITCODE -ne 0) { throw ($out | Select-Object -First 3 | Out-String) }
}

function Test-OwnZip([string]$Path) {
    # Nur eine ZIP-Datei mit unserem Setup, die sonst nichts Fremdes enthaelt (auch die von 1.1)
    try {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $z = [IO.Compression.ZipFile]::OpenRead($Path)
        try { $n = @($z.Entries | ForEach-Object { $_.FullName }) } finally { $z.Dispose() }
        return ($n -contains 'Setup.ps1') -and ($n -contains 'trainer.ico') -and -not ($n | Where-Object { $Files -notcontains $_ })
    } catch { return $false }
}

function Remove-Download([string]$Folder) {
    # Im Quellcode-Ordner (Entwicklung) nichts loeschen
    if (Test-Path -LiteralPath (Join-Path (Split-Path $Folder -Parent) 'index.html')) { return }
    $downloads = (New-Object -ComObject Shell.Application).NameSpace('shell:Downloads').Self.Path
    $zips = @(foreach ($d in @($Folder, (Split-Path $Folder -Parent), $downloads) | Select-Object -Unique) {
        Get-ChildItem -LiteralPath $d -Filter '*.zip' -File -ErrorAction SilentlyContinue
    }) | Where-Object { Test-OwnZip $_.FullName } | ForEach-Object { $_.FullName }
    # Nur die eigenen Dateien loeschen, den Ordner nur, wenn er danach leer ist
    $own = @($Files | ForEach-Object { Join-Path $Folder $_ }) + @($zips) | Where-Object { $_ } | Select-Object -Unique
    for ($i = 0; $i -lt 10; $i++) {
        Start-Sleep -Seconds 1
        $own | ForEach-Object { Remove-Item -LiteralPath $_ -Force -ErrorAction SilentlyContinue }
        if ($own | Where-Object { Test-Path -LiteralPath $_ }) { continue }
        if (@($downloads, [Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('MyDocuments'), $env:USERPROFILE) -contains $Folder) { return }
        if (@(Get-ChildItem -LiteralPath $Folder -Force -ErrorAction SilentlyContinue).Count -gt 0) { return }
        try { [IO.Directory]::Delete($Folder); return } catch { }
    }
}

try {
    Set-Location $env:TEMP
    Stop-App
    if ($Uninstall) {
        $Links | ForEach-Object { Remove-Item -LiteralPath $_ -Force -ErrorAction SilentlyContinue }
        Remove-Item -LiteralPath $Key -Recurse -Force -ErrorAction SilentlyContinue
        Start-Sleep -Seconds 2   # WebView2 braucht kurz zum Beenden
        Remove-Item -LiteralPath $Dir, (Join-Path $env:LOCALAPPDATA $Name) -Recurse -Force -ErrorAction SilentlyContinue
        exit
    }

    New-Item -ItemType Directory -Path $Dir -Force | Out-Null
    foreach ($f in $Parts) { Copy-Item -LiteralPath "$Temp\$f" -Destination "$Dir\$f" -Force; Unblock-File -LiteralPath "$Dir\$f" }
    Build-App

    $shell = New-Object -ComObject WScript.Shell
    foreach ($l in $Links) {
        $s = $shell.CreateShortcut($l)
        $s.TargetPath = $Exe; $s.Arguments = ''; $s.WorkingDirectory = $Dir
        $s.IconLocation = "$Exe,0"
        $s.Save()
    }

    Start-Process "$env:WINDIR\System32\ie4uinit.exe" '-show' -WindowStyle Hidden -ErrorAction SilentlyContinue   # Symbole neu laden

    # Eintrag unter Windows-Einstellungen > Apps
    New-Item -Path $Key -Force | Out-Null
    $props = @{ DisplayName = $Name; Publisher = 'loaleo'; DisplayIcon = "$Exe,0"; InstallLocation = $Dir
                UninstallString = "`"$PsExe`" -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$Dir\Setup.ps1`" -Uninstall" }
    foreach ($p in $props.GetEnumerator()) { Set-ItemProperty -Path $Key -Name $p.Key -Value $p.Value }
    Set-ItemProperty -Path $Key -Name NoModify -Value 1 -Type DWord
    Set-ItemProperty -Path $Key -Name NoRepair -Value 1 -Type DWord

    Start-Process -FilePath $Exe -WorkingDirectory $Dir
    if ($Source) { Remove-Download ([IO.Path]::GetFullPath($Source).TrimEnd('\')) }
    Remove-Item -LiteralPath $Temp -Recurse -Force -ErrorAction SilentlyContinue
} catch {
    Add-Type -AssemblyName System.Windows.Forms
    [void][Windows.Forms.MessageBox]::Show("Die Installation hat nicht geklappt:`n$($_.Exception.Message)", $Name)
    exit 1
}
