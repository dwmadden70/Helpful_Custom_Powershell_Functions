# Begin the editing of the PowerShell User PROFILE
# Checks if Notepad++ is installed to use, defaults Notepad otherwise.
# Prevents having to find location for notepad++.exe if not in PATH.

function Edit-UserProfile {
    if (-not (Test-Path -Path $PROFILE)) {
        New-Item -ItemType File -Path $PROFILE -Force | Out-Null
    }

    $nppPaths = @(
        "notepad++.exe",
        "$env:ProgramFiles\Notepad++\notepad++.exe",
        "${env:ProgramFiles(x86)}\Notepad++\notepad++.exe"
    )

    $editor = "notepad.exe"
    foreach ($path in $nppPaths) {
        if (Get-Command $path -ErrorAction SilentlyContinue) {
            $editor = $path
            break
        }
    }

    & $editor $PROFILE
}