#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
sdk="$ANDROID_HOME/build-tools/34.0.0"
apk=${1:?Pass the verified signed APK}
expected=${2:?Pass the pinned signer SHA-256}
[[ $expected =~ ^[0-9a-f]{64}$ ]]
cert=$("$sdk/apksigner" verify --print-certs "$apk" | sed -n 's/^Signer #[0-9]* certificate SHA-256 digest: //p')
[[ $cert == "$expected" ]] || { echo "Wrong Android signing key" >&2; exit 1; }
"$sdk/apksigner" verify --verbose "$apk"
badging=$("$sdk/aapt" dump badging "$apk")
version=$(sed -n "s/^package: .*versionName='\([^']*\)'.*/\1/p" <<< "$badging")
code=$(sed -n "s/^package: .*versionCode='\([^']*\)'.*/\1/p" <<< "$badging")
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ && $code =~ ^[0-9]+$ ]]
[[ $code -ge 5 ]]
grep -Fq "package: name='io.jinxgg.muaddib'" <<< "$badging"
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
printf '{"applicationId":"io.jinxgg.muaddib","versionCode":%s,"versionName":"%s","signerSha256":"%s"}\n' \
  "$code" "$version" "$cert" > "$out/Android-update.json"
(cd apple && zip -qr "$out/MuadDib-iPad-$version.zip" MuadDib.swiftpm/Resources MuadDib.swiftpm/*.swift)
python3 - "$out" "$version" <<'PY'
from pathlib import Path
import sys, zipfile, json
sys.path.insert(0, "tools")
from book_review import catalogue

out, version = Path(sys.argv[1]), sys.argv[2]
with zipfile.ZipFile(out / f'MuadDib-Book-Review-{version}.zip', 'w', compression=zipfile.ZIP_DEFLATED) as kit:
    kit.write('tools/book_review.py', 'book_review.py')
    kit.writestr('book_terms.json', json.dumps(catalogue(), ensure_ascii=False))
    for launcher in ('Review-Books.cmd', 'Review-Kindle.cmd'):
        kit.writestr(launcher, (Path('tools/windows') / launcher).read_text().replace('\n', '\r\n'))
    kit.write('docs/book-review.md', 'Readme.md')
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
  sha256sum ./*.apk ./*.zip ./Android-update.json > SHA256SUMS
  sha256sum -c SHA256SUMS
)
dest=${PREVIEW_DIR:-build/previews/$version}
mkdir -p "$dest"
[[ -z "$(ls -A "$dest")" ]] || { echo "Use an empty package directory" >&2; exit 1; }
cp "$out"/* "$dest/"
printf 'version=%s\n' "$version" >> "${GITHUB_OUTPUT:-/dev/stdout}"
