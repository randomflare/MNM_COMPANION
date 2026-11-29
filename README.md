# MnM Companion

A second-monitor dashboard for **Monsters & Memories**: damage meter, spell, mez and charm timers, named respawn timers, loot values, XP rate and kills to level, live auctions with watch lists, and alerts with sound and voice.

It only reads files the game writes and what's on your screen (Windows' built-in text recognition). It never touches the game.

## Download

Get the newest **MnM-Companion-x.y.z-Setup.zip** from [Releases](../../releases/latest).

1. Unzip it (right-click › Extract All).
2. Double-click **Setup.cmd**. Windows may say "Windows protected your PC": click **More info › Run anyway** (the app isn't signed).
3. Open **MnM Companion** from the Start menu or desktop.

After that it updates itself: when a new version is out, the dashboard shows an **Update now** button.

Needs Windows 10 or 11 and Microsoft Edge. Installs for your user only, no administrator rights. The full setup guide is in `installer/README.txt` (also included in the download).

## What's in here

| Folder | What it is |
|---|---|
| `app/` | The app: `companion.html` (the dashboard), `server.ps1` (the local helper on `localhost:8765` that reads game files and the screen), `icon.ico` |
| `installer/` | `Setup.cmd`, `Install.ps1`, `Uninstall.ps1`, `README.txt` |
| `tools/build_release.py` | Builds the release zip and prints the SHA-256 for the release notes |

## Releasing a new version

1. Bump `APP_VERSION` in `app/companion.html` and `$Version` in `installer/Install.ps1`; add a `CHANGELOG.md` entry.
2. `python3 tools/build_release.py`
3. Create a GitHub release tagged `vX.Y.Z`, paste the changelog entry plus the printed `SHA256: …` line, attach the zip.

## Credits

Spell data: monstersandmemories.wiki. Item data and icons: [Worth the Camp](https://worththecamp.com) (item data CC BY-SA 4.0 from the community wiki; icons are game art © Niche Worlds Cult). Item cards: [mnmdrops.com](https://mnmdrops.com). Auctions: hiney.fun (Tilustra) and [mnm-db.com](https://mnm-db.com) / LiveMNM (Trem). Vendor prices: [Boisteroux/mnm-tools](https://github.com/Boisteroux/mnm-tools) (MIT). DPS benchmarks and combat log format: Worth the Camp.

Fan-made; not affiliated with or endorsed by Niche Worlds Cult.
