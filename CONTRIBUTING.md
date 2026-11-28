# Contributing and development

## Branch model

| Branch | Content | Who commits |
| --- | --- | --- |
| `dev` | Everything: application, tests, fixtures, docs, CI, release tooling | Development and pull requests |
| `main` | Lean: application sources, `build.bat`, requirements, README, changelog, license, release workflow | Only `tools/publish-main.ps1` |

`main` is **generated**, never edited by hand and never merged into `dev`.
Each commit on `main` is a release snapshot that names its source `dev` commit.
The exact file list is in [release-manifest.txt](release-manifest.txt).

Base pull requests on `dev`.

## Setup

Windows, classic Outlook (only for manual or acceptance runs), Python 3.12 x64:

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements-build.txt
```

## Tests

The offline suite needs no Outlook, network or real feed:

```powershell
.\.venv\Scripts\python.exe -m unittest discover -s tests/ics_importer -p "test_*.py" -q
```

CI (`.github/workflows/ci.yml`) runs the suite, builds the portable bundle and
runs `tests/ics_importer/check_frozen_runtime.py` on every push and pull request
to `dev`.

Opt-in checks, never part of automatic discovery:

- `tests/ics_importer/check_frozen_runtime.py`: runs the built EXE from a copied
  folder with spaces in its path, with Python removed from `PATH`.
- `tests/ics_importer/outlook_acceptance.py --run`: destructive real-Outlook
  test, limited to an empty calendar named `Exchange Mirror Importer Test`. See
  [ACCEPTANCE.md](tests/ics_importer/ACCEPTANCE.md). For the optional Exchange
  Mirror interoperability check, add `--mirror-checkout PATH\TO\exchange-mirror`.

Never commit real feed URLs, tokens, profile files, downloaded calendars or
mailbox, store or entry IDs. Fixtures must be synthetic.

## Releasing

1. On `dev`: set the version in `ics_version.py` and add a matching
   `## [x.y.z] - date` section to `CHANGELOG.md`. Commit.
2. Run `.\tools\publish-main.ps1`. It checks the preconditions, runs the tests,
   writes the next `main` commit from the manifest and creates the tag `vX.Y.Z`
   locally.
3. Review the commit (`git show --stat main`), then push:
   `git push origin dev main vX.Y.Z`.
4. The tag triggers `.github/workflows/release.yml` on GitHub (windows-latest,
   x64). It builds the bundle, runs the offline runtime self-test and publishes
   a release with these assets:
   - `exchange-ics-importer-X.Y.Z-win-amd64.zip`
   - `exchange-ics-importer-X.Y.Z-source.zip`
   - `SHA256SUMS.txt`

   Versions `0.x` and versions with a suffix (`-rc1`) are marked as pre-release.

## Compatibility rules

The following stay unchanged unless a release ships a deliberate, documented
migration:

- the profile and lock location `%APPDATA%\Exchange Mirror\ics-importer\`
- profile UUIDs
- the v1 event-identity encoding
- the Outlook markers `IcsImportProfileId`, `IcsImportIdentity`,
  `IcsImportEventKey` and `IcsImportSchemaVersion`

Changing any of them can create duplicate imports.

## Documentation

- [docs/ics-importer.md](docs/ics-importer.md): technical reference, organized
  by development step.
- [tests/ics_importer/](tests/ics_importer/): test notes and historical
  acceptance, build and release evidence. These records were created in
  exchange-mirror before the extraction.
- [docs/history/](docs/history/): archived planning documents from
  exchange-mirror.
