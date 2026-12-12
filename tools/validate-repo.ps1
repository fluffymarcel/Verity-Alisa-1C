param([string]$Root = (Get-Location).Path)

$errors = New-Object System.Collections.Generic.List[string]
function Fail($m) { $errors.Add($m) }

# 1. Required documentation
foreach ($f in @('README.md','CHANGELOG.md','CONTRIBUTING.md','SECURITY.md','INSTALL.md','reports/PROJECT_STATE.md','docs/ROADMAP.md')) {
  if (-not (Test-Path (Join-Path $Root $f))) { Fail "Missing required file: $f" }
}

# 2. XML well-formedness for all project XML (excluding .git)
$xmlFiles = Get-ChildItem $Root -Recurse -File -Filter *.xml -ErrorAction SilentlyContinue |
  Where-Object { $_.FullName -notmatch '\\\.git\\' }
foreach ($f in $xmlFiles) {
  try { [xml](Get-Content $f.FullName -Raw -Encoding UTF8) | Out-Null }
  catch { Fail "Invalid XML: $($f.FullName.Replace($Root,''))" }
}

# Consider only files visible to Git (ignored local databases/logs are developer fixtures).
$visible = @(git -C $Root ls-files) + @(git -C $Root ls-files --others --exclude-standard)

# 3. Hygiene: no databases or locks among Git-visible files
foreach ($rel in $visible) {
  if ([System.IO.Path]::GetExtension($rel) -in @('.1CD','.1CL','.cfl','.lgf','.lck')) {
    Fail "Local 1C runtime file visible to Git: $rel"
  }
}

# 4. Secret pattern scan on text sources visible to Git
$texts = @()
foreach ($rel in $visible) {
  if ($rel -match '\.(md|bsl|xml|ps1|yml|yaml|jsonc)$' -and $rel -notmatch 'validate-repo.ps1') {
    $p = Join-Path $Root $rel
    if (Test-Path $p) { $texts += Get-Item $p }
  }
}
foreach ($f in $texts) {
  $hits = Select-String -Path $f.FullName -Pattern '(?i)(sk-[A-Za-z0-9]{24,}|ghp_[A-Za-z0-9]{24,}|api[_-]?key\s*[:=]\s*["'']?[A-Za-z0-9]{16,})' -ErrorAction SilentlyContinue
  foreach ($h in $hits) { Fail "Possible secret in $($f.FullName.Replace($Root,'')) line $($h.LineNumber)" }
}

# 5. Expression assets and manifest
$manifest = Join-Path $Root 'assets/verity_expressions/v0.2.0/MANIFEST.md'
if (-not (Test-Path $manifest)) { Fail 'Expression asset manifest missing' }
$hashes = @{}
foreach ($name in @('Idle','Happy','Smug','Confused','Suspicious','Offended','EvilGrin','Wholesome','Sleepy','Chaos','Genius','Shocked')) {
  $p = Join-Path $Root "src/1c/CommonPictures/VerityExpression$name/Ext/Picture/Picture.png"
  if (-not (Test-Path $p)) { Fail "Missing expression asset: $name"; continue }
  $h = (Get-FileHash $p -Algorithm SHA256).Hash
  if ($hashes.ContainsKey($h)) { Fail "Duplicate expression image: $name" }
  $hashes[$h] = $name
}

# 6. Static BSL sanity
$engine = Join-Path $Root 'src/1c/CommonModules/VerityVerityEngine/Ext/Module.bsl'
if (Test-Path $engine) {
  $t = Get-Content $engine -Raw -Encoding UTF8
  if ($t -match 'Number\(S\)') { Fail 'Deprecated Number(S) seed found in engine' }
  if ($t -notmatch 'Year\(D\)') { Fail 'Date-part RandomNumber seed missing' }
}

if ($errors.Count -gt 0) { $errors | ForEach-Object { "FAIL: $_" }; exit 1 }
"OK: static repository validation passed"
