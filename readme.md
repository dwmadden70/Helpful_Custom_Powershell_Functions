# Project Name

## Summary

A collection of PowerShell utility functions for checking installed software,
generating reports, and automating environment setup.

## Functions Section

### Check-Installed

#### Summary
A PowerShell function that checks whether specified programs are installed on Windows by querying the Uninstall registry keys. Results are displayed in a color-coded table (WCAG 2+ compliant, auto-detects dark/light terminal background) and can optionally be exported to `installed.json`.

- Scans HKLM (64-bit), HKLM (32-bit/Wow6432Node), and HKCU Uninstall keys
- Falls back to `DisplayIcon` → `Test-Path` or `Get-Command` when `InstallLocation` is missing
- Missing items are included in output as `"<name> not present"`
- `InstallLocation` is truncated with `...` if it exceeds the available console width to prevent row overflow
- No admin privileges required
- Works in PowerShell 5.1 and 7+

## Functions Section

### Edit-UserProfile

#### Summary
A PowerShell function that checks whether Notepad++ is installed. If so, it will load the user
profile, otherwise, it will use Notepad.

- No admin privileges required
- Works in PowerShell 5.1 and 7+

### Remove-GhostPnpDevices

#### Summary
Lists all true ghost PNP devices. User needs to confirm and asked to create a restore point.
If the restore point cannot be created it stops the execution.

- Admin privileges required
- Works in PowerShell 5.1 and 7+


