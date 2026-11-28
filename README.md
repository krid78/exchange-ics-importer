# exchange-ics-importer

A manually started Windows tool that synchronizes **one public HTTPS ICS feed**
into **one explicitly selected calendar in classic Outlook for Windows**.

- The feed wins. When an event changes in the feed, the imported appointment is
  updated. Local edits to imported fields can be overwritten on the next run.
  Nothing is written back to the feed.
- Imported items are ordinary appointments. They are always **Busy** and never
  carry invitations, tentative responses or reminders.
- Nothing happens without a preview. Every run shows creates, updates, conflicts
  and pending removals first, and only changes the calendar after you confirm.
- Every imported item carries hidden ownership markers. The importer never
  changes or deletes appointments it did not create.
- It runs without administrator rights and has no autostart or background
  service.

> **Status: pre-release (0.x).** Real-calendar imports work and have been
> accepted by the author. Not yet verified: whether Exchange publishes the
> imported Busy time in free/busy for *other* users, behaviour after an Outlook
> restart, and a clean Windows machine without Python. See
> [Known limitations](#known-limitations).

## Download

Each [release](https://github.com/krid78/exchange-ics-importer/releases) provides:

| Asset | Content |
| --- | --- |
| `exchange-ics-importer-<version>-win-amd64.zip` | Portable 64-bit build. Python is not required. |
| `exchange-ics-importer-<version>-source.zip` | The Python sources of this release |
| `SHA256SUMS.txt` | SHA-256 checksums of both archives |

Check the download before extracting it:

```powershell
Get-FileHash .\exchange-ics-importer-0.1.0-win-amd64.zip -Algorithm SHA256
```

Extract the **whole folder**. `ics-importer.exe` needs the `_internal` folder
next to it.

## First import

1. Start classic Outlook with the destination account connected.
2. Start `ics-importer.exe`. Starting it does not run a preview or a
   synchronization.
3. Enter a profile name and the feed's HTTPS URL. Example:
   `https://example.invalid/calendar.ics`; replace it with your actual feed.
4. Choose the destination calendar explicitly. If Outlook's folder dialog opens
   behind the importer, use **Alt+Tab**. For account-level Exchange free/busy,
   prefer that account's default calendar.
5. Set **From**, **Until** and the timezone for floating times, usually
   `Europe/Berlin`. From is inclusive and Until is exclusive: `2026-10-01` to
   `2026-11-01` covers October.
6. Leave **Source includes all events in this period — allow removal of missing
   imports** unchecked unless the feed really contains every event of that
   period. Additions and updates still work without it.
7. Choose **Build preview**. A preview changes nothing. The line below the
   buttons tells you the next step, or why synchronizing is not possible yet.
8. Choose **Synchronize N changes…**, review the summary and confirm. A new or
   edited profile is saved first, before any appointment changes. Each row
   updates once its change has been verified in Outlook. **Cancel run** stops
   between operations.

**Save profile** stores a profile without synchronizing. Renaming a profile
keeps the current preview. Changing the feed, calendar, period or timezone
requires a new preview.

## Later runs

Select the same saved profile, build a fresh preview and confirm.

Profiles are stored in `%APPDATA%\Exchange Mirror\ics-importer\profiles.json`.
The folder name comes from this tool's origin in Exchange Mirror (see
[Origin](#origin)). It is kept on purpose, so existing profiles, import
identities and run locks keep working.

Back up `profiles.json` privately. It contains the feed URL, which may include
an access token, the destination IDs and the stable profile UUIDs.
`--profiles PATH` selects a different file.

- **Do not recreate an existing mapping with New profile.** A new UUID owns a
  separate set of imports and creates duplicates.
- **Token refresh:** for the same feed, edit the URL in the existing profile.
- **Changed destination:** imports in the previous calendar are not moved or
  cleaned up.
- **Existing appointments:** appointments created manually or by other tools are
  never adopted or deduplicated, even when subject and time match.

## Removals and errors

The importer deletes only items this profile owns in the selected calendar, and
only after you confirm the run. An item is removed in two cases:

- The feed explicitly cancels it.
- It is missing from a feed that you marked as complete, and both its original
  slot and its current start lie inside the selected range.

Empty feeds and unusually large deletions need an extra confirmation.

| Result | Next action |
| --- | --- |
| Feed/Outlook read error, invalid feed or marker | Nothing is applied. Check the feed and the calendar, then build a fresh preview. |
| `inventory_changed` | The calendar changed while it was being read. Finish edits in Outlook and preview again. |
| Feed or calendar changed since the preview | Review the refreshed preview and confirm again. |
| Save/Delete error | Changes verified earlier remain. Preview again with the **same profile** before retrying. |
| Another run is using this target | Wait for it to finish. Do not delete lock files to bypass a live lock. |
| Profile cannot be loaded | Saving is disabled to protect the file. Restore a known-good backup. |

## Running from source

Requires Windows, classic Outlook and Python 3.12 (64-bit).

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe .\ics_importer.py
```

## Building

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements-build.txt
.\build.bat
```

The build writes `dist\ics-importer\ics-importer.exe`. Distribute the entire
`dist\ics-importer` folder.

Offline self-test of a build: it uses no network, no Outlook and no user
profiles. Exit code 0 means the check passed.

```powershell
.\dist\ics-importer\ics-importer.exe --check-runtime .\runtime-report.json
```

## Known limitations

- Supports classic Outlook for Windows only. "New Outlook" has no COM automation.
- **Busy=2 in Outlook is not proof of free/busy for others.** The importer
  stores imported items as Busy. Whether Exchange publishes that time to other
  users' Scheduling Assistant depends on the account and the chosen calendar.
  This has not been verified yet.
- Outlook-client restart during or between runs, and a clean machine without
  Python, are not yet formally validated.
- The portable build is not code-signed. Windows SmartScreen may warn on first
  start.

## Migrating from the Exchange Mirror branch

Earlier builds came from the `codex/ics-outlook-importer` branch of
[krid78/exchange-mirror](https://github.com/krid78/exchange-mirror). This
release uses the same profile file, the same profile UUIDs, the same
appointment markers (`IcsImportProfileId`, `IcsImportIdentity`,
`IcsImportEventKey`, `IcsImportSchemaVersion`) and the same lock folder. To
switch, close the old build and start this one. Existing imports are recognized
and not duplicated. To go back, close this build and start the old one; it uses
the same profile file.

## Origin

This tool was developed as an add-on in a fork of
[Exchange Mirror](https://github.com/markusbegerow/exchange-mirror) and was
extracted into this repository on 2026-11-28. Source: `krid78/exchange-mirror`,
branch `codex/ics-outlook-importer`, commit `e735f5e`. No Exchange Mirror
application code is included.

## Development

Development, tests and documentation live on the
[`dev` branch](https://github.com/krid78/exchange-ics-importer/tree/dev). There
you also find the
[technical reference](https://github.com/krid78/exchange-ics-importer/blob/dev/docs/ics-importer.md)
and the [contribution guide](https://github.com/krid78/exchange-ics-importer/blob/dev/CONTRIBUTING.md).
`main` only holds the sources of the current release. Please base pull requests
on `dev`.

**Privacy:** never post feed URLs, tokens, profile files or real calendar
content in issues.

## License

GNU General Public License v3.0. See [LICENSE](LICENSE).

```
exchange-ics-importer
Copyright (C) 2026  Daniel Kriesten
```
