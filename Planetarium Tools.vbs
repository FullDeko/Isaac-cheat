Option Explicit
Dim shell, fso, scriptPath
Set shell = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
scriptPath = fso.BuildPath(fso.GetParentFolderName(WScript.ScriptFullName), "Planetarium-Tools.ps1")
shell.Environment("PROCESS")("PT_GUI_SCRIPT") = scriptPath
shell.Run "powershell.exe -NoLogo -NoProfile -STA -WindowStyle Hidden -Command ""& ([scriptblock]::Create([IO.File]::ReadAllText($env:PT_GUI_SCRIPT, [Text.Encoding]::UTF8)))""", 0, False
