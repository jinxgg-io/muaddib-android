@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "MUADDIB_SCRIPT=%~f0"
set "MUADDIB_CLIPPINGS=%~1"
title MuadDib - Kindle highlights
pushd "%SystemRoot%\System32"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -STA -NoLogo -NoProfile -Command "$text = [IO.File]::ReadAllText($env:MUADDIB_SCRIPT); $parts = $text -split '(?m)^# BEGIN POWERSHELL\r?$',2; if ($parts.Length -ne 2) {throw 'Incomplete script'}; & ([ScriptBlock]::Create($parts[1]))"
set "RESULT=%ERRORLEVEL%"
popd
echo.
pause
exit /b %RESULT%
# BEGIN POWERSHELL
param([switch]$TestOnly)
$ErrorActionPreference = 'Stop'
$books = @(
    'Dune','Dune Messiah','Children of Dune',
    'God Emperor of Dune','Heretics of Dune','Chapterhouse: Dune',
    'The Butlerian Jihad','The Machine Crusade','The Battle of Corrin',
    'Sisterhood of Dune','Mentats of Dune','Navigators of Dune',
    'House Atreides','House Harkonnen','House Corrino',
    'Princess of Dune','The Duke of Caladan','The Lady of Caladan',
    'The Heir of Caladan','Paul of Dune','The Winds of Dune',
    'Hunters of Dune','Sandworms of Dune','The Road to Dune',
    'Tales of Dune','Sands of Dune','The Dune Encyclopedia'
)
$signals = '(?i)\b(?:chakobsa|bhotani|(?:hunting|battle|fremen) (?:language|tongue)|fremen word|in fremen|means|meaning of|literally|translated as)\b'

function Get-MuadDibTitle([string]$Header) {
    $label = ($Header.Trim() -replace '\s+',' ') -replace '\s*\((?:Frank Herbert|Herbert,? Frank)\)$',''
    $label = $label -replace '(?i)\s*\((?:(?:the )?dune(?: chronicles| saga)?[, :#-]*)?(?:book|volume|vol\.?)?\s*[1-6]\)$',''
    $label = $label -replace '(?i)\s*\((?:the )?dune(?: chronicles| saga| series)?\)$',''
    $label = $label -replace '(?i)\s*\((?:english|kindle) edition\)$',''
    $label = $label -replace '(?i)^chapterhouse[: ]+dune$', 'Chapterhouse: Dune'
    $label = $label -replace '\s*\((?:Brian Herbert|Herbert,? Brian|Kevin J\.? Anderson|Anderson,? Kevin J\.?|Willis E\.? McNelly)(?:[,;& ]+(?:and )?(?:Brian Herbert|Herbert,? Brian|Kevin J\.? Anderson|Anderson,? Kevin J\.?))*\)$',''
    $label = $label -replace '^Dune:\s+(?=House )',''
    foreach ($title in $books) {
        if ($label -eq $title) { return $title }
    }
}

function Read-MuadDibClippings([string]$Content) {
    $seen = @{}
    foreach ($chunk in ($Content -split '(?m)^={8,}[ \t]*\r?$')) {
        $lines = $chunk.Trim().TrimStart([char]0xfeff) -split '\r?\n',3
        if ($lines.Count -lt 3 -or $lines[1] -notmatch '^\s*-\s*(?:Your\s+)?Highlight\b') { continue }
        $title = Get-MuadDibTitle $lines[0]
        if (!$title) { continue }
        $location = ''
        if ($lines[1] -match '(?i)\b(?:Location|Loc\.?)\s*([0-9,]+(?:[-\u2013][0-9,]+)?)') { $location = $Matches[1] }
        elseif ($lines[1] -match '(?i)\bpage\s+([0-9]+)') { $location = 'page ' + $Matches[1] }
        $passage = $lines[2].Trim()
        if (!$passage) { continue }
        $key = "$title|$location|$passage"
        if ($seen.ContainsKey($key)) { continue }
        $seen[$key] = $true
        [pscustomobject]@{ Book=$title; Location=$location; Passage=$passage; Signal=($passage -match $signals) }
    }
}

function Get-MuadDibSummary([object[]]$Entries) {
    foreach ($title in $books) {
        $hits = @($Entries | Where-Object { $_.Book -eq $title })
        $clues = @($hits | Where-Object { $_.Signal })
        [pscustomobject]@{
            Book=$title
            Source=if ($title -in $books[0..5]) { 'Original novel' } elseif ($title -in $books[6..22]) { 'Expanded novel' } elseif ($title -in $books[23..25]) { 'Collection' } else { 'Reference' }
            Highlights=$hits.Count
            LanguageClues=$clues.Count
            Locations=@($clues | ForEach-Object { $_.Location } | Where-Object { $_ })
        }
    }
}

function Find-MuadDibPortableFile($Device) {
    # MTP devices expose a storage object under This PC, sometimes without a drive letter.
    $top = @($Device.GetFolder.Items() | Where-Object { $_.IsFolder })
    $folders = @($top | Where-Object { $_.Name -eq 'documents' })
    if ($folders.Count -eq 0) {
        foreach ($storage in $top) {
            $folders += @($storage.GetFolder.Items() | Where-Object { $_.IsFolder -and $_.Name -eq 'documents' })
        }
    }
    foreach ($folder in $folders) {
        foreach ($entry in $folder.GetFolder.Items()) {
            if (!$entry.IsFolder -and ($entry.Name -eq 'My Clippings.txt' -or
                ($entry.Name -eq 'My Clippings' -and $entry.Path -match '(?i)My Clippings\.txt$'))) {
                return $entry
            }
        }
    }
}

function Read-MuadDibPortableFile($Shell, $Entry) {
    if ($Entry.Size -gt 32MB) { throw 'Clippings exceed 32 MB. Use an individual notebook export.' }
    $temp = [IO.Directory]::CreateDirectory((Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString('N'))))
    $target = Join-Path $temp.FullName 'My Clippings.txt'
    try {
        $destination = $Shell.NameSpace($temp.FullName)
        $destination.CopyHere($Entry, 4)
        for ($i=0; $i -lt 100; $i++) {
            Start-Sleep -Milliseconds 300
            if (![IO.File]::Exists($target)) { continue }
            $length = (Get-Item -LiteralPath $target).Length
            if ($length -gt 32MB) { throw 'Clippings exceed 32 MB.' }
            if ($Entry.Size -gt 0 -and $length -ne $Entry.Size) { continue }
            try {
                $stream = [IO.File]::Open($target,'Open','Read','None')
                try {
                    $reader = New-Object IO.StreamReader($stream)
                    try { return $reader.ReadToEnd() } finally { $reader.Dispose() }
                } finally { $stream.Dispose() }
            } catch [IO.IOException] { continue }
        }
        throw 'Portable file transfer timed out. Copy My Clippings.txt to Windows and drop the copy on this launcher.'
    } finally {
        if ([IO.File]::Exists($target)) { [IO.File]::Delete($target) }
        [IO.Directory]::Delete($temp.FullName)
    }
}

function Read-MuadDibSource {
    $path = $env:MUADDIB_CLIPPINGS
    if (!$path) {
        $found = @()
        foreach ($drive in [IO.DriveInfo]::GetDrives()) {
            if ($drive.DriveType -notin @('Removable','Fixed') -or !$drive.IsReady) { continue }
            if ($drive.DriveType -eq 'Fixed' -and $drive.VolumeLabel -notmatch 'Kindle') { continue }
            $candidate = Join-Path $drive.RootDirectory.FullName 'documents\My Clippings.txt'
            if ([IO.File]::Exists($candidate)) { $found += $candidate }
        }
        if ($found.Count -gt 1) { throw 'More than one clippings file found. Drag the desired file onto this launcher.' }
        if ($found.Count -eq 1) { $path = $found[0] }
    }
    if (!$path) {
        $shell = New-Object -ComObject Shell.Application
        $devices = @($shell.NameSpace(17).Items() | Where-Object {
            $_.IsFolder -and $_.Name -match 'Kindle' -and $_.Path -notmatch '^[A-Za-z]:'
        })
        if ($devices.Count -gt 1) { throw 'Connect one Kindle or drop a local copy of My Clippings.txt onto the launcher.' }
        if ($devices.Count -eq 1) {
            $item = Find-MuadDibPortableFile $devices[0]
            if ($item) { return Read-MuadDibPortableFile $shell $item }
        }
        throw 'No My Clippings.txt found. Unlock Kindle and select USB file transfer. Check This PC > Kindle > documents. You can also drag a local copy of My Clippings.txt onto this launcher.'
    }
    if ([IO.Path]::GetExtension($path) -ne '.txt' -or ![IO.File]::Exists($path)) { throw 'Choose a local clippings text file.' }
    if ((Get-Item -LiteralPath $path).Length -gt 32MB) { throw 'Clippings exceed 32 MB.' }
    return [IO.File]::ReadAllText($path)
}

if ($TestOnly) { return }
try {
    Write-Host 'Finding Kindle highlights for six original novels and 21 expanded sources.'
    Write-Host 'Only English highlight records in My Clippings.txt are checked. No book files are copied or unlocked.'
    $entries = @(Read-MuadDibClippings (Read-MuadDibSource))
    $summary = @(Get-MuadDibSummary $entries)
    $summary | Format-Table Book,Highlights,LanguageClues -AutoSize | Out-Host
    if (!$entries.Count) {
        Write-Host 'No matching highlights found. A Kindle book can be present without any highlight records.'
        Write-Host 'Check for individual English book titles or use a single-book notebook export.'
        exit 0
    }
    $folder = Join-Path ([IO.Path]::GetDirectoryName($env:MUADDIB_SCRIPT)) ('MuadDib-Review-' + [guid]::NewGuid().ToString('N').Substring(0,8))
    [void][IO.Directory]::CreateDirectory($folder)
    $report = Join-Path $folder 'Dune-review.json'
    [IO.File]::WriteAllText($report, (ConvertTo-Json -InputObject $summary -Depth 4))
    Write-Host "Counts and locations only: $report"
    Write-Host 'Nothing is uploaded. You can review this JSON before sharing it.'
    $answer = Read-Host 'Also save a private text file of matching Dune highlights for your own review? [y/N]'
    if ($answer -eq 'y') {
        $selected = foreach ($entry in $entries) {
            $at = if ($entry.Location) { $entry.Location } else { 'unknown' }
            "$($entry.Book) - $at" + [Environment]::NewLine + $entry.Passage
        }
        [IO.File]::WriteAllText((Join-Path $folder 'Dune-highlights-private.txt'), ($selected -join ([Environment]::NewLine * 2)))
        Write-Host 'Private highlights saved locally. Share only short relevant excerpts after checking them.'
    }
    Start-Process -FilePath 'explorer.exe' -ArgumentList ('"' + $folder + '"')
} catch {
    Write-Host ('Stopped. ' + $_.Exception.Message) -ForegroundColor Yellow
    exit 1
}
