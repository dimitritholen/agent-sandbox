@echo off
rem Wrapper so the script runs regardless of PowerShell execution policy.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0sandbox.ps1" %*
