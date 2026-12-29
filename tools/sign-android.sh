#!/usr/bin/env bash
# No Gradle tasks, network, or GitHub credentials in this step.
set -euo pipefail
umask 077
: "${ANDROID_SIGNING:?Set the MUADDIB_ANDROID_SIGNING Actions secret first}"
: "${SIGNER_SHA256:?Missing pinned public certificate fingerprint}"
[[ $SIGNER_SHA256 =~ ^[0-9a-f]{64}$ ]] || exit 1
unsigned=${1:?Unsigned APK}
output=${2:?New APK path}
[[ -s $unsigned && ! -e $output ]] || exit 1
sdk="$ANDROID_HOME/build-tools/34.0.0"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
ANDROID_SIGNING=${ANDROID_SIGNING%$'\n'}
ANDROID_SIGNING=${ANDROID_SIGNING%$'\r'}
[[ $ANDROID_SIGNING == *:* ]] || exit 1
encoded=${ANDROID_SIGNING%%:*}
export P12_PASS=${ANDROID_SIGNING#*:}
unset ANDROID_SIGNING
[[ $P12_PASS =~ ^[a-zA-Z0-9+/=]{32,100}$ ]] || exit 1
printf '%s' "$encoded" | base64 --decode > "$work/release.p12"
unset encoded
"$sdk/apksigner" sign --ks "$work/release.p12" --ks-type PKCS12 --ks-pass env:P12_PASS \
  --key-pass env:P12_PASS --out "$work/signed.apk" "$unsigned"
unset P12_PASS
digest=$("$sdk/apksigner" verify --print-certs "$work/signed.apk" | sed -n 's/^Signer #[0-9]* certificate SHA-256 digest: //p')
[[ $digest == "$SIGNER_SHA256" ]] || { echo "Signing certificate changed. Refusing to publish." >&2; exit 1; }
mv "$work/signed.apk" "$output"
