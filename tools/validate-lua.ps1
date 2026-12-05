param(
    [string]$AddonDirectory = (Join-Path $PSScriptRoot '..\source\phase2-graphical'),
    [string]$LuacPath = 'C:\Program Files (x86)\Lua\5.1\luac.exe'
)

$ErrorActionPreference = 'Stop'
$AddonDirectory = (Resolve-Path -LiteralPath $AddonDirectory).Path
if (-not (Test-Path -LiteralPath $LuacPath -PathType Leaf)) {
    throw "luac introuvable : $LuacPath. Installez Lua 5.1 ou passez son chemin avec -LuacPath."
}

$versionText = (& $LuacPath -v 2>&1 | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or $versionText -notmatch 'Lua 5\.1') {
    throw "Le validateur doit être Lua 5.1. Version détectée : $versionText"
}

$tocPath = Join-Path $AddonDirectory 'Tchatchimie.toc'
if (-not (Test-Path -LiteralPath $tocPath -PathType Leaf)) {
    throw "TOC introuvable : $tocPath"
}

$luaFiles = @(
    Get-Content -LiteralPath $tocPath -Encoding UTF8 |
        ForEach-Object { $_.Trim() } |
        Where-Object { $_ -and -not $_.StartsWith('#') -and $_.EndsWith('.lua', [StringComparison]::OrdinalIgnoreCase) }
)
if ($luaFiles.Count -eq 0) {
    throw "Aucun fichier Lua déclaré dans $tocPath"
}

Write-Host "Validateur : $versionText"
Write-Host "TOC : $tocPath"
for ($index = 0; $index -lt $luaFiles.Count; $index++) {
    $relative = $luaFiles[$index]
    $path = Join-Path $AddonDirectory $relative
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Fichier $($index + 1)/$($luaFiles.Count) absent du TOC : $relative"
    }

    $output = & $LuacPath -p $path 2>&1
    $exitCode = $LASTEXITCODE
    if ($exitCode -ne 0) {
        throw "ÉCHEC Lua 5.1 dans $relative : $($output | Out-String)"
    }
    Write-Host ("OK {0}/{1} {2}" -f ($index + 1), $luaFiles.Count, $relative)
}

Write-Host ("Syntaxe Lua 5.1 valide : {0} fichier(s), dans l’ordre du TOC." -f $luaFiles.Count)
