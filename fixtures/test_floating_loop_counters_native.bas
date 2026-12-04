' Project: fb-linter native floating FOR tests
' File: test_floating_loop_counters_native.bas
' Purpose: Exercise real floating counters and unrelated floating syntax.
' Responsibilities: Native types, aliases, macros, continuations and scopes.
' This file intentionally does NOT run potentially stalled loops.
#Lang "fb"
Type RealCounter As Double
Dim As RealCounter WideCounter
Dim As Single SmallCounter
Dim As Long WholeCounter
Dim As Single Storage(0 To 4)
Dim As Single Ptr PointerCounter

For LocalCounter As Double = 0 To 1 Step 0.25 ' FLOAT-FOR:FOR:1
    Print LocalCounter
Next
For WideCounter = 1 To 0 Step -0.25 ' FLOAT-FOR:FOR:1
    Print WideCounter
Next
For SmallCounter = _ ' FLOAT-FOR:FOR:1
    0 To 1 Step 0.25
    Print SmallCounter
Next
For _ ' FLOAT-FOR:FOR:1
    SmallCounter = 0 To 1 Step 0.25
    Print SmallCounter
Next
For WholeCounter = 0 To 4 Step 0.25
    Print WholeCounter
Next
For PointerCounter = @Storage(0) To @Storage(3)
    Print PointerCounter
Next
#Define COUNTER_NAME WideCounter
For COUNTER_NAME = 0 To 1 Step 0.25 ' FLOAT-FOR:FOR:1
    Print COUNTER_NAME
Next
#Macro REAL_LOOP()
For WideCounter = 0 To 1 Step 0.25
    Print WideCounter
Next
#EndMacro
REAL_LOOP() ' FLOAT-FOR:REAL_LOOP:1
REAL_LOOP() ' FLOAT-FOR:REAL_LOOP:1
If 1 Then: For WideCounter = 0 To 1 Step 0.25: Next: End If ' FLOAT-FOR:FOR:1
For WideCounter = 0 To 1: Next: For SmallCounter = 0 To 1: Next ' FLOAT-FOR:FOR:1 FLOAT-FOR:FOR:2
For WideCounter = 0 To 1 ' FLOAT-FOR-SUPPRESSED:FOR:1 fblint: disable-line FBL-LOOP-010 -- tests native suppression consumption.
    Print WideCounter
Next
Namespace Counters
    Dim As Double Position
End Namespace
For Counters.Position = 0 To 1 Step 0.25 ' FLOAT-FOR:FOR:1
    Print Counters.Position
Next
For .Counters.Position = 0 To 1 Step 0.25 ' FLOAT-FOR:FOR:1
    Print .Counters.Position
Next
Sub ParameterCounter(ByVal Value As Double)
    For Value = 0 To 1 Step 0.25 ' FLOAT-FOR:FOR:1
        Print Value
    Next
End Sub
Scope
    Dim As Long WideCounter
    For WideCounter = 0 To 1
        Print WideCounter
    Next
End Scope
While WideCounter < 1
    WideCounter += 0.25
Wend
#If 0
For DisabledCounter As Double = 0 To 1
Next
#EndIf
' For CommentCounter As Double = 0 To 1
Print "For TextCounter As Double = 0 To 1"
' end of test_floating_loop_counters_native.bas
