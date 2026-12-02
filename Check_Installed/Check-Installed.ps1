function Check-Installed {
    param([string[]]$Names)

    # --- WCAG 2+ color selection based on terminal background ---
    $bg = $host.UI.RawUI.BackgroundColor
    if ($bg -eq [ConsoleColor]::Black -or $bg -eq [ConsoleColor]::DarkGray) {
        $colorFound   = [ConsoleColor]::Cyan
        $colorMissing = [ConsoleColor]::Yellow
    } else {
        $colorFound   = [ConsoleColor]::DarkBlue
        $colorMissing = [ConsoleColor]::DarkRed
    }

    $keys = @(
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall",
        "HKLM:\SOFTWARE\Wow6432Node\Microsoft\Windows\CurrentVersion\Uninstall",
        "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall"
    )

    $installed = $keys | ForEach-Object {
        Get-ChildItem -Path $_ -ErrorAction SilentlyContinue
    } | Get-ItemProperty -ErrorAction SilentlyContinue |
        Where-Object { $_.DisplayName }

    $results = @()

    foreach ($name in $Names) {
        $match = $installed | Where-Object { $_.DisplayName -like "*$name*" }
        if ($match) {
            $match | ForEach-Object {
                $obj = [PSCustomObject]@{
                    DisplayName     = $_.DisplayName
                    DisplayVersion  = $_.DisplayVersion
                    InstallLocation = $_.InstallLocation
                }
                if (-not $obj.InstallLocation) {
                    $icon = $_.DisplayIcon -replace '"', '' -replace ',\d+$', ''
                    if ($icon -and (Test-Path $icon)) {
                        $obj.InstallLocation = Split-Path $icon
                    } else {
                        $cmdName = [System.IO.Path]::GetFileNameWithoutExtension($icon)
                        if ($cmdName) {
                            $found = Get-Command $cmdName -ErrorAction SilentlyContinue
                            if ($found) {
                                $obj.InstallLocation = Split-Path $found.Source
                            }
                        }
                    }
                }
                $results += $obj
            }
        } else {
            $results += [PSCustomObject]@{
                DisplayName     = $name
                DisplayVersion  = ""
                InstallLocation = "$name not present"
            }
        }
    }

       # --- Colored table display ---
    $header = "{0,-50} {1,-22} {2}" -f "DisplayName", "DisplayVersion", "InstallLocation"
    $separator = [string]::new([char]45, $header.Length)   
    Write-Host $header -ForegroundColor $colorFound
    Write-Host $separator -ForegroundColor $colorFound

    foreach ($r in $results) {
        $isMissing = $r.InstallLocation -like "*not present*"
        $color = if ($isMissing) { $colorMissing } else { $colorFound }
        $line = "{0,-50} {1,-22} {2}" -f $r.DisplayName, $r.DisplayVersion, $r.InstallLocation
        Write-Host $line -ForegroundColor $color
    }   

    # --- Prompt for JSON export ---
    if ($results.Count -gt 0) {
        $ans = Read-Host "Save results to installed.json? (Y/N)"
        if ($ans -match '^[Yy]') {
            $results | ConvertTo-Json | Out-File -FilePath "installed.json" -Encoding UTF8
            "Written to $(Resolve-Path 'installed.json')"
        }
    }
}
