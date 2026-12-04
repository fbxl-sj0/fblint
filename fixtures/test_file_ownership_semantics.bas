' Project: fb-linter regression tests
' File: test_file_ownership_semantics.bas
' Purpose: Verify native local file ownership through branches and routine exits.
' Responsibilities: Successful OPEN paths, actual CLOSE calls and early exits.
' This file intentionally does NOT execute file operations.
#Lang "fb"

Sub MissingClose()
    Dim As Integer unit = FreeFile
    Open "input.dat" For Input As unit ' EXPECT: FBL-IO-003, FBL318
End Sub

Sub FailureExit()
    Dim As Integer unit = FreeFile
    If Open("input.dat" For Input As unit) <> 0 Then Exit Sub
    Close unit
End Sub

Sub SuccessLeak(ByVal abortWork As Integer)
    Dim As Integer unit = FreeFile
    If Open("input.dat" For Input As unit) <> 0 Then Exit Sub ' EXPECT: FBL-IO-003, FBL318
    If abortWork Then Exit Sub ' EXPECT: FBL-IO-004
    Close unit
End Sub

Sub ConditionalClose(ByVal doClose As Integer)
    Dim As Integer unit = FreeFile
    Open "input.dat" For Input As unit ' EXPECT: FBL-IO-003, FBL318
    If doClose Then Close unit
End Sub

Sub CloseBothBranches(ByVal firstBranch As Integer)
    Dim As Integer unit = FreeFile
    Open "input.dat" For Input As unit
    If firstBranch Then
        Close unit
    Else
        Close unit
    End If
End Sub

Sub CloseAllUnits()
    Open "input.dat" For Input As 7
    Close
End Sub

Sub ResetAllUnits()
    Open "input.dat" For Input As 7
    Reset
End Sub

Sub ResetStandardStream()
    Open "input.dat" For Input As 7 ' EXPECT: FBL-IO-003, FBL318
    Reset(0)
End Sub

Sub ReturnedOpenStatus()
    Dim As Integer unit = FreeFile
    Dim As Long status = Open("input.dat" For Input As unit)
    If status <> 0 Then Exit Sub
    Close unit
End Sub

Function ReturnedUnit() As Integer
    Dim As Integer unit = FreeFile
    If Open("input.dat" For Input As unit) <> 0 Then Return 0
    Return unit
End Function

Declare Sub OtherEffects()
Sub UnknownCloseEffects()
    Open "input.dat" For Input As 7
    OtherEffects
End Sub

Sub UnreachableOpen()
    Exit Sub
    Open "input.dat" For Input As 7
End Sub

Sub ReopenedUnit()
    Dim As Integer unit = FreeFile
    Open "input.dat" For Input As unit
    Open "other.dat" For Input As unit ' EXPECT: FBL318
    Close unit
End Sub

Sub ClosedTwice()
    Open "input.dat" For Input As 7
    Close 7
    Close 7 ' EXPECT: FBL318
End Sub

Sub ClosedUnusedUnit()
    Dim As Integer unit = FreeFile
    Close unit ' EXPECT: FBL318
End Sub

Sub CallerOwnedUnit()
    Close 7
End Sub

Sub TwoIndependentUnits()
    Open "input.dat" For Input As 7 ' EXPECT: FBL-IO-003, FBL318
    Open "other.dat" For Input As 8
    Close 8
End Sub

Sub DifferentVariables(ByVal otherUnit As Integer)
    Dim As Integer unit = FreeFile
    Open "input.dat" For Input As unit
    Close otherUnit
End Sub

Sub ChangedUnit()
    Dim As Integer unit = FreeFile
    Open "input.dat" For Input As unit
    unit = FreeFile
    Close unit ' EXPECT: FBL318
End Sub

Sub LoopExitIsLocal()
    Dim As Integer unit = FreeFile
    Open "input.dat" For Input As unit
    Do
        Exit Do
    Loop
    Close unit
End Sub

#Macro OpenOwned(unit)
    Open "input.dat" For Input As unit
#EndMacro
Sub MacroLeak()
    Dim As Integer unit = FreeFile
    OpenOwned(unit) ' EXPECT: FBL-IO-003, FBL318
End Sub

Function OverwrittenReturn() As Integer
    Dim As Integer unit = FreeFile
    Open "input.dat" For Input As unit ' EXPECT: FBL-IO-003, FBL318
    Function = unit
    Function = 0
End Function

#If 0
Sub InactiveLeak()
    Open "input.dat" For Input As 7
End Sub
#EndIf

Sub SuccessfulImmediateExit()
    Dim As Integer unit = FreeFile
    If Open("input.dat" For Input As unit) = 0 Then Exit Sub ' EXPECT: FBL-IO-003, FBL-IO-004, FBL318
    Close unit
End Sub

Sub CopiedOpenStatus()
    Dim As Integer unit = FreeFile
    Dim As Long status = Open("input.dat" For Input As unit)
    Dim As Long copiedStatus = status
    If copiedStatus <> 0 Then Exit Sub
    Close unit
End Sub

Dim Shared As Integer savedUnit
Sub TransferredUnitStorage()
    Dim As Integer unit = FreeFile
    Open "input.dat" For Input As unit
    savedUnit = unit
End Sub

Sub ReopenedInLoop(ByVal again As Integer)
    Do
        Open "input.dat" For Input As 7 ' EXPECT: FBL318
    Loop While again
    Close 7
End Sub

Sub NarrowedUnit()
    Dim As Integer unit = FreeFile
    Open "input.dat" For Input As unit
    Close CByte(unit)
End Sub

' end of test_file_ownership_semantics.bas
