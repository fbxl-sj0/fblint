' Project: fb-linter branch-clone qualification
' File: remaining.bas
' Purpose: Exercise fixed local arrays, shadowing and macro-owned conditionals.
' Responsibilities: Bound declaration shapes and preprocessing origin controls.
' This file intentionally does NOT contain an analysis implementation.
#Lang "fb"
#Define SelectValue(flagValue, firstValue, secondValue) IIf(flagValue, firstValue, secondValue)

Sub RemainingBodies(ByVal chooseArm As Integer)
    Dim As Integer outputValue
    If chooseArm Then
        Dim values(0 To 2) As Integer = {1, 2, 3}
        outputValue = values(1)
    Else ' expected clone
        Dim values(0 To 2) As Integer = {1, 2, 3}
        outputValue = values(1)
    End If
    If chooseArm Then
        Dim outerValue As Integer = 1
        Scope
            Dim innerValue As Integer = 2
            outputValue = innerValue
        End Scope
    Else
        Dim outerValue As Integer = 1
        Scope
            Dim innerValue As Integer = 2
            outputValue = outerValue
        End Scope
    End If
    If chooseArm Then ' expected identical inner condition
        If chooseArm Then outputValue = 1 Else outputValue = 2
    End If
    outputValue = SelectValue(chooseArm, outputValue + 1, outputValue + 1) ' expected macro clone
    Dim sizeValue As Integer = SizeOf(IIf(chooseArm, outputValue, outputValue))
    Print outputValue, sizeValue
End Sub

RemainingBodies 1
' end of remaining.bas
