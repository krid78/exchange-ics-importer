# Changelog

All notable changes are documented here. Versions follow
[Semantic Versioning](https://semver.org/); 0.x releases are pre-releases.

## [0.1.0] - 2026-11-28

First standalone release, extracted from `krid78/exchange-mirror`
(branch `codex/ics-outlook-importer`, commit `e735f5e`).

### Added
- Own repository, version (`--version`, runtime report, HTTP User-Agent),
  changelog and GitHub release workflow with a portable win-amd64 ZIP,
  a source ZIP and SHA-256 checksums.

### Changed
- `build-importer.bat` → `build.bat`, `requirements-importer*.txt` →
  `requirements.txt` / `requirements-build.txt`.
- No Exchange Mirror module is imported any more; the category helper is local
  to `ics_outlook.py`. Mirror interoperability in the Outlook acceptance test is
  opt-in via `--mirror-checkout`.

### Unchanged on purpose
- Profile and lock location `%APPDATA%\Exchange Mirror\ics-importer\`,
  profile UUIDs, event identity encoding and Outlook ownership markers, so
  existing imports continue without duplicates.

### Known limitations
- Exchange server free/busy publication for other users, Outlook-client restart
  and a clean machine without Python are not yet verified.
