# Packs the addon for release: Tools\out\SettingsPlus-<version>.zip with the
# addon folder at its root. Tools, docs, .github and git files stay out (they are for us only).
$addon = Split-Path $PSScriptRoot -Parent
$toc = [IO.File]::ReadAllText("$addon\SettingsPlus.toc")
$version = if ($toc -match '(?m)^## Version:\s*(\S+)') { $Matches[1] } else { 'dev' }
$out = "$PSScriptRoot\out"
$stage = "$out\stage\SettingsPlus"
Remove-Item "$out\stage" -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $stage | Out-Null
Get-ChildItem $addon -Force | Where-Object { $_.Name -notin 'Tools', 'docs', '.github', '.git', '.gitignore', '.gitattributes', '.luarc.json' } |
  ForEach-Object { Copy-Item $_.FullName $stage -Recurse }
# Dev markers (SP.DEV in Core\Init.lua) are for us only: off in the release.
$init = "$stage\Core\Init.lua"
$src = [IO.File]::ReadAllText($init)
if ($src -notmatch '(?m)^SP\.DEV = true') { throw "SP.DEV = true not found in Core\Init.lua" }
[IO.File]::WriteAllText($init, ($src -replace '(?m)^SP\.DEV = true', 'SP.DEV = false'))
$zip = "$out\SettingsPlus-$version.zip"
Remove-Item $zip -Force -ErrorAction SilentlyContinue
# Entries added one by one with "/" in their names: Compress-Archive and ZipFile.CreateFromDirectory
# under PowerShell 5.1 write "\", which other unzippers get wrong.
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$root = "$out\stage\"
$archive = [IO.Compression.ZipFile]::Open($zip, [IO.Compression.ZipArchiveMode]::Create)
try {
  foreach ($file in (Get-ChildItem "$out\stage" -Recurse -File)) {
    $name = $file.FullName.Substring($root.Length).Replace('\', '/')
    [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file.FullName, $name, [IO.Compression.CompressionLevel]::Optimal)
  }
} finally { $archive.Dispose() }
Remove-Item "$out\stage" -Recurse -Force
"$zip ($([math]::Round((Get-Item $zip).Length / 1KB)) KB)"
