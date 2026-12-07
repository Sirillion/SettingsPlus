# Checks the addon before a test round (syntax, diagnostics, smoke test):
#   1. syntax of every .lua file with LuaJIT (Lua 5.1, as in WoW)
#   2. diagnostics with Lua Language Server (undefined globals = typos, nil checks, ...).
#      WoW API names the server does not know are listed in .luarc.json (diagnostics.globals);
#      add new ones there when the code starts using them.
# Usage: powershell -File Tools\check.ps1    Exit code 0 = clean.
$ErrorActionPreference = 'Stop'
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
$addon = Split-Path $PSScriptRoot -Parent
Push-Location $addon
try {
  $files = Get-ChildItem -Recurse -Filter *.lua -Path Core, Locales, Data, UI | ForEach-Object FullName
  luajit "$PSScriptRoot\syntax.lua" @files
  $syntaxOk = $LASTEXITCODE -eq 0

  $out = Join-Path $env:TEMP 'settingsplus-check.json'
  Remove-Item $out -ErrorAction SilentlyContinue
  lua-language-server --check "$addon" --checklevel=Warning --check_format=json --check_out_path="$out" `
    --logpath="$(Join-Path $env:TEMP 'settingsplus-luals')" | Out-Null
  $problems = @()
  if (Test-Path $out) {
    $raw = Get-Content $out -Raw
    if ($raw.Trim() -ne '' -and $raw.Trim() -ne '[]') {
      $j = $raw | ConvertFrom-Json
      foreach ($p in $j.PSObject.Properties) {
        foreach ($d in $p.Value) {
          $problems += '{0}:{1} [{2}] {3}' -f ([uri]::UnescapeDataString($p.Name) -replace '.*SettingsPlus/', ''),
            ($d.range.start.line + 1), $d.code, $d.message
        }
      }
    }
  }
  $problems | ForEach-Object { $_ }
  "$($problems.Count) diagnostic(s)"

  # 3. smoke test: load the addon against an imitation of the WoW API and click through the window
  luajit "$PSScriptRoot\smoke.lua" "$addon" | Where-Object { $_ -notmatch '^\[chat\]' }
  $smokeOk = $LASTEXITCODE -eq 0

  if (-not $syntaxOk -or $problems.Count -gt 0 -or -not $smokeOk) { exit 1 }
} finally {
  Pop-Location
}
