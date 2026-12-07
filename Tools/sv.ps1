# Line-based reader for WoW SavedVariables (one key or value per line).
# Returns nested hashtables; array parts get integer keys 1..n.
function Read-SavedVariables([string]$path) {
  $root = @{}
  $stack = New-Object System.Collections.Stack
  $cur = $null
  $counter = New-Object System.Collections.Stack
  $n = 0
  foreach ($raw in [IO.File]::ReadLines($path)) {
    $line = $raw.Trim()
    if ($line -eq '') { continue }
    if ($line -match '^(\w+) = \{$') {            # top-level variable
      $t = @{}; $root[$Matches[1]] = $t
      $stack.Clear(); $counter.Clear()
      $cur = $t; $n = 0; continue
    }
    if ($line -match '^(\w+) = (.*)$' -and $stack.Count -eq 0 -and $cur -eq $null) { continue }
    if ($line -eq '}' -or $line -eq '},') {
      if ($stack.Count -gt 0) { $cur = $stack.Pop(); $n = $counter.Pop() } else { $cur = $null }
      continue
    }
    $key = $null; $rest = $line
    if ($line -match '^\["((?:[^"\\]|\\.)*)"\] = (.*)$') { $key = $Matches[1]; $rest = $Matches[2] }
    elseif ($line -match '^\[(-?[\d\.]+)\] = (.*)$') { $key = [double]$Matches[1]; if ($key -eq [math]::Floor($key)) { $key = [long]$key }; $rest = $Matches[2] }
    if ($key -eq $null) { $n++; $key = [long]$n }
    if ($rest -eq '{') {
      $t = @{}; $cur[$key] = $t
      $stack.Push($cur); $counter.Push($n)
      $cur = $t; $n = 0; continue
    }
    $rest = $rest -replace ',\s*(--.*)?$', ''
    if ($rest -match '^"(.*)"$') { $v = $Matches[1] -replace '\\"', '"' -replace '\\\\', '\' }
    elseif ($rest -eq 'true') { $v = $true }
    elseif ($rest -eq 'false') { $v = $false }
    elseif ($rest -eq 'nil') { $v = $null }
    else { $d = 0.0; if ([double]::TryParse($rest, [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$d)) { $v = $d; if ($d -eq [math]::Floor($d)) { $v = [long]$d } } else { $v = $rest } }
    $cur[$key] = $v
  }
  return $root
}
