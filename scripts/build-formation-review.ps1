param(
    [string]$OutputDirectory = 'D:\workspace\roxhistory\build'
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
$presetPath = Join-Path $repo 'game/export_presets.cfg'
$original = [IO.File]::ReadAllText($presetPath)
$manifestPath = Join-Path $OutputDirectory 'release-manifest.json'
$previousManifest = if (Test-Path -LiteralPath $manifestPath) { [IO.File]::ReadAllBytes($manifestPath) } else { $null }
try {
    # A parallel-install review package, signed using the existing release key.
    # Production exports retain their original package ID and no review feature.
    $review = $original.Replace('custom_features=""', 'custom_features="formation_review"')
    $review = $review.Replace('package/unique_name="com.roxhistory.demo"', 'package/unique_name="com.roxhistory.formationreview"')
    $review = $review.Replace('package/name="해동록: 한반도"', 'package/name="해동록 편성 검수"')
    if ($review -eq $original -or -not $review.Contains('custom_features="formation_review"')) {
        throw 'Android review preset could not be prepared.'
    }
    [IO.File]::WriteAllText($presetPath, $review, [Text.UTF8Encoding]::new($false))
    & (Join-Path $PSScriptRoot 'build-release.ps1') -AndroidOnly -OutputDirectory $OutputDirectory
    if ($LASTEXITCODE -ne 0) { throw 'Formation review APK build failed.' }
    $manifest = Get-Content -Raw -LiteralPath $manifestPath | ConvertFrom-Json
    $manifest | Add-Member -NotePropertyName purpose -NotePropertyValue 'private-formation-review'
    $manifest | Add-Member -NotePropertyName package -NotePropertyValue 'com.roxhistory.formationreview'
    $manifest | Add-Member -NotePropertyName published -NotePropertyValue $false
    $manifest | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $OutputDirectory "review-manifest-$($manifest.version).json") -Encoding utf8
} finally {
    [IO.File]::WriteAllText($presetPath, $original, [Text.UTF8Encoding]::new($false))
    if ($null -ne $previousManifest) { [IO.File]::WriteAllBytes($manifestPath, $previousManifest) }
}
