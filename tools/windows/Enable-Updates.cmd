@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "MUADDIB_SETUP=%~f0"
set "MUADDIB_TEST="
if /i "%~1"=="--test" set "MUADDIB_TEST=1"
pushd "%SystemRoot%\System32"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -Command "$parts = [IO.File]::ReadAllText($env:MUADDIB_SETUP) -split '(?m)^# BEGIN POWERSHELL\r?$',2; if ($parts.Length -ne 2) {throw 'Incomplete script'}; & ([ScriptBlock]::Create($parts[1]))"
set "RESULT=%ERRORLEVEL%"
popd
if not defined MUADDIB_TEST pause
exit /b %RESULT%
# BEGIN POWERSHELL
$ErrorActionPreference = 'Stop'
$repo = 'jinxgg-io/muaddib-android'
$secret = 'MUADDIB_ANDROID_SIGNING'
$pin = 'MUADDIB_ANDROID_CERT_SHA256'
$test = $env:MUADDIB_TEST -eq '1'
$env:GH_HOST = 'github.com'
$env:GH_DEBUG = $null
$env:GH_PROMPT_DISABLED = $null
$env:GH_PAGER = 'cat'
$store = $null
$cert = $null

function New-SigningCertificate {
    $rsa = if ($env:OS -eq 'Windows_NT') {
        [Security.Cryptography.RSACng]::new(3072)
    } else {
        [Security.Cryptography.RSA]::Create(3072)
    }
    try {
        $request = [Security.Cryptography.X509Certificates.CertificateRequest]::new(
            'CN=MuadDib Android, O=jinxgg-io', $rsa, [Security.Cryptography.HashAlgorithmName]::SHA256,
            [Security.Cryptography.RSASignaturePadding]::Pkcs1)
        return $request.CreateSelfSigned([DateTimeOffset]::UtcNow.AddDays(-1), [DateTimeOffset]::UtcNow.AddYears(40))
    } finally { $rsa.Dispose() }
}

function Get-Fingerprint($certificate) {
    $hash = [Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($hash.ComputeHash($certificate.RawData)).Replace('-','').ToLowerInvariant() }
    finally { $hash.Dispose() }
}

function Export-ForActions($certificate) {
    # GitHub gets a randomly protected copy, never the owner's backup passphrase.
    $bytes = New-Object byte[] 36
    $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
    try { $rng.GetBytes($bytes) } finally { $rng.Dispose() }
    $keyPass = [Convert]::ToBase64String($bytes)
    $blob = $certificate.Export([Security.Cryptography.X509Certificates.X509ContentType]::Pfx, $keyPass)
    return [Convert]::ToBase64String($blob) + ':' + $keyPass
}

function Read-SigningBackup($path, $password) {
    $flags = [Security.Cryptography.X509Certificates.X509KeyStorageFlags]::Exportable -bor [Security.Cryptography.X509Certificates.X509KeyStorageFlags]::EphemeralKeySet
    return [Security.Cryptography.X509Certificates.X509Certificate2]::new([string]$path, $password, $flags)
}

function Write-NewBackup($path, $password) {
    $fresh = New-SigningCertificate
    try {
        $bytes = $fresh.Export([Security.Cryptography.X509Certificates.X509ContentType]::Pfx, $password)
        $stream = [IO.File]::Open($path, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
        try { $stream.Write($bytes,0,$bytes.Length) } finally { $stream.Dispose() }
    } finally { $fresh.Dispose() }
}

function Find-GitHubCLI {
    $cmd = Get-Command gh.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { return $cmd.Source }
    $path = Join-Path $env:ProgramFiles 'GitHub CLI\gh.exe'
    if (Test-Path -LiteralPath $path) { return $path }
    if ((Read-Host 'Install GitHub CLI using WinGet? [Y/N]') -eq 'Y') {
        & winget.exe install --id GitHub.cli --exact --source winget | Out-Host
        if (Test-Path -LiteralPath $path) { return $path }
    }
    throw 'Install GitHub CLI from https://cli.github.com/ and run this again.'
}

function Invoke-OwnerSetup {
    Write-Host "One-time Android update setup for $repo" -ForegroundColor Cyan
    Write-Host 'This creates an encrypted backup on this PC and configures GitHub Actions.'
    $gh = Find-GitHubCLI
    $ErrorActionPreference = 'Continue'
    & $gh auth status --hostname github.com *> $null
    $ErrorActionPreference = 'Stop'
    if ($LASTEXITCODE -ne 0) {
        & $gh auth login --hostname github.com --web --git-protocol https
        if ($LASTEXITCODE -ne 0) { throw 'Sign in to GitHub CLI as jinxgg-io, then retry.' }
    }
    $owner = & $gh api user --jq '.login'
    if ($LASTEXITCODE -ne 0 -or $owner -cne 'jinxgg-io') { throw 'Use gh auth switch --user jinxgg-io and run again.' }
    $names = & $gh secret list --repo $repo --json name
    if ($LASTEXITCODE -ne 0) { throw 'Cannot check Actions secrets. No changes made.' }
    $variables = & $gh variable list --repo $repo --json 'name,value'
    if ($LASTEXITCODE -ne 0) { throw 'Cannot check the public signing fingerprint. No changes made.' }
    $existing = @($variables | ConvertFrom-Json | ForEach-Object { $_ } | Where-Object { $_.name -eq $pin })
    $hasKey = @($names | ConvertFrom-Json | ForEach-Object { $_ } | Where-Object { $_.name -eq $secret }).Count -gt 0
    if ($hasKey) {
        if ($existing.Count -ne 1) { throw 'Existing signing secret has no pin. Restore the original public fingerprint. Nothing overwritten.' }
        Write-Host 'Signing is already configured. Leaving the key untouched.'
    } else {
        $folder = Join-Path $env:LOCALAPPDATA 'MuadDib\Signing'
        [void][IO.Directory]::CreateDirectory($folder)
        $file = Join-Path $folder 'MuadDib.p12'
        if (!(Test-Path -LiteralPath $file)) {
            if ($existing.Count) { throw "Restore your original encrypted backup to $file before continuing." }
            $tags = & $gh api --paginate "repos/$repo/releases?per_page=100" --jq '.[].assets[].name'
            if ($LASTEXITCODE -ne 0) { throw 'Cannot check previous releases.' }
            if ($tags -contains 'Android-update.json') { throw "A signed release already exists. Restore the original key at $file." }
            $pw = Read-Host 'Choose a unique backup passphrase (at least 16 characters)' -AsSecureString
            if ($pw.Length -lt 16) { throw 'Please use at least 16 characters.' }
            $again = Read-Host 'Repeat your backup passphrase' -AsSecureString
            if ([Net.NetworkCredential]::new('', $pw).Password -cne [Net.NetworkCredential]::new('', $again).Password) { throw 'Passphrases differ. No key created.' }
            Write-NewBackup $file $pw
        } else {
            $pw = Read-Host "Unlock the existing backup at $file" -AsSecureString
        }
        $cert = Read-SigningBackup $file $pw
        if (!$cert.HasPrivateKey) { throw 'The backup does not contain a private key.' }
        $fingerprint = Get-Fingerprint $cert
        Write-Host "Keep a secure copy of $file and save its passphrase separately." -ForegroundColor Yellow
        if ($existing.Count) {
            if ($existing[0].value -cne $fingerprint) { throw 'Wrong key. Existing fingerprint unchanged.' }
        } else {
            & $gh variable set $pin --repo $repo --body $fingerprint
            if ($LASTEXITCODE -ne 0) { throw 'Could not pin the certificate. Keep the backup and retry.' }
        }
        Export-ForActions $cert | & $gh secret set $secret --repo $repo
        if ($LASTEXITCODE -ne 0) { throw 'Could not set the signing secret. Keep the backup and retry.' }
        $cert.Dispose()
        Write-Host 'GitHub signing is configured.' -ForegroundColor Green
    }
    $tags = & $gh api --paginate "repos/$repo/releases?per_page=100" --jq '.[].assets[].name'
    if ($LASTEXITCODE -ne 0) { throw 'Cannot check releases. Check the Actions page before retrying.' }
    if ($tags -notcontains 'Android-update.json') {
        & $gh workflow run check.yml --repo $repo --ref main -f publish=true
        if ($LASTEXITCODE -ne 0) { throw 'Signing is configured. Retry this script to start the first release.' }
        Write-Host 'Release checks started. Wait for the new release before deploying.'
    }
    Write-Host "https://github.com/$repo/releases"
}

try {
    if ($test) {
        $store = Join-Path ([IO.Path]::GetTempPath()) ('disposable-' + [guid]::NewGuid().ToString('N') + '.p12')
        $pw = ConvertTo-SecureString ([guid]::NewGuid().ToString()) -AsPlainText -Force
        Write-NewBackup $store $pw
        $cert = Read-SigningBackup $store $pw
        $data = (Export-ForActions $cert).Split(':')
        $roundtrip = [Security.Cryptography.X509Certificates.X509Certificate2]::new(
            [Convert]::FromBase64String($data[0]), $data[1],
            [Security.Cryptography.X509Certificates.X509KeyStorageFlags]::EphemeralKeySet)
        if (!$roundtrip.HasPrivateKey -or (Get-Fingerprint $cert) -cne (Get-Fingerprint $roundtrip)) { throw 'Signing key mismatch' }
        $roundtrip.Dispose()
        Write-Host 'Disposable signing key and backup verified. No GitHub changes made.'
    } else { Invoke-OwnerSetup }
} catch {
    Write-Host $_.Exception.Message -ForegroundColor Yellow
    exit 1
} finally {
    if ($cert) { $cert.Dispose() }
    if ($store -and (Test-Path -LiteralPath $store)) { Remove-Item -LiteralPath $store -Force }
}
exit 0
