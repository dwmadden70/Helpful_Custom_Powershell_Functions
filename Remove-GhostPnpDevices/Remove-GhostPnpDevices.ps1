function Remove-GhostPNPDevices {
	<#
    .SYNOPSIS
        Lists all true ghost PNP devices. User needs to confirm and asked to create a restore point.
    .EXAMPLE
        Get-CustomProfileFunctions
    .EXAMPLE
        Get-CustomProfileFunctions --help
    #>
    [CmdletBinding()]
    param(
		[Parameter(Position = 0)]
        [string]$Option,
	
        [string[]]$SkipClasses = @('DiskDrive','Printer','USB','SoftwareDevice','Ports','WPD','Image','Net','SCSIAdapter','System','Chipset'),
        [switch]$NoConfirm
    )
	
	 if ($Option -in @('--help', 'h', '-h', '/?')) {
        Show-CustomHelp $MyInvocation.MyCommand.Name
        return
    }

    # Pre-scan to refresh PnP state
    pnputil /scan-devices | Out-Null

    # Build the connected device set for cross-referencing
    $connectedIds = (pnputil /enum-devices /connected /ids 2>$null) -replace '^\s*Instance ID:\s*', '' | Where-Object { $_ }

    # Identify ghost candidates
    $candidates = Get-PnpDevice -ErrorAction SilentlyContinue |
        Where-Object { $_.Status -eq 'Unknown' -and $SkipClasses -notcontains $_.Class }

    if (-not $candidates) {
        Write-Host "No ghost PnP devices found." -ForegroundColor Green
        return
    }

    # --- Safety validation ---
    $safeDevices   = @()
    $unsafeDevices = @()

    foreach ($dev in $candidates) {
        $reasons = @()

        # 1. Cross-check: device must NOT appear in the connected list
        if ($connectedIds -contains $dev.InstanceId) {
            $reasons += "Appears in connected device list"
        }

        # 2. Check for CPU affinity / IRQ pinning (registry)
        $regPath = "HKLM:\SYSTEM\CurrentControlSet\Enum\$($dev.InstanceId)"
        if (Test-Path $regPath) {
            $affinity = (Get-ItemProperty -Path $regPath -ErrorAction SilentlyContinue).CpuAffinityMask
            $irqPin   = (Get-ItemProperty -Path $regPath -ErrorAction SilentlyContinue).InterruptAffinityMask
            if ($affinity) { $reasons += "Has CPU affinity pinning" }
            if ($irqPin)   { $reasons += "Has IRQ affinity pinning" }
        }

        # 3. Check Problem code — Code 45 (not present) is the safest
        if ($dev.Problem -ne 45) {
            $reasons += "Problem code $($dev.Problem) (expected 45 = not present)"
        }

        if ($reasons.Count -gt 0) {
            $unsafeDevices += [PSCustomObject]@{ Device = $dev; Reasons = $reasons -join '; ' }
        } else {
            $safeDevices += $dev
        }
    }

    # Report unsafe exclusions
    if ($unsafeDevices.Count -gt 0) {
        Write-Host "`nExcluded $($unsafeDevices.Count) device(s) as potentially unsafe:" -ForegroundColor Yellow
        Write-Host ("-" * 60) -ForegroundColor Yellow
        foreach ($u in $unsafeDevices) {
            Write-Host "  [SKIP] $($u.Device.FriendlyName) — $($u.Reasons)" -ForegroundColor DarkYellow
        }
    }

    if (-not $safeDevices) {
        Write-Host "`nNo safe ghost devices to remove." -ForegroundColor Yellow
        return
    }

    # --- Display and confirm ---
    Write-Host "`nFound $($safeDevices.Count) safe ghost device(s):" -ForegroundColor Green
    Write-Host ("-" * 60) -ForegroundColor Yellow
    $safeDevices | Format-Table FriendlyName, Class, @{L='Problem';E={$_.Problem};a='Left'} -AutoSize

    if (-not $NoConfirm) {
        Write-Host "Remove all $($safeDevices.Count) device(s) above? (Y/N)" -ForegroundColor Cyan
        $confirm = Read-Host
        if ($confirm -ne 'Y' -and $confirm -ne 'y') {
            Write-Host "Aborted." -ForegroundColor Red
            return
        }

         # --- Restore point prompt ---
        Write-Host "Create a system restore point before proceeding? (Y/N)" -ForegroundColor Cyan
        $rp = Read-Host
        Write-Host "Create a system restore point before proceeding? (Y/N)" -ForegroundColor Cyan
        $rp = Read-Host
        if ($rp -eq 'Y' -or $rp -eq 'y') {
            Write-Host "Creating restore point..." -ForegroundColor Cyan
            try {
                $rpResult = Checkpoint-Computer -Description "Ghost PnP removal $(Get-Date -Format 'yyyy-MM-dd HH:mm')" -RestorePointType MODIFY_SETTINGS -ErrorAction Stop
                Write-Host "Restore point created: $($rpResult.RestorePoint.Description)" -ForegroundColor Green
            } catch {
                Write-Host "Removal will not continue since creation of Restore point failed." -ForegroundColor Yellow
                return
            }
        }
    }

    # --- Remove ---
    $removed = 0
    foreach ($dev in $safeDevices) {
        Write-Host "  Removing: $($dev.FriendlyName)"
        $result = pnputil /remove-device "$($dev.InstanceId)" 2>&1
        if ($LASTEXITCODE -eq 0) {
            $removed++
        } else {
            Write-Host "    [WARN] Failed: $result" -ForegroundColor Yellow
        }
    }

    # Post-scan
    pnputil /scan-devices | Out-Null
    Write-Host "`nDone. Removed $removed of $($safeDevices.Count) device(s). Device scan complete." -ForegroundColor Green
}   