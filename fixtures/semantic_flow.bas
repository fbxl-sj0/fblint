' Project: fb-linter semantic infrastructure tests
' File: semantic_flow.bas
' Purpose: Exercise real procedure graphs before applying rule-specific policies.
' Responsibilities: Joins, loops, dead blocks, switch tables and unknown transfers.
' This file intentionally does NOT execute any branch, external call or assembly.

Declare Function ExternalValue(ByVal value As Long) As Long

Function StraightPath(ByVal value As Long) As Long
    Dim As Long result = value + 1
    result += 2
    Return result
End Function

Function DiamondPath(ByVal value As Long) As Long
    Dim As Long result = Any
    If value Then
        result = 10
    Else
        result = 20
    End If
    Return result
End Function

Function PartialPath(ByVal value As Long) As Long
    Dim As Long result = Any
    If value Then result = 10
    Return result
End Function

Function LoopPath(ByVal value As Long) As Long
    Dim As Long result = 0
    While value > 0
        result += value
        value -= 1
    Wend
    Return result
End Function

Function NestedPath(ByVal value As Long) As Long
    Dim As Long result = 0
    Do
        If value < 0 Then Exit Do
        While value > 1
            value -= 1
            If value = 3 Then Continue While
            result += value
        Wend
        value -= 1
    Loop While value > 0
    Return result
End Function

Function IrreduciblePath(ByVal value As Long) As Long
    If value Then Goto left_path
    Goto right_path
left_path:
    value -= 1
    If value > 0 Then Goto right_path
    Return value
right_path:
    value -= 2
    If value > 0 Then Goto left_path
    Return value
End Function

Function DeadPath(ByVal value As Long) As Long
    Goto completed
    value += 10
completed:
    Return value
End Function

Function TablePath(ByVal value As Long) As Long
    Select Case As Const value
    Case 1, 2
        value += 1
    Case 3
        value += 2
    Case Else
        value += 3
    End Select
    Return value
End Function

Function ExternalPath(ByVal value As Long) As Long
    ' Calls may return, but this does not make their value/memory effects pure.
    Return ExternalValue(value)
End Function

Function ConditionalPath(ByVal value As Long) As Long
    Return IIf(value > 0, value + 1, value - 1)
End Function

Function OpaquePath(ByVal value As Long) As Long
    Asm
        nop
    End Asm
    Return value
End Function

' end of semantic_flow.bas
