' Project: fb-linter boxed local qualification
' File: boxed_union_control.bas
' Purpose: Exercise union exclusion and ordinary scalar allocation.
' Responsibilities: Keep physical allocation and cleanup sites explicit.
' This file intentionally does NOT test allocation failures.
Union UValue
    IntegerValue As Long
    FloatingValue As Single
End Union

Sub UnionValue()
    Dim Value As UValue Ptr = New UValue
    Value->IntegerValue = 5
    Print Value->IntegerValue
    Delete Value
End Sub

Sub ScalarValue()
    Dim Value As Long Ptr = New Long
    *Value = 5
    Print *Value
    Delete Value
End Sub
' end of boxed_union_control.bas
