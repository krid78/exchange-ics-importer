<#
.SYNOPSIS
    Publishes the current `dev` state to the lean `main` branch and tags a release.

.DESCRIPTION
    Copies exactly the files listed in release-manifest.txt from the `dev` commit
    into a new commit on `main` (without checking out `main`), then creates an
    annotated tag v<version>. Nothing is pushed; the script prints the push
    command. Pushing the tag triggers .github/workflows/release.yml.

    Preconditions: on `dev`, clean working tree, version in ics_version.py has a
    CHANGELOG section, tag does not exist yet, offline tests pass.

.EXAMPLE
    .\tools\publish-main.ps1
    .\tools\publish-main.ps1 -SkipTests   # only when tests just ran in CI
#>
[CmdletBinding()]
param(
    [switch]$SkipTests
)
$ErrorActionPreference = "Stop"
Set-Location (Split-Path $PSScriptRoot -Parent)

function Invoke-Git {
    $output = & git @args
    if ($LASTEXITCODE -ne 0) { throw "git $($args -join ' ') failed" }
    return $output
}

if ((Invoke-Git rev-parse --abbrev-ref HEAD) -ne "dev") { throw "Run this from the dev branch." }
if (Invoke-Git status --porcelain) { throw "Working tree is not clean." }

$python = ".venv\Scripts\python.exe"
if (-not (Test-Path $python)) { throw "Create .venv and install requirements-build.txt first." }
$version = (& $python -c "from ics_version import __version__; print(__version__)").Trim()
$tag = "v$version"
if (-not (Select-String -Path CHANGELOG.md -Pattern "^## \[$([regex]::Escape($version))\]" -Quiet)) {
    throw "CHANGELOG.md has no section for $version."
}
& git rev-parse -q --verify "refs/tags/$tag" *> $null
if ($LASTEXITCODE -eq 0) { throw "Tag $tag already exists; bump ics_version.py first." }

if (-not $SkipTests) {
    & $python -m unittest discover -s tests/ics_importer -p "test_*.py" -q
    if ($LASTEXITCODE -ne 0) { throw "Tests failed; nothing published." }
}

$devCommit = Invoke-Git rev-parse HEAD
$paths = Get-Content release-manifest.txt | ForEach-Object { $_.Trim() } |
    Where-Object { $_ -and -not $_.StartsWith("#") }

# Build the lean tree in a temporary index from the exact dev blobs.
$index = Join-Path ([IO.Path]::GetTempPath()) "publish-main-$PID.index"
$env:GIT_INDEX_FILE = $index
try {
    Invoke-Git read-tree --empty | Out-Null
    foreach ($path in $paths) {
        $entry = Invoke-Git ls-tree --format="%(objectmode),%(objectname)" $devCommit -- $path
        if (-not $entry -or @($entry).Count -ne 1 -or $entry -notmatch "^100(644|755),[0-9a-f]{40}$") {
            throw "Manifest path is not a single file on dev: $path"
        }
        Invoke-Git update-index --add --cacheinfo "$entry,$path" | Out-Null
    }
    $tree = Invoke-Git write-tree
    $count = @(Invoke-Git ls-tree -r --name-only $tree).Count
    if ($count -ne $paths.Count) { throw "Lean tree has $count files, manifest lists $($paths.Count)." }
} finally {
    Remove-Item Env:GIT_INDEX_FILE
    Remove-Item $index -ErrorAction SilentlyContinue
}

$parent = & git rev-parse -q --verify refs/heads/main
$message = "Release $tag`n`nPublished from dev commit $devCommit."
if ($parent) {
    $commit = $message | git commit-tree $tree -p $parent
} else {
    $commit = $message | git commit-tree $tree
}
if ($LASTEXITCODE -ne 0) { throw "commit-tree failed" }
if ($parent) {
    Invoke-Git update-ref refs/heads/main $commit $parent | Out-Null
} else {
    Invoke-Git update-ref refs/heads/main $commit | Out-Null
}
Invoke-Git tag -a $tag -m "exchange-ics-importer $version (dev $devCommit)" $commit | Out-Null

Write-Host "main -> $commit ($tag), from dev $devCommit"
Write-Host "Files on main:"
Invoke-Git ls-tree -r --name-only main | ForEach-Object { Write-Host "  $_" }
Write-Host ""
Write-Host "Review, then publish with:"
Write-Host "  git push origin dev main $tag"
