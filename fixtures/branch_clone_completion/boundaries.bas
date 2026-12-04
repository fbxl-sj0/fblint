' Project: fb-linter branch-clone qualification
' File: boundaries.bas
' Purpose: Separate nested clones from changed native control or storage.
' Responsibilities: Exact positive sites and independently written quiet cases.
' This file intentionally does NOT contain an analysis implementation.
#Lang "fb"

Sub Boundaries(ByVal chooseArm As Integer, ByVal firstValue As Integer, ByVal secondValue As Integer)
    Dim As Integer outputValue, otherValue
    If chooseArm Then
        If firstValue Then
            outputValue = 1
        Else
            outputValue = 2
        End If
    Else
        If secondValue Then
            outputValue = 1
        Else
            outputValue = 2
        End If
    End If
    If chooseArm Then
        If firstValue Then outputValue = 1 Else outputValue = 2
    Else
        If firstValue Then otherValue = 1 Else otherValue = 2
    End If
    If chooseArm Then
        outputValue = 1
        otherValue = 2
    Else
        otherValue = 2
        outputValue = 1
    End If
    Select Case chooseArm
    Case 1
        If firstValue Then outputValue = 1 Else outputValue = 2
    Case 2 ' expected clone
        If firstValue Then outputValue = 1 Else outputValue = 2
    Case 3
        If firstValue Then outputValue = 1 Else outputValue = 3
    Case 4
        If firstValue Then outputValue = 1 Else outputValue = 2
    End Select
    If chooseArm Then
        Do While firstValue
            outputValue += 1
            Exit Do
        Loop
    Else ' expected clone
        Do While firstValue
            outputValue += 1
            Exit Do
        Loop
    End If
    If chooseArm Then
        Do
            outputValue += 1
        Loop Until firstValue
    Else ' expected clone
        Do
            outputValue += 1
        Loop Until firstValue
    End If
    If chooseArm Then
        Scope
            outputValue = 4
        End Scope
    Else ' expected clone
        Scope
            outputValue = 4
        End Scope
    End If
    If chooseArm Then
        Select Case firstValue
        Case 1 To 2: outputValue = 4
        Case Else: outputValue = 5
        End Select
    Else
        Select Case firstValue
        Case 1 To 3: outputValue = 4
        Case Else: outputValue = 5
        End Select
    End If
    Print outputValue, otherValue
End Sub

Boundaries 1, 0, 1
' end of boundaries.bas
