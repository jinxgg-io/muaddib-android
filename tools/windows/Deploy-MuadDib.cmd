@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "MUADDIB_SCRIPT=%~f0"
title MuadDib - USB deployment
pushd "%SystemRoot%\System32"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -Command "$text = [IO.File]::ReadAllText($env:MUADDIB_SCRIPT); $parts = $text -split '(?m)^# BEGIN POWERSHELL\r?$',2; if ($parts.Length -ne 2) {throw 'Incomplete script'}; & ([ScriptBlock]::Create($parts[1]))"
set "RESULT=%ERRORLEVEL%"
popd
echo.
pause
exit /b %RESULT%
# BEGIN POWERSHELL
# Windows 11 / Windows PowerShell 5.1. No policy changes, uninstall or data reset.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$PSNativeCommandUseErrorActionPreference = $false
$repo = 'jinxgg-io/muaddib-android'
$curl = Join-Path $env:SystemRoot 'System32\curl.exe'
$stage = 'initialization'
$work = $null
$failed = $false

function Save-Download([string]$url, [string]$file, [string]$expected = '') {
    & $curl -q --fail --silent --show-error --location --proto '=https' --proto-redir '=https' --connect-timeout 15 --max-time 180 --retry 2 --user-agent 'MuadDib-USB/1.0' --output $file $url
    if ($LASTEXITCODE -ne 0) { throw "Download failed (curl $LASTEXITCODE). Check your connection or GitHub rate limit and retry." }
    if ($expected) {
        if ($expected -notmatch '^[a-f0-9]{64}$' -or (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $expected) {
            throw 'SHA-256 mismatch. Stopped before using the download.'
        }
    }
}

function Get-GoogleTools([string]$archive, [string]$digest, [string]$subdir) {
    $file = Join-Path $work $archive
    Write-Host "Downloading and verifying $archive from Google..."
    Save-Download "https://dl.google.com/android/repository/$archive" $file $digest
    $dest = Join-Path $work $subdir
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::ExtractToDirectory($file,$dest)
    return $dest
}

function Invoke-Bridge {
    $ErrorActionPreference = 'Continue'
    $output = & $adb @args 2>&1
    $rc = $LASTEXITCODE
    return [pscustomobject]@{ Code = $rc; Text = ($output -join [Environment]::NewLine).Trim() }
}

function Read-Phone {
    $result = Invoke-Bridge -t $transport @args
    if ($result.Code -ne 0) { throw ('Phone connection or command failed. ' + $result.Text) }
    return $result.Text
}

function Find-Phone {
    $server = Invoke-Bridge start-server
    if ($server.Code) { throw $server.Text }
    $limit = [DateTime]::UtcNow.AddSeconds(60)
    $last = ''
    do {
        $state = Invoke-Bridge -d get-state
        if ($state.Code -eq 0 -and $state.Text -eq 'device') {
            $id = Invoke-Bridge -d get-serialno
            if ($id.Code -ne 0 -or -not $id.Text -or $id.Text -eq 'unknown') { throw 'USB connection changed. Reconnect one phone and retry.' }
            $devices = Invoke-Bridge devices -l
            $pattern = '(?m)^' + [regex]::Escape($id.Text) + '\s+device\b[^\r\n]*\btransport_id:(\d+)'
            $found = [regex]::Matches($devices.Text,$pattern)
            if ($found.Count -ne 1) { throw 'Could not identify one USB connection. Disconnect extra devices, update SDK Platform Tools and retry.' }
            return $found[0].Groups[1].Value
        }
        if ($state.Text -match 'more than one|multiple devices') { throw 'Multiple USB devices detected. Leave only the intended Android phone connected and run again.' }
        if ($state.Text -match 'unauthorized|authorizing') {
            $hint = 'Unlock your phone and tap Allow on the USB debugging prompt. If missing, reconnect USB.'
        } elseif ($state.Text -match 'offline') {
            $hint = 'Phone is offline. Unlock it and reconnect the USB cable.'
        } elseif ($state.Text -match 'no devices|no usb|device not found|not found|connecting') {
            $hint = 'Connect one unlocked phone with a data cable and enable USB debugging. Check the Windows USB driver if needed.'
        } else { throw ('ADB reported: ' + $state.Text) }
        if ($last -ne $hint) { Write-Host $hint -ForegroundColor Yellow; $last = $hint }
        Start-Sleep -Seconds 2
    } while ([DateTime]::UtcNow -lt $limit)
    throw ('No authorized USB phone after 60 seconds. ' + $last)
}

function Get-ReleaseApk {
    # GitHub /latest omits prereleases. This repository publishes test builds as prereleases.
    $json = Join-Path $work 'releases.json'
    Save-Download "https://api.github.com/repos/$repo/releases?per_page=100" $json
    $releases = Get-Content -Raw -Encoding UTF8 -LiteralPath $json | ConvertFrom-Json
    $recent = $releases | Where-Object { !$_.draft -and $_.published_at } | Sort-Object { [datetime]$_.published_at } -Descending
    foreach ($release in $recent) {
        $tag = [string]$release.tag_name
        if ($tag -cnotmatch '^v(\d+\.\d+\.\d+(?:-[a-zA-Z0-9.-]+)?)$') { continue }
        $version = $Matches[1]
        $name = "MuadDib-$version.apk"
        $assets = @($release.assets | Where-Object { $_.name -ceq $name -and $_.state -eq 'uploaded' })
        if ($assets.Count -eq 0) { continue }
        if ($assets.Count -ne 1) { throw 'Multiple matching APKs in the same release.' }
        $asset = $assets[0]
        $base = "https://github.com/$repo/releases/download/$tag"
        if ($asset.browser_download_url -cne "$base/$name") { throw 'Unexpected APK URL. Check the release on GitHub.' }
        Write-Host "Selected $tag from $repo. Downloading $name..."
        if ($asset.digest -match '^sha256:([a-f0-9]{64})$') {
            $sha = $Matches[1]
        } elseif (!$asset.digest -and ($release.assets.name -ccontains 'SHA256SUMS')) {
            $sums = Join-Path $work 'SHA256SUMS'
            Save-Download "$base/SHA256SUMS" $sums
            $pattern = '(?mi)^([a-f0-9]{64})[ \t]+\*?(?:\./)?' + [regex]::Escape($name) + '\r?$'
            $hits = [regex]::Matches([IO.File]::ReadAllText($sums),$pattern)
            if ($hits.Count -ne 1) { throw 'No unique APK checksum in SHA256SUMS.' }
            $sha = $hits[0].Groups[1].Value
        } else { throw 'The release has no usable SHA-256 digest. Installation stopped.' }
        $path = Join-Path $work $name
        Save-Download "$base/$name" $path $sha
        Write-Host 'APK SHA-256 verified.'
        return [pscustomobject]@{ Path=$path; Version=$version; Sha256=$sha }
    }
    throw "No published MuadDib APK found at https://github.com/$repo/releases."
}

function Get-ApkInfo([string]$path, [string]$version) {
    $badging = (& $aapt dump badging $path) -join [Environment]::NewLine
    if ($LASTEXITCODE -ne 0) { throw 'Android Build Tools could not inspect the APK.' }
    if ($badging -cnotmatch "(?m)^package: name='(io\.jinxgg\.muaddib)' versionCode='(\d+)' versionName='([^']+)'") {
        throw 'No compatible release yet. Wait for v0.2.1 or later. No versioned preview was installed.'
    }
    $package = $Matches[1]
    $code = $Matches[2]
    if ($Matches[3] -cne $version -or [int]$code -lt 5) { throw 'APK version does not match the update series.' }
    if ($badging -cnotmatch "(?m)^launchable-activity: name='(io\.jinxgg\.study\.[a-zA-Z0-9_.]+)'") { throw 'No expected launcher activity in the APK.' }
    $activity = $Matches[1]
    if ($badging -notmatch "(?m)^sdkVersion:'(\d+)'") { throw 'APK minimum Android version missing.' }
    return [pscustomobject]@{ Package=$package; Code=$code; Activity=$activity; MinApi=[int]$Matches[1] }
}

function Test-ExistingApk([string]$packageName, [string]$expected) {
    $installed = Invoke-Bridge -t $transport shell pm path $packageName
    if ($installed.Code -ne 0 -or $installed.Text -cnotmatch '^package:(/data/app/[a-zA-Z0-9._~+=/-]+/base\.apk)$') { return $false }
    # Reuse only a byte-for-byte identical APK. Some phones restrict reading the APK.
    $existingApk = $Matches[1]
    $sum = Invoke-Bridge -t $transport shell sha256sum $existingApk
    return ($sum.Code -eq 0 -and $sum.Text -match '^([a-fA-F0-9]{64})\s' -and $Matches[1] -eq $expected)
}

function Get-InstallHint([string]$message) {
    switch -Regex ($message) {
        'UPDATE_INCOMPATIBLE|SIGNATURE|VERSION_DOWNGRADE|INCONSISTENT_CERTIFICATES' { return 'A conflicting build is installed. No app was removed. Keep it to preserve progress and check the version or signing key.' }
        'USER_RESTRICTED|INSTALL_CANCELED|INSTALL_CANCELLED|BLOCKED_BY' { return 'Unlock the phone and approve the installation. Check device policy or Install via USB settings if available.' }
        'INSUFFICIENT_STORAGE' { return 'Free some storage on the phone and retry.' }
        'unauthorized|offline|transport|no devices|device .*not found' { return 'Reconnect the unlocked phone and approve USB debugging, then retry.' }
        default { return 'Check the phone for an installation prompt. Keep the error above for troubleshooting.' }
    }
}

try {
    Write-Host 'MuadDib | Deploy the newest published APK over USB' -ForegroundColor Cyan
    Write-Host 'Keep the phone unlocked and approve USB debugging on this computer.'
    $work = (New-Item -ItemType Directory -Path (Join-Path ([IO.Path]::GetTempPath()) ('MuadDib-' + [guid]::NewGuid().ToString('N')))).FullName
    foreach ($name in @('ANDROID_SERIAL','ADB_SERVER_SOCKET','ANDROID_ADB_SERVER_ADDRESS','ANDROID_ADB_SERVER_PORT')) {
        [Environment]::SetEnvironmentVariable($name,$null,'Process')
    }
    $stage = 'Android tools'
    $adb = $null
    $aapt = $null
    $roots = @($env:ANDROID_HOME, $env:ANDROID_SDK_ROOT, (Join-Path $env:LOCALAPPDATA 'Android\Sdk'))
    foreach ($root in $roots) {
        if (!$root -or !(Test-Path -LiteralPath $root -PathType Container)) { continue }
        $candidate = Join-Path $root 'platform-tools\adb.exe'
        if (!$adb -and (Test-Path -LiteralPath $candidate -PathType Leaf)) { $adb = $candidate }
        if (!$aapt) {
            $builds = Get-ChildItem -LiteralPath (Join-Path $root 'build-tools') -Directory -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' } | Sort-Object { [version]$_.Name } -Descending
            foreach ($build in $builds) {
                $candidate = Join-Path $build.FullName 'aapt.exe'
                if (Test-Path -LiteralPath $candidate -PathType Leaf) { $aapt = $candidate; break }
            }
        }
    }
    if (!$adb) { $adb = (Get-Command adb.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source }
    if (!$adb -or !$aapt) {
        Write-Host 'Missing Android tools. This run can use temporary, checksum-verified Google downloads (up to 67 MB).'
        Write-Host 'Google Android SDK terms: https://developer.android.com/studio/terms'
        if ((Read-Host 'If you accept the terms and want to download the missing tools, type Y') -ne 'Y') { throw 'Setup cancelled. Install Android SDK Platform Tools and Build Tools to use this script.' }
        if (!$adb) {
            $dir = Get-GoogleTools 'platform-tools_r37.0.3-win.zip' '89d108360a3bf2924d3bea837239edaccc22fd6ff5befd3787c4348a9fe4f09d' 'platform'
            $adb = Join-Path $dir 'platform-tools\adb.exe'
        }
        if (!$aapt) {
            $dir = Get-GoogleTools 'build-tools_r37_windows.zip' '68075aa319ed8a01cf1a565ed1e61a3c1a801dd49191c35851248dc293c33b1a' 'build'
            $aapt = Join-Path $dir 'android-37.0\aapt.exe'
        }
    }
    if ($adb -isnot [string] -or !$adb -or !(Test-Path -LiteralPath $adb -PathType Leaf)) {
        throw 'adb.exe is missing. Install Android SDK Platform Tools and run again.'
    }
    if ($aapt -isnot [string] -or !$aapt -or !(Test-Path -LiteralPath $aapt -PathType Leaf)) {
        throw 'aapt.exe is missing. Install Android SDK Build Tools and run again.'
    }
    $probe = Invoke-Bridge version
    if ($probe.Code -ne 0 -or $probe.Text -notmatch 'Android Debug Bridge version') {
        throw 'adb.exe could not start. Reinstall Android SDK Platform Tools and retry.'
    }
    Write-Host ('ADB ready  ' + ($probe.Text -split '\r?\n')[0])
    $stage = 'USB connection'
    Write-Host '[1/5] Looking for one authorized USB phone...'
    $transport = Find-Phone
    $model = Read-Phone shell getprop ro.product.model
    $api = [int](Read-Phone shell getprop ro.build.version.sdk)
    Write-Host "Connected to $model (Android API $api)."
    $stage = 'GitHub download and verification'
    Write-Host '[2/5] Checking GitHub releases, including previews...'
    $release = Get-ReleaseApk
    $stage = 'APK check'
    $info = Get-ApkInfo $release.Path $release.Version
    if ($api -lt $info.MinApi) { throw "The phone needs Android API $($info.MinApi) or later." }
    $pkg = $info.Package
    $stage = 'installation'
    Write-Host "[3/5] Checking $pkg on $model..."
    if ((Read-Phone get-state) -ne 'device') { throw 'Phone disconnected. Reconnect and retry.' }
    $prior = Invoke-Bridge -t $transport shell dumpsys package $pkg
    if ($prior.Code -ne 0) { throw 'Cannot check installed version. Reconnect the phone and retry.' }
    $installedCode = 0
    if ($prior.Text -match '(?m)^\s*versionCode=(\d+)\b') { $installedCode = [int]$Matches[1] }
    if ($installedCode -gt [int]$info.Code) { throw 'A newer build is already installed. No downgrade attempted.' }
    if ($installedCode -eq 0) {
        Write-Host 'First install for this update series. Older previews stay installed with their own data.'
    }
    if (Test-ExistingApk $pkg $release.Sha256) {
        Write-Host 'The identical APK is already installed. Skipping reinstall.'
    } else {
        if ($installedCode -gt 0) { Write-Host "Updating in place from build $installedCode. Approve any prompt." }
        else { Write-Host 'Installing. Approve any prompt on your phone.' }
        $install = Invoke-Bridge -t $transport install -r $release.Path
        if ($install.Code -ne 0 -or $install.Text -notmatch '(?m)^Success\s*$' -or $install.Text -match 'Failure \[') {
            throw ($install.Text + [Environment]::NewLine + (Get-InstallHint $install.Text))
        }
    }
    $stage = 'installed version check'
    Write-Host '[4/5] Verifying the package on the phone...'
    $location = Read-Phone shell pm path $pkg
    if ($location -notmatch '(?m)^package:.+\.apk') { throw 'The phone did not return an installed APK path.' }
    $details = Read-Phone shell dumpsys package $pkg
    $versionPattern = '(?m)^\s*versionName=' + [regex]::Escape($release.Version) + '\s*$'
    $codePattern = '(?m)^\s*versionCode=' + $info.Code + '(?:\s|$)'
    if ($details -notmatch $versionPattern -or $details -notmatch $codePattern) { throw 'The installed version did not match the downloaded APK.' }
    Write-Host "Verified installed: MuadDib $($release.Version) on $model." -ForegroundColor Green
    $stage = 'launch (installation verified)'
    Write-Host '[5/5] Opening MuadDib...'
    $launch = Invoke-Bridge -t $transport shell am start -W -n "$pkg/$($info.Activity)"
    if ($launch.Code -ne 0 -or $launch.Text -match '(?im)^\s*(Error|Exception|SecurityException)' -or $launch.Text -notmatch '(?mi)^\s*Status:\s*ok\s*$') {
        throw ($launch.Text + [Environment]::NewLine + 'The app is installed. Unlock your phone and open MuadDib from the app drawer.')
    }
    Write-Host 'Android confirmed the launch. Check your phone.' -ForegroundColor Green
} catch {
    $failed = $true
    Write-Host "Stopped during $stage." -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Yellow
} finally {
    if ($work) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
}
if ($failed) { exit 1 }
exit 0
