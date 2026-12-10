@echo off
rem Opens the launcher: the program if it was built (build.ps1; in a fork scripts\build-launcher.ps1),
rem else the script in Windows PowerShell without a console window of its own.
rem (Windows PowerShell by its whole path in Windows' own folder, not by a name looked for along PATH.)
if exist "%~dp0Palmline-Launcher.exe" (
    start "" "%~dp0Palmline-Launcher.exe" %*
) else if exist "%~dp0VIctory-Launcher.exe" (
    start "" "%~dp0VIctory-Launcher.exe" %*
) else if exist "%~dp0..\VIctory-Launcher.exe" (
    start "" "%~dp0..\VIctory-Launcher.exe" %*
) else (
    start "" "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0launcher.ps1" %*
)
