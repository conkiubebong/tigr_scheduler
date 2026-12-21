param(
    [string]$Daomai = "C:\Users\Admin\AppData\Local\Programs\Tigr\SelfHost\daomai.exe",
    [string]$Wire = "E:\github\tigr_wire",
    [string]$ModelCache = "E:\github\tigr_modelcache",
    [string]$Fixtures = "E:/github/TigrAI/contracts/v1/fixtures",
    [switch]$Arm
)
# Runs the tigr_scheduler tests: interpreter, native windows-x64, --strict native,
# and (with -Arm) android-arm64/armv7 build-only checks.
$ErrorActionPreference = "Continue"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
New-Item -ItemType Directory -Force (Join-Path $root "out") | Out-Null
$p = @("--path", ".", "--path", "tests", "--path", $Wire, "--path", $ModelCache, "--path", (Join-Path $ModelCache "module"))
$fail = 0

function Invoke-Step([string]$label, [scriptblock]$body) {
    & $body
    if ($LASTEXITCODE -ne 0) { Write-Output "FAILED: $label (exit $LASTEXITCODE)"; $script:fail = 1 }
}

Invoke-Step "run test_scheduler" { & $Daomai run @p tests/test_scheduler.tg }
Invoke-Step "run test_wire_integration" { & $Daomai run @p tests/test_wire_integration.tg $Fixtures }
Invoke-Step "build test_scheduler" { & $Daomai build @p tests/test_scheduler.tg --no-cache -o out/test_scheduler.exe --target windows-x64 }
Invoke-Step "native test_scheduler" { & .\out\test_scheduler.exe }
Invoke-Step "build strict test_scheduler" { & $Daomai build @p tests/test_scheduler.tg --strict --no-cache -o out/test_scheduler_strict.exe --target windows-x64 }
Invoke-Step "native strict test_scheduler" { & .\out\test_scheduler_strict.exe }
Invoke-Step "build test_wire_integration" { & $Daomai build @p tests/test_wire_integration.tg --no-cache -o out/test_wire_integration.exe --target windows-x64 }
Invoke-Step "native test_wire_integration" { & .\out\test_wire_integration.exe $Fixtures }
if ($Arm) {
    foreach ($t in @("android-arm64", "android-armv7")) {
        Invoke-Step "build-only strict $t" { & $Daomai build @p tests/test_scheduler.tg --strict --no-cache -o "out/test_scheduler-$t" --target $t }
    }
    Invoke-Step "build-only android-arm64 wire" { & $Daomai build @p tests/test_wire_integration.tg --no-cache -o out/test_wire_integration-android-arm64 --target android-arm64 }
}
if ($fail -eq 0) { Write-Output "ALL PASSED" } else { Write-Output "SOME STEPS FAILED" }
exit $fail
