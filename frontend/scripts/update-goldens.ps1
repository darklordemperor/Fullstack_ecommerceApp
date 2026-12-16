param(
    # Golden tests to run; the default is every one there is.
    [string[]]$Tests = @('test/tab_bar_golden_test.dart'),
    # Compare against the committed images instead of rewriting them.
    [switch]$Check,
    # Keep in step with flutter-version in .github/workflows/frontend.yml.
    [string]$FlutterVersion = '3.50.2'
)

# Golden images are made and compared on Linux, where CI runs: Windows and
# Linux anti-alias the test font's glyph edges differently, so images made on
# Windows fail on CI. This runs the golden tests with Flutter on Linux in a
# throwaway Docker container (Ubuntu 24.04, Flutter cached in the
# flutter-cache volume) against a copy of this working tree, and copies the
# new images back into test/goldens/. Look at them before committing.
#
#   powershell -ExecutionPolicy Bypass -File frontend/scripts/update-goldens.ps1
#   powershell -ExecutionPolicy Bypass -File frontend/scripts/update-goldens.ps1 -Check

# Continue, not Stop: Windows PowerShell 5.1 turns docker's progress output on
# stderr into terminating errors. Exit codes are checked explicitly.
$ErrorActionPreference = 'Continue'
$frontend = Split-Path -Parent $PSScriptRoot
$work = Join-Path ([System.IO.Path]::GetTempPath()) ("goldens-" + [guid]::NewGuid().ToString('N'))
$copy = Join-Path $work 'frontend'

try {
    # A copy, so the container's pub get and build output never touch the
    # Windows working tree (its .dart_tool would point at Linux paths).
    robocopy $frontend $copy /E /NFL /NDL /NJH /NJS /NP /XD .dart_tool build .gradle Pods ephemeral | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "Copying the frontend failed (robocopy $LASTEXITCODE)." }

    $mode = if ($Check) { '' } else { '--update-goldens' }
    $script = @"
set -e
apt-get update -qq >/dev/null && apt-get install -y -qq curl git xz-utils unzip ca-certificates >/dev/null
if [ ! -x /cache/flutter-$FlutterVersion/bin/flutter ]; then
  mkdir -p /cache/flutter-$FlutterVersion
  curl -sL https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_$FlutterVersion-stable.tar.xz | tar -xJ -C /cache/flutter-$FlutterVersion --strip-components=1
fi
git config --global --add safe.directory '*'
export PATH=/cache/flutter-$FlutterVersion/bin:`$PATH
cd /work/frontend
flutter pub get >/dev/null
flutter test $mode $($Tests -join ' ')
"@
    $scriptFile = Join-Path $work 'run.sh'
    [System.IO.File]::WriteAllText($scriptFile, $script.Replace("`r`n", "`n"))

    docker volume create flutter-cache | Out-Null
    docker run --rm -v flutter-cache:/cache -v "${work}:/work" ubuntu:24.04 bash /work/run.sh | Out-Host
    if ($LASTEXITCODE -ne 0) { throw "Golden tests failed on Linux ($LASTEXITCODE)." }

    if (-not $Check) {
        Copy-Item (Join-Path $copy 'test\goldens\*.png') (Join-Path $frontend 'test\goldens\') -Force
        Write-Host 'Updated test/goldens/ from Linux. Review the images before committing.'
    }
    else {
        Write-Host 'Golden tests pass on Linux.'
    }
}
finally {
    Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
}
