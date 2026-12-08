@echo off
setlocal
set "PT_GUI_SCRIPT=%~dp0Planetarium-Tools.ps1"
powershell.exe -NoLogo -NoProfile -STA -WindowStyle Hidden -Command "& ([scriptblock]::Create([IO.File]::ReadAllText($env:PT_GUI_SCRIPT, [Text.Encoding]::UTF8)))"
