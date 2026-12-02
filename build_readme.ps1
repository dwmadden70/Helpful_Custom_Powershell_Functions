# build_readme.ps1 — generates project-level readme.md from subfolder readmes
# Add this file to .gitignore

$projectSummary = @"
# Project Name

## Summary

A collection of PowerShell utility functions for checking installed software,
generating reports, and automating environment setup.

"@

$outputPath = Join-Path $PSScriptRoot "readme.md"

# Gather subfolder readmes (sorted alphabetically)
$subdirs = Get-ChildItem -Path $PSScriptRoot -Directory |
    Where-Object { Test-Path (Join-Path $_.FullName "readme.md") } |
    Sort-Object Name

$sb = [System.Text.StringBuilder]::new()
[void]$sb.AppendLine($projectSummary)

foreach ($dir in $subdirs) {
    $readmeFile = Get-ChildItem -Path $dir.FullName -File -Filter "readme.md" | Select-Object -First 1
    if (-not $readmeFile) { continue }

    $content = Get-Content -Path $readmeFile.FullName -Raw

    # Add two '#' to every heading line (e.g., # -> ###, ## -> ####)
    $content = $content -replace '(?m)^(#+)', '##$1'

    # Extract demoted H1 title (now '### ')
    $title = if ($content -match '(?m)^###\s+(.+)$') { $Matches[0].Trim() } else { "### $($dir.Name)" }

    # Extract demoted Summary section (now '#### Summary') up to the next heading or end of string
    $summary = if ($content -match '(?ims)^####\s+Summary\s*\r?\n(.*?)(?=\r?\n#{1,4}\s|\z)') {
        "#### Summary`r`n" + $Matches[1].Trim()
    } else {
        ""
    }

    # Add a section header for each folder
    [void]$sb.AppendLine("## Functions Section")
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine($title)
    [void]$sb.AppendLine("")
    if ($summary) {
        [void]$sb.AppendLine($summary)
        [void]$sb.AppendLine("")
    }
}

Set-Content -Path $outputPath -Value $sb.ToString() -Encoding UTF8
"Generated $outputPath"   