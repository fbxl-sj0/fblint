' Project: fb-linter portable floating FOR tests
' File: test_floating_loop_counters_portable.bas
' Purpose: Check accepted counter types across all four BASIC dialects.
' Responsibilities: Floating values, integral controls and macro expansion.
' This file intentionally does NOT execute its test loops.
#Lang "fb"
Dim As Double WideCounter
Dim As Single SmallCounter
Dim As Long WholeCounter
For WideCounter = 0 To 1 Step 0.25 ' FLOAT-FOR:FOR:1
    Print WideCounter
Next
For SmallCounter = _ ' FLOAT-FOR:FOR:1
    0 To 1 Step 0.25
    Print SmallCounter
Next
For WholeCounter = 0 To 4 Step 0.25
    Print WholeCounter
Next
#Macro REAL_LOOP()
For WideCounter = 0 To 1 Step 0.25
    Print WideCounter
Next
#EndMacro
REAL_LOOP() ' FLOAT-FOR:REAL_LOOP:1
' end of test_floating_loop_counters_portable.bas
