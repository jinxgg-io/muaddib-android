import importlib.util
import pathlib

spec = importlib.util.spec_from_file_location('updates', pathlib.Path(__file__).with_name('check-update.py'))
updates = importlib.util.module_from_spec(spec)
spec.loader.exec_module(updates)
first = dict(applicationId=updates.PACKAGE, signerSha256="a"*64, versionCode=5)
second = dict(first, versionCode=6)
updates.validate(first, [])
updates.validate(second, [first])
for bad in (first, dict(second, versionCode=4), dict(second, signerSha256="b"*64),
            dict(second, applicationId="io.jinxgg.study.preview.v6")):
    try:
        updates.validate(bad, [first])
    except ValueError:
        continue
    raise AssertionError("Incompatible Android update accepted")
print("Version and signing identity regression checks passed")
