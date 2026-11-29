@echo off
powershell.exe -NoExit -ExecutionPolicy Bypass -Command ". '%~dp0dev-env.ps1'; Set-Location '%~dp0..'"
