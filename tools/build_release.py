#!/usr/bin/env python3
"""Build the release zip: dist/MnM-Companion-<version>-Setup.zip, and print its SHA-256.

The version comes from APP_VERSION in app/companion.html and must match $Version in
installer/Install.ps1. Put the printed "SHA256: ..." line in the GitHub release notes:
the app's one-click updater checks the download against it.
"""
import hashlib, pathlib, re, sys, zipfile

root = pathlib.Path(__file__).resolve().parent.parent
html = (root / 'app' / 'companion.html').read_text(encoding='utf-8')
ver = re.search(r"const APP_VERSION = '([\d.]+)'", html).group(1)
inst = (root / 'installer' / 'Install.ps1').read_text(encoding='utf-8')
iver = re.search(r"\$Version = '([\d.]+)'", inst).group(1)
if ver != iver:
    sys.exit(f'Version mismatch: companion.html says {ver}, Install.ps1 says {iver}')

top = f'MnM Companion {ver}'
out = root / 'dist' / f'MnM-Companion-{ver}-Setup.zip'
out.parent.mkdir(exist_ok=True)
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    for f in sorted((root / 'app').iterdir()):
        z.write(f, f'{top}/app/{f.name}')
    for name in ['Install.ps1', 'Uninstall.ps1', 'Setup.cmd', 'README.txt']:
        z.write(root / 'installer' / name, f'{top}/{name}')
sha = hashlib.sha256(out.read_bytes()).hexdigest()
print(out)
print(f'SHA256: {sha}')
