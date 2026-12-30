$ErrorActionPreference = 'Stop'
$launcher = Join-Path $PSScriptRoot 'Review-Kindle.cmd'
$parts = [IO.File]::ReadAllText($launcher) -split '(?m)^# BEGIN POWERSHELL\r?$',2
if ($parts.Count -ne 2) { throw 'Launcher header missing' }
. ([ScriptBlock]::Create($parts[1])) -TestOnly
$fixture = @'
Dune (Dune Book 1) (Herbert, Frank)
- Your Highlight on page 11 | Location 17-18 | Added on Tuesday

Chakobsa clue.
==========
Dune (Frank Herbert)
- Your Note on page 32 | Location 24

Never include personal notes.
==========
Dune Messiah (Herbert, Frank)
- Your Highlight at location 50

A test.
==========
Children of Dune (Dune Chronicles, Book 3) (Frank Herbert)
- Your Highlight on page 3

A battle language.
==========
God Emperor of Dune (Frank Herbert)
- Your Highlight on page 2 | Location 2

A Fremen tongue.
==========
Heretics of Dune (Dune) (Frank Herbert)
- Highlight on page 4

Fifth.
==========
Chapterhouse Dune (Frank Herbert)
- Your Highlight on page 4

Sixth.
==========
Dune: House Atreides (Brian Herbert)
- Your Highlight on page 4

Another book.
==========
Dune (Frank Herbert)
- Your Highlight on page 11 | Location 17-18

Chakobsa clue.
==========
Unrelated (Someone Else)
- Your Highlight on page 1

Chakobsa outside this series.
==========
'@
$entries = @(Read-MuadDibClippings $fixture)
$summary = @(Get-MuadDibSummary $entries)
if ($entries.Count -ne 7 -or $summary.Count -ne 27) { throw 'Wrong number of entries' }
if (@($summary | Where-Object { $_.Highlights -eq 1 }).Count -ne 7 -or $summary[12].Source -ne 'Expanded novel' -or $summary[12].Highlights -ne 1) { throw 'Title filter failed' }
if (@($summary | Where-Object { $_.LanguageClues -eq 1 }).Count -ne 3) { throw 'Marker count failed' }
if ($summary[0].Locations[0] -ne '17-18') { throw 'Location failed' }
if ((ConvertTo-Json -InputObject $summary -Depth 4) -match 'clue\.|personal|Another book|Fifth|unrelated|Someone Else') { throw 'Unwanted report content' }
if (@(Read-MuadDibClippings '').Count) { throw 'Empty file incorrectly accepted' }
$dir = [IO.Directory]::CreateDirectory((Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString('N'))))
try {
    $env:MUADDIB_CLIPPINGS = Join-Path $dir.FullName 'My Clippings.txt'
    [IO.File]::WriteAllText($env:MUADDIB_CLIPPINGS,$fixture)
    if ((Read-MuadDibSource) -ne $fixture) { throw 'File read error' }
    if ([IO.File]::ReadAllText($env:MUADDIB_CLIPPINGS) -ne $fixture) { throw 'Source was modified' }
} finally {
    [IO.File]::Delete($env:MUADDIB_CLIPPINGS)
    [IO.Directory]::Delete($dir.FullName)
}
function New-TestFolder($Name, $Children) {
    $folder = [pscustomobject]@{ Entries = $Children }
    $folder | Add-Member -MemberType ScriptMethod -Name Items -Value { return $this.Entries }
    [pscustomobject]@{ IsFolder=$true; Name=$Name; GetFolder=$folder }
}
$item = [pscustomobject]@{ IsFolder=$false; Name='My Clippings.txt' }
$docs = New-TestFolder 'documents' @($item)
$storage = New-TestFolder 'Internal storage' @($docs)
foreach ($child in @($docs,$storage)) {
    $device = New-TestFolder 'Kindle' @($child)
    if ((Find-MuadDibPortableFile $device).Name -ne $item.Name) { throw 'Portable file discovery failed' }
}
Write-Host 'Passed Kindle highlight, privacy, deduplication and USB folder fixture checks.'
# Exercise portable staging and cleanup without connecting any device.
$fake = [pscustomobject]@{ LastDirectory='' }
$fake | Add-Member -MemberType ScriptMethod -Name NameSpace -Value {
    param($path)
    $this.LastDirectory = $path
    $destination = [pscustomobject]@{ Root=$path }
    $destination | Add-Member -MemberType ScriptMethod -Name CopyHere -Value {
        param($item, $flags)
        [IO.File]::WriteAllText((Join-Path $this.Root $item.Name),'test')
    }
    return $destination
}
$sample = [pscustomobject]@{ Name='My Clippings.txt'; Size=4 }
if ((Read-MuadDibPortableFile $fake $sample) -ne 'test') { throw 'Portable read failed' }
if (Test-Path -LiteralPath $fake.LastDirectory) { throw 'Temporary copy was left behind' }
Write-Host 'Passed temporary copy and cleanup checks.'
