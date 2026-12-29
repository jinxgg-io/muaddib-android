#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
sdk="$ANDROID_HOME/build-tools/34.0.0"
apk=app/build/outputs/apk/preview/app-preview.apk
"$sdk/apksigner" verify --verbose "$apk"
badging=$("$sdk/aapt" dump badging "$apk")
version=$(sed -n "s/^package: .*versionName='\([^']*\)'.*/\1/p" <<< "$badging")
code=$(sed -n "s/^package: .*versionCode='\([^']*\)'.*/\1/p" <<< "$badging")
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ && $code =~ ^[0-9]+$ ]]
grep -Fq "name='io.jinxgg.study.preview.v$code'" <<< "$badging"
grep -Fq "uses-permission: name='android.permission.RECORD_AUDIO'" <<< "$badging"
grep -Fq '.microphone(purposeString:' apple/MuadDib.swiftpm/Package.swift
if unzip -Z1 "$apk" | grep -Ei '\.(mp3|m4a)$'; then exit 1; fi
if grep -q '^application-debuggable' <<< "$badging"; then exit 1; fi
grep -Fq "displayVersion: \"$version\"" apple/MuadDib.swiftpm/Package.swift
grep -Fq "bundleVersion: \"$code\"" apple/MuadDib.swiftpm/Package.swift
for asset in course.json SandsDisplay.ttf; do
  unzip -p "$apk" "assets/$asset" | cmp - "apple/MuadDib.swiftpm/Resources/$asset"
done
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
cp "$apk" "$out/MuadDib-$version.apk"
(cd apple && zip -qr "$out/MuadDib-iPad-$version.zip" MuadDib.swiftpm/Resources MuadDib.swiftpm/*.swift)
python3 - "$out" "$version" <<'PY'
from pathlib import Path
import sys, zipfile

out, version = Path(sys.argv[1]), sys.argv[2]
deploy = 'Deploy-MuadDib.cmd'
bundles = {'Windows': ['Setup-MuadDib.cmd', deploy], 'USB-Deploy': [deploy]}
for label, names in bundles.items():
    path = out / f'MuadDib-{label}-{version}.zip'
    with zipfile.ZipFile(path, 'w', compression=zipfile.ZIP_DEFLATED) as archive:
        for name in names:
            script = Path('tools/windows', name).read_text(encoding='utf-8')
            if not script.strip():
                raise SystemExit(f'Empty launcher: {name}')
            archive.writestr(name, script.replace('\n', '\r\n'))
PY
(
  cd "$out"
  zip -q -0 "MuadDib-Android-$version.zip" "MuadDib-$version.apk"
  sha256sum ./*.apk ./*.zip > SHA256SUMS
  sha256sum -c SHA256SUMS
)
mkdir -p build/previews
cp "$out"/* build/previews/
printf 'version=%s\n' "$version" >> "${GITHUB_OUTPUT:-/dev/stdout}"
