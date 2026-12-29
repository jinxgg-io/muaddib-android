#!/usr/bin/env bash
# Disposable runner only. Neither the fixture nor the test signing key is published.
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $(adb shell getprop ro.kernel.qemu | tr -d '\r') == 1 || $(adb shell getprop ro.boot.qemu | tr -d '\r') == 1 ]] || { echo "Use a fresh Android emulator" >&2; exit 1; }
pkg=io.jinxgg.muaddib
if adb shell pm path "$pkg" | grep -q '^package:'; then echo "Use a fresh emulator" >&2; exit 1; fi
sdk="$ANDROID_HOME/build-tools/34.0.0"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
umask 077
export P12_PASS=$(openssl rand -base64 36)
keytool -genkeypair -keystore "$work/test.p12" -storetype PKCS12 -storepass:env P12_PASS \
  -alias rehearsal -dname 'CN=Disposable emulator' -validity 10 -keyalg RSA -keysize 2048
export SIGNER_SHA256=$(keytool -exportcert -alias rehearsal -keystore "$work/test.p12" -storepass:env P12_PASS | sha256sum | cut -d' ' -f1)
function sign_fixture() {
  ANDROID_SIGNING="$(base64 -w0 "$work/test.p12"):$P12_PASS" bash tools/sign-android.sh "$1" "$work/$2.apk"
}
sign_fixture app/build/outputs/apk/debug/app-debug.apk before
sign_fixture app/build/outputs/apk/androidTest/debug/app-debug-androidTest.apk tests
sign_fixture build/candidate/unsigned.apk after
PREVIEW_DIR="$work/bundles" bash tools/package-preview.sh "$work/after.apk" "$SIGNER_SHA256"
for bundle in Windows USB-Deploy; do
  unzip -p "$work/bundles/MuadDib-$bundle-"*.zip Deploy-MuadDib.cmd | cmp - tools/windows/Deploy-MuadDib.cmd
done
function phase() {
  adb shell am instrument -w -e class io.jinxgg.study.UpgradeTest -e upgradePhase "$1" \
    "$pkg.test/androidx.test.runner.AndroidJUnitRunner" | tee "$work/$1.txt"
  grep -Fq 'OK (1 test)' "$work/$1.txt"
}
adb install -t "$work/before.apk"
adb install -t "$work/tests.apk"
phase seed
adb install -r "$work/after.apk" | tee "$work/update.txt"
grep -q Success "$work/update.txt"
phase verify
echo 'The replacement preserved the lesson, scheduled review, bookmark and offline fixture.'
