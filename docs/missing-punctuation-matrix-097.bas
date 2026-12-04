' Project: fb-linter native separator controls
' File: missing-punctuation-matrix-097.bas
' Purpose: Confirm that every missing-gap grammar context is accepted by FBC.
' Responsibilities: Compile-only declarations, statements and separator forms.
' This file intentionally does NOT execute I/O or change compiler state.
Declare Sub combine(ByVal first_value As Integer,ByVal second_value As Integer)
Dim As Integer first_value,second_value
Dim values(0 To 1,0 To 1) As Integer = {{1,2},{3,4}}
combine 1,2
combine(1,2)
Print 1,2;3:Print 4
mark_here:Print 5
Type FlagValues
Public:value As Integer
    bits:3 As UInteger
End Type
Print #1,1;2
Write #1,1,2
Read first_value,second_value
Data 1,2
Input first_value,second_value
Input "prompt";first_value
Select Case first_value
Case 1,2
    Print first_value
End Select
For first_value = 0 To 0
For second_value = 0 To 0
Next second_value,first_value
Line (0,0)-(1,1),RGB(0,0,0)
Sub combine(ByVal first_value As Integer,ByVal second_value As Integer)
    Print first_value,second_value
End Sub
Print 1,"literal,;:"
Print 1;Abs(2)
' end of missing-punctuation-matrix-097.bas
