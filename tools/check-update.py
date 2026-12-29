"""Check the new manifest against the history of public Android downloads."""
import json
import pathlib
import re
import sys
import urllib.request

REPO = "jinxgg-io/muaddib-android"
PACKAGE = "io.jinxgg.muaddib"
LEGACY = {"v0.1.0", "v0.1.1", "v0.1.2", "v0.2.0"}


def validate(current, history):
    if (current["applicationId"] != PACKAGE or type(current["versionCode"]) is not int
            or current["versionCode"] < 5 or not re.fullmatch("[a-f0-9]{64}", current["signerSha256"])):
        raise ValueError("Invalid Android update identity")
    for previous in history:
        if previous["applicationId"] != PACKAGE or previous["signerSha256"] != current["signerSha256"]:
            raise ValueError("Previous Android identity does not match. Restore the original key.")
        if current["versionCode"] <= previous["versionCode"]:
            raise ValueError("Increase versionCode before publishing an Android update.")


def previous_manifests(releases):
    for release in releases:
        tag = release["tag_name"]
        if release["draft"] or tag in LEGACY:
            continue
        names = {asset["name"] for asset in release["assets"]}
        if not any(name.endswith(".apk") for name in names):
            continue
        if not re.fullmatch(r"v\d+\.\d+\.\d+", tag) or "Android-update.json" not in names:
            raise ValueError("Cannot verify a previous Android release")
        url = f"https://github.com/{REPO}/releases/download/{tag}/Android-update.json"
        with urllib.request.urlopen(url, timeout=30) as response:
            yield json.loads(response.read(4096))


if __name__ == "__main__":
    current = json.loads(pathlib.Path(sys.argv[1]).read_text())
    pages = json.load(sys.stdin)
    releases = [entry for page in pages for entry in page]
    validate(current, previous_manifests(releases))
    print("Release identity and versionCode checked")
