# Dur-Moll-Trainer - Installation fuer Windows (ohne Adminrechte)
# Legt Verknuepfungen an, oeffnet die App und loescht danach ZIP-Datei und entpackten Ordner.
param([string]$Source = '', [switch]$Uninstall)

$ErrorActionPreference = 'Stop'
$Name  = 'Dur-Moll-Trainer'
$Url   = 'https://loaxleo.github.io/Dur-Moll-Trainer/'
$Dir   = Join-Path $env:LOCALAPPDATA "Programs\$Name"
$Key   = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\$Name"
$Links = @((Join-Path ([Environment]::GetFolderPath('Programs')) "$Name.lnk"),
           (Join-Path ([Environment]::GetFolderPath('Desktop'))  "$Name.lnk"))
$Files = 'Install.cmd', 'Setup.ps1', 'trainer.ico'   # genau diese Dateien liegen im Download
$PsExe = "$env:WINDIR\System32\WindowsPowerShell\v1.0\powershell.exe"

function Get-AppBrowser {
    # Standardbrowser, wenn er ein App-Fenster kann (Brave, Chrome, Edge, Vivaldi), sonst Edge
    try {
        $id  = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\Shell\Associations\UrlAssociations\https\UserChoice').ProgId
        $cmd = (Get-Item -LiteralPath "Registry::HKEY_CLASSES_ROOT\$id\shell\open\command").GetValue('')
        if ($cmd -match '^"?([^"]+?\\(brave|chrome|msedge|vivaldi)\.exe)' -and (Test-Path -LiteralPath $Matches[1])) { return $Matches[1] }
    } catch { }
    foreach ($p in ${env:ProgramFiles(x86)}, $env:ProgramFiles) {
        $e = "$p\Microsoft\Edge\Application\msedge.exe"
        if (Test-Path -LiteralPath $e) { return $e }
    }
    return ''
}

function Test-OwnZip([string]$Path) {
    # Nur eine ZIP-Datei, die genau unsere Dateien und sonst nichts enthaelt
    try {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $z = [IO.Compression.ZipFile]::OpenRead($Path)
        try { $n = @($z.Entries | ForEach-Object { $_.FullName }) } finally { $z.Dispose() }
        return ($n.Count -eq $Files.Count) -and -not (Compare-Object $n $Files)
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
    if ($Uninstall) {
        $Links | ForEach-Object { Remove-Item -LiteralPath $_ -Force -ErrorAction SilentlyContinue }
        Remove-Item -LiteralPath $Key -Recurse -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $Dir -Recurse -Force -ErrorAction SilentlyContinue
        exit
    }

    New-Item -ItemType Directory -Path $Dir -Force | Out-Null
    Copy-Item -LiteralPath "$env:TEMP\dmt-Setup.ps1"   -Destination "$Dir\Setup.ps1"   -Force
    Copy-Item -LiteralPath "$env:TEMP\dmt-trainer.ico" -Destination "$Dir\trainer.ico" -Force

    $browser = Get-AppBrowser
    $shell = New-Object -ComObject WScript.Shell
    foreach ($l in $Links) {
        $s = $shell.CreateShortcut($l)
        if ($browser) { $s.TargetPath = $browser; $s.Arguments = "--app=$Url" }
        else { $s.TargetPath = "$env:WINDIR\explorer.exe"; $s.Arguments = "`"$Url`"" }
        $s.IconLocation = "$Dir\trainer.ico,0"
        $s.Save()
    }

    # Eintrag unter Windows-Einstellungen > Apps
    New-Item -Path $Key -Force | Out-Null
    $props = @{ DisplayName = $Name; Publisher = 'loaleo'; DisplayIcon = "$Dir\trainer.ico"; InstallLocation = $Dir
                UninstallString = "`"$PsExe`" -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$Dir\Setup.ps1`" -Uninstall" }
    foreach ($p in $props.GetEnumerator()) { Set-ItemProperty -Path $Key -Name $p.Key -Value $p.Value }
    Set-ItemProperty -Path $Key -Name NoModify -Value 1 -Type DWord
    Set-ItemProperty -Path $Key -Name NoRepair -Value 1 -Type DWord

    Start-Process -FilePath $Links[0]
    if ($Source) { Remove-Download ([IO.Path]::GetFullPath($Source).TrimEnd('\')) }
    Remove-Item -LiteralPath "$env:TEMP\dmt-Setup.ps1", "$env:TEMP\dmt-trainer.ico" -Force -ErrorAction SilentlyContinue
} catch {
    Add-Type -AssemblyName System.Windows.Forms
    [void][Windows.Forms.MessageBox]::Show("Die Installation hat nicht geklappt:`n$($_.Exception.Message)", $Name)
    exit 1
}
