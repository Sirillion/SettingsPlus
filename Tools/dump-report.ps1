# Turns the in-game CVar dump (/splus dump, then /reload) into Tools\out\cvars.tsv:
# one line per CVar with category, value, default, flags and help text, sorted by category and name.
# Usage: powershell -File Tools\dump-report.ps1 [-Account <folder in WTF\Account>]
# Without -Account it uses the account folder that has Settings+ saved variables, if there is only one.
param([string]$Account)
. "$PSScriptRoot\sv.ps1"

$addon = Split-Path $PSScriptRoot -Parent
$wow = (Resolve-Path "$addon\..\..\..").Path
if (-not $Account) {
  $found = @(Get-ChildItem "$wow\WTF\Account" -Directory -ErrorAction SilentlyContinue |
    Where-Object { Test-Path "$($_.FullName)\SavedVariables\SettingsPlus.lua" })
  if ($found.Count -ne 1) { throw "Give -Account: $($found.Count) account folders have Settings+ saved variables" }
  $Account = $found[0].Name
}
$sv = "$wow\WTF\Account\$Account\SavedVariables\SettingsPlus.lua"
if (-not (Test-Path $sv)) { throw "No saved variables at $sv (run /splus dump and /reload first)" }

$db = (Read-SavedVariables $sv)['SettingsPlusDB']

# Probe results (/splus probe): Tools\out\probe.tsv
$probe = $db['probe']
if ($probe -and $probe['results']) {
  $prows = foreach ($name in ($probe['results'].Keys | Sort-Object)) {
    $r = $probe['results'][$name]
    "$name`t$($r['old'])`t$($r['default'])`t$($r['max'])`t$($r['maxHow'])`t$($r['min'])`t$($r['minHow'])`t$(if ($r['restored']) { 'yes' } else { 'NO' })`t$($r['skipped'])$($r['error'])"
  }
  $plines = @("name`tnow`tdefault`tmax`tmaxHow`tmin`tminHow`trestored`tnote") + $prows
  New-Item -ItemType Directory -Force "$PSScriptRoot\out" | Out-Null
  [IO.File]::WriteAllText("$PSScriptRoot\out\probe.tsv", ($plines -join "`n") + "`n", (New-Object Text.UTF8Encoding $false))
  "Probe from $($probe['when']), client $($probe['client']): $(@($prows).Count) CVars -> Tools\out\probe.tsv"
}

# Verify results (/splus verify): shown on screen
$verify = $db['verify']
if ($verify -and $verify['results']) {
  "Verify from $($verify['when']):"
  foreach ($name in ($verify['results'].Keys | Sort-Object)) {
    $r = $verify['results'][$name]
    '  {0,-22} {1,-11} now {2}, tried {3}, read back {4}{5}{6}' -f $name, $r['result'], $r['old'], $r['tried'], $r['back'],
      $(if ($r['skipped']) { " skipped: $($r['skipped'])" }), $(if ($r['setError']) { " error: $($r['setError'])" })
  }
}

$dump = $db['dump']
if (-not $dump) { throw 'No dump in SettingsPlusDB (run /splus dump and /reload first)' }

$rows = foreach ($name in $dump['cvars'].Keys) {
  $c = $dump['cvars'][$name]
  [pscustomobject]@{
    cat = $c['cat']; name = $name; value = $c['value']; default = $c['default']
    flags = $c['flags']; help = ($c['help'] -replace "[`t`r`n]+", ' ')
  }
}
$rows = $rows | Sort-Object cat, name

$out = "$PSScriptRoot\out"
New-Item -ItemType Directory -Force $out | Out-Null
$lines = @("cat`tname`tvalue`tdefault`tflags`thelp") + ($rows | ForEach-Object {
  "$($_.cat)`t$($_.name)`t$($_.value)`t$($_.default)`t$($_.flags)`t$($_.help)" })
[IO.File]::WriteAllText("$out\cvars.tsv", ($lines -join "`n") + "`n", (New-Object Text.UTF8Encoding $false))

"Dump from $($dump['when']), client $($dump['client']), locale $($dump['locale']), addon $($dump['addon'])"
$rows | Group-Object cat | Sort-Object Name | ForEach-Object { '{0,-12} {1,5}' -f $_.Name, $_.Count }
"Changed from default: $(@($rows | Where-Object { "$($_.value)" -ne "$($_.default)" }).Count)"
"Written: $out\cvars.tsv ($($rows.Count) CVars)"
