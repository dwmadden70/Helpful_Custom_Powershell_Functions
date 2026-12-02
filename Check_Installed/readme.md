# Check-Installed

## Summary

A PowerShell function that checks whether specified programs are installed on Windows by querying the Uninstall registry keys. Results are displayed in a color-coded table (WCAG 2+ compliant, auto-detects dark/light terminal background) and can optionally be exported to `installed.json`.

- Scans HKLM (64-bit), HKLM (32-bit/Wow6432Node), and HKCU Uninstall keys
- Falls back to `DisplayIcon` → `Test-Path` or `Get-Command` when `InstallLocation` is missing
- Missing items are included in output as `"<name> not present"`
- `InstallLocation` is truncated with `...` if it exceeds the available console width to prevent row overflow
- No admin privileges required
- Works in PowerShell 5.1 and 7+

## Usage

### Basic

```powershell
Examples
1. Test-Installed "Python"   
2. Test-Installed "C#", "Python", "Notepad++", "Battle.net"   
```

![alt text](assets/example_usage_output.png)

