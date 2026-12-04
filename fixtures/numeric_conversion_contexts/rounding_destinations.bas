' Project: fb-linter native numeric destination qualification
' File: rounding_destinations.bas
' Purpose: Exercise original numeric inputs at native scalar conversion boundaries.
' Responsibilities: Character intrinsics, loop inputs, defaults and array indexes.
' This file intentionally does NOT execute subject arithmetic or indexing.
#lang "fb"
Declare Sub TakeDefault(ByVal value As Long = 0.25 + 0.5) ' ROUND: 0.25
Type Storage
    value As Long
End Type
Sub Review(ByVal fraction As Double)
    Dim text As String
    Dim wide_text As WString * 64
    Dim values(0 To 8) As Long
    Dim matrix(0 To 8, 0 To 8) As Long
    Dim storage_pointer As Long Ptr = @values(0)
    Dim value As Long
    text = Chr(fraction + 0.5) ' ROUND: fraction
    text = Chr(fraction + 0.5, 0.5 + fraction) ' ROUND: fraction@1, 0.5@2
    wide_text = WChr(fraction + 0.5) ' ROUND: fraction
    text = UChr(fraction + 0.5) ' ROUND: fraction
    value = values(fraction + 0.5) ' ROUND: fraction
    value = matrix(1, fraction + 0.5) ' ROUND: fraction
    value = matrix(fraction + 0.5, 1) ' ROUND: fraction
    value = matrix(fraction + 0.5, fraction + 0.5) ' ROUND: fraction@1, fraction@2
    value = storage_pointer[fraction + 0.5] ' ROUND: fraction
    For first_index As Long = fraction + 0.5 To 10 ' ROUND: fraction
    Next first_index
    For limit_index As Long = 0 To fraction + 0.5 ' ROUND: fraction
    Next limit_index
    For step_index As Long = 0 To 10 Step fraction + 0.5 ' ROUND: fraction
    Next step_index
    Dim initialized(0 To 1) As Long = {fraction + 0.5, 1} ' ROUND: fraction
    Dim record As Storage = Type<Storage>(fraction + 0.5) ' ROUND: fraction
    Static remembered As Long = 0.25 + 0.5 ' ROUND: 0.25
    text = Chr(CLng(fraction + 0.5)) ' ROUND: CLng
    value = values(CLng(fraction + 0.5)) ' ROUND: CLng
End Sub
' end of rounding_destinations.bas
