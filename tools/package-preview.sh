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
if grep -q '^application-debuggable' <<< "$badging"; then exit 1; fi
grep -Fq "displayVersion: \"$version\"" apple/MuadDib.swiftpm/Package.swift
grep -Fq "bundleVersion: \"$code\"" apple/MuadDib.swiftpm/Package.swift
unzip -p "$apk" assets/course.json | cmp - apple/MuadDib.swiftpm/Resources/course.json
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
cp "$apk" "$out/MuadDib-$version.apk"
(cd apple && zip -qr "$out/MuadDib-iPad-$version.zip" MuadDib.swiftpm/Resources MuadDib.swiftpm/*.swift)
python3 - "$out" "$version" <<'PY'
from pathlib import Path
import sys, zipfile
name = 'Setup-MuadDib.cmd'
with zipfile.ZipFile(Path(sys.argv[1]) / ('MuadDib-Windows-' + sys.argv[2] + '.zip'), 'w') as archive:
    archive.writestr(name, Path('tools/windows', name).read_text().replace('\n','\r\n'))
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
