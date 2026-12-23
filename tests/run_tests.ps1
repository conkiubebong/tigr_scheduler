param(
    [string]$Daomai = "daomai",
    [string]$Wire = "",
    [string]$ModelCache = "",
    [string]$Fixtures = "",
    [switch]$Arm
)
# Runs the tigr_scheduler tests: interpreter, native windows-x64, --strict native
# with a leak gate, and (with -Arm) android-arm64/armv7 build-only checks.
# tigr_wire, tigr_modelcache and TigrAI (contract fixtures) are looked up beside
# this checkout unless given.
$ErrorActionPreference = "Continue"
$root = Split-Path -Parent $PSScriptRoot
$parent = Split-Path -Parent $root
if (-not $Wire) { $Wire = Join-Path $parent "tigr_wire" }
if (-not $ModelCache) { $ModelCache = Join-Path $parent "tigr_modelcache" }
if (-not $Fixtures) { $Fixtures = Join-Path $parent "TigrAI/contracts/v1/fixtures" }
Set-Location $root
New-Item -ItemType Directory -Force (Join-Path $root "out") | Out-Null
$p = @("--path", ".", "--path", "tests", "--path", $Wire, "--path", $ModelCache, "--path", (Join-Path $ModelCache "module"))
$fail = 0

function Invoke-Step([string]$label, [scriptblock]$body) {
    & $body
    if ($LASTEXITCODE -ne 0) { Write-Output "FAILED: $label (exit $LASTEXITCODE)"; $script:fail = 1 }
}

Invoke-Step "run test_scheduler" { & $Daomai run @p tests/test_scheduler.tg }
Invoke-Step "build test_scheduler" { & $Daomai build @p tests/test_scheduler.tg --no-cache -o out/test_scheduler.exe --target windows-x64 }
Invoke-Step "native test_scheduler" { & .\out\test_scheduler.exe }
Invoke-Step "build strict test_scheduler" { & $Daomai build @p tests/test_scheduler.tg --strict --mem-stats --no-cache -o out/test_scheduler_strict.exe --target windows-x64 }
# Leak gate: every allocation of the strict run must be released at exit.
$text = (cmd /c "out\test_scheduler_strict.exe 2>&1" | Out-String)
$code = $LASTEXITCODE
Write-Output $text.Trim()
if ($code -ne 0) { Write-Output "FAILED: native strict test_scheduler (exit $code)"; $fail = 1 }
if ($text -notmatch 'live=0 ') { Write-Output "FAILED: leak gate (live blocks at exit)"; $fail = 1 }

if (Test-Path $Fixtures) {
    Invoke-Step "run test_wire_integration" { & $Daomai run @p tests/test_wire_integration.tg $Fixtures }
    Invoke-Step "build test_wire_integration" { & $Daomai build @p tests/test_wire_integration.tg --no-cache -o out/test_wire_integration.exe --target windows-x64 }
    Invoke-Step "native test_wire_integration" { & .\out\test_wire_integration.exe $Fixtures }
} else {
    Write-Output "SKIPPED: test_wire_integration (no contract fixtures at $Fixtures)"
}
if ($Arm) {
    foreach ($t in @("android-arm64", "android-armv7")) {
        Invoke-Step "build-only strict $t" { & $Daomai build @p tests/test_scheduler.tg --strict --no-cache -o "out/test_scheduler-$t" --target $t }
    }
    Invoke-Step "build-only android-arm64 wire" { & $Daomai build @p tests/test_wire_integration.tg --no-cache -o out/test_wire_integration-android-arm64 --target android-arm64 }
}
if ($fail -eq 0) { Write-Output "ALL PASSED" } else { Write-Output "SOME STEPS FAILED" }
exit $fail
