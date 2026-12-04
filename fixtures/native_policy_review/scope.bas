' Project: Similar-name qualification
' File: scope.bas
' Purpose: Exercise native declarations and lexical lifetimes.
' Responsibilities: Real body formals, inner scopes and later declarations.
' This file intentionally does NOT run external APIs or assert lint results.
#lang "fb"
Declare Sub Review(ByVal prototype_name As Long, ByVal other_prototype As Long)
Sub Review(ByVal checked_exp As Long, ByVal checked_eap As Long)
    Dim orange As Long
    Dim ornange As Long
    Scope
        Dim nested_value As Long
        Dim nested_vxlue As Long
    End Scope
    Scope
        Dim sibling_vxlue As Long
    End Scope
    Dim sibling_value As Long
    Static persistent_value As Long
    Static persistent_vxlue As Long
    For counter_value As Long = 0 To 1
        Dim counter_vxlue As Long
    Next counter_value
End Sub
' end of scope.bas
