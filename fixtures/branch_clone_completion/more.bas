' Project: fb-linter branch-clone qualification
' File: more.bas
' Purpose: Cover remaining native loop, declaration and result-body shapes.
' Responsibilities: Existing/local counters, scoped values and conditional results.
' This file intentionally does NOT contain compiler or linter logic.
#Lang "fb"

Sub MoreBodies(ByVal chooseArm As Integer, ByVal upperBound As Integer)
    Dim As Integer indexValue, outputValue
    If chooseArm Then
        For indexValue = 1 To upperBound Step 2
            outputValue += indexValue
        Next
    Else ' expected clone
        For indexValue = 1 To upperBound Step 2
            outputValue += indexValue
        Next
    End If
    If chooseArm Then
        For localIndex As Integer = 1 To 3
            outputValue += localIndex
        Next
    Else ' expected clone
        For localIndex As Integer = 1 To 3
            outputValue += localIndex
        Next
    End If
    If chooseArm Then
        Dim scalarValue As Integer = 2
        outputValue += scalarValue
    Else ' expected clone
        Dim scalarValue As Integer = 2
        outputValue += scalarValue
    End If
    If chooseArm Then
        Dim textValue As String = "same"
        Print textValue
    Else ' expected clone
        Dim textValue As String = "same"
        Print textValue
    End If
    Print outputValue
End Sub

Function ReturnBodies(ByVal chooseArm As Integer) As Integer
    If chooseArm Then
        Return 123
    Else ' expected clone
        Return 123
    End If
End Function

Dim As Integer chooseArm = 1, outputValue = 2
outputValue = IIf(chooseArm, outputValue + 1, outputValue + 1) ' expected conditional clone
Print outputValue, ReturnBodies(1)
MoreBodies 1, 3
' end of more.bas
