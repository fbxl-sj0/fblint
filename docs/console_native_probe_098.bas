' Project: fb-linter console-output policy
' File: console_native_probe_098.bas
' Purpose: Observe compiler-owned PRINT calls and logical stream parameters.
' Responsibilities: Default, explicit, printer, file and format call shapes.
' This file intentionally does NOT run output or open external devices.
#Lang "deprecated"
Dim As Integer streamNumber = 0
Print "default"
? "question"
Print
Print 1; 2, 3
Print #0, "screen"
Print #1, "file"
Print #streamNumber, "unknown"
Print Using "##"; 1
Print #0, Using "##"; 1
Print #1, Using "##"; 1
Print Spc(2); Tab(3); "position"
Write "default"
Write #0, "screen"
Write #1, "file"
LPrint "printer"
' end of console_native_probe_098.bas
