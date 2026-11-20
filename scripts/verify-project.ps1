# MSME ERP 2 - Automated Verification Script
# Validates Flutter frontend (analyze + test) and Backend syntax

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "   MSME ERP 2 - Project Verification" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan

$root = $PSScriptRoot | Split-Path -Parent
$failed = $false

# 1. Backend Syntax Check
Write-Host "`n[1/3] Checking Backend Syntax..." -ForegroundColor Yellow
$backendDir = Join-Path $root "backend"
$backendCheck = "
const fs = require('fs');
const path = require('path');
const vm = require('vm');
let count = 0, errors = 0;
function check(dir) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) check(full);
    else if (entry.name.endsWith('.js')) {
      count++;
      try { new vm.Script(fs.readFileSync(full, 'utf8'), { filename: full }); }
      catch (e) { console.error('Syntax error in ' + full + ':', e.message); errors++; }
    }
  }
}
check(path.resolve('src'));
console.log('Checked ' + count + ' backend JS files. Syntax errors: ' + errors);
if (errors > 0) process.exit(1);
"
Push-Location $backendDir
try {
    node -e $backendCheck
    if ($LASTEXITCODE -ne 0) { $failed = $true }
} finally {
    Pop-Location
}

# 2. Frontend Analysis
Write-Host "`n[2/3] Running Flutter Analyze..." -ForegroundColor Yellow
$frontendDir = Join-Path $root "frontend"
Push-Location $frontendDir
try {
    flutter analyze
    if ($LASTEXITCODE -ne 0) { $failed = $true }
} finally {
    Pop-Location
}

# 3. Frontend Unit & Widget Tests
Write-Host "`n[3/3] Running Flutter Tests..." -ForegroundColor Yellow
Push-Location $frontendDir
try {
    flutter test
    if ($LASTEXITCODE -ne 0) { $failed = $true }
} finally {
    Pop-Location
}

Write-Host "`n==========================================" -ForegroundColor Cyan
if ($failed) {
    Write-Host "❌ Verification FAILED. Please review the errors above." -ForegroundColor Red
    exit 1
} else {
    Write-Host "✅ All verifications PASSED! Project is healthy." -ForegroundColor Green
    exit 0
}
