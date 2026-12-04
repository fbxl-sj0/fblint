' Project: fb-linter upstream audit
' File: declarations_modern.bas
' Purpose: Exercise native inference, aggregate field groups and existing resizes.
' Responsibilities: Explicit inference, hidden-field boundaries and safe source ownership.
' This file intentionally does NOT request source or ABI rewrites.
#Lang "fb"

Var inferred_first = 1, inferred_second = 2 ' TYPE: inferred_first,inferred_second; GROUP: Var
Dim typed_array() As Integer
ReDim typed_array(0 To 2)
ReDim created_first(0 To 2) As Integer, created_second(0 To 3) As Integer ' GROUP: ReDim
ReDim created_first(0 To 4), created_second(0 To 5)
Type FieldValues
    As Integer alpha, beta ' GROUP: As
    Dim As Integer gamma, delta ' GROUP: Dim
    field_array(0 To 1, 0 To 2) As Integer
    ReDim As Integer first_dynamic(Any), second_dynamic(Any) ' GROUP: ReDim
    Union
        As Integer union_first, union_second ' GROUP: As
    End Union
    bits : 3 As UInteger
End Type
Dim instance As FieldValues
ReDim instance.first_dynamic(0 To 2), instance.second_dynamic(0 To 3)

' end of declarations_modern.bas
