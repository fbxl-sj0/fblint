' Project: fb-linter regression fixtures
' File: test_binding_budgets.bas
' Purpose: Distinguish body locals from formal-plus-local state.
' Responsibilities: Unused locals, scopes, arrays, constants and expansions.
' This file intentionally does NOT test argument-size policy.
#lang "fb"
#define EXPANDED_LOCAL Dim expandedState As Integer
Dim Shared moduleState As Integer

Sub AtLocalLimit(ByVal supplied As Integer) ' EXPECT-HEADER: FBL-DESIGN-007@BODY
    Dim first As Integer, second As Integer, third As Integer, fourth As Integer
    Dim fifth As Integer, sixth As Integer, seventh As Integer, eighth As Integer
    Dim ninth As Integer, tenth As Integer
    Static eleventh As Integer
    Dim values(0 To 3) As Integer
    Const limit = 3
    EXPANDED_LOCAL
    For counter As Integer = 1 To limit
    Next
End Sub
Sub AboveLocalLimit(ByVal supplied As Integer) ' EXPECT-HEADER: FBL-DESIGN-001,FBL-DESIGN-007@BODY
    Dim first As Integer, second As Integer, third As Integer, fourth As Integer
    Dim fifth As Integer, sixth As Integer, seventh As Integer, eighth As Integer
    Dim ninth As Integer, tenth As Integer
    Static eleventh As Integer
    Dim values(0 To 3) As Integer
    Const limit = 3
    EXPANDED_LOCAL
    Scope
        Dim scopedState As Integer
    End Scope
    For counter As Integer = 1 To limit
    Next
End Sub
Sub IgnoredFormals(ByVal _unused As Integer, ByVal IGNORED_value As Integer, ByVal UNUSED_value As Integer)
    Dim first As Integer, second As Integer, third As Integer, fourth As Integer
    Dim fifth As Integer, sixth As Integer, seventh As Integer, eighth As Integer
    Dim ninth As Integer, tenth As Integer, eleventh As Integer, twelfth As Integer
    Dim thirteenth As Integer, fourteenth As Integer, fifteenth As Integer
End Sub
Sub UnderscoreLocalIsNotIgnored()
    Dim first As Integer, second As Integer, third As Integer, fourth As Integer
    Dim fifth As Integer, sixth As Integer, seventh As Integer, eighth As Integer
    Dim ninth As Integer, tenth As Integer, eleventh As Integer, twelfth As Integer
    Dim thirteenth As Integer, fourteenth As Integer, fifteenth As Integer
    Dim _discard As Integer ' EXPECT-HEADER: FBL-DESIGN-001,FBL-DESIGN-007@BODY
End Sub
Function ResultStorage() As Integer
    Dim first As Integer, second As Integer, third As Integer, fourth As Integer
    Dim fifth As Integer, sixth As Integer, seventh As Integer, eighth As Integer
    Dim ninth As Integer, tenth As Integer, eleventh As Integer, twelfth As Integer
    Dim thirteenth As Integer, fourteenth As Integer, fifteenth As Integer
    ResultStorage = moduleState
End Function
Sub LocalTypeName() ' EXPECT-HEADER: FBL-DESIGN-007@BODY
    Dim first As Integer, second As Integer, third As Integer, fourth As Integer
    Dim fifth As Integer, sixth As Integer, seventh As Integer, eighth As Integer
    Dim ninth As Integer, tenth As Integer, eleventh As Integer, twelfth As Integer
    Dim thirteenth As Integer, fourteenth As Integer, fifteenth As Integer
    Type LocalItem
        field As Integer
    End Type
End Sub
Sub LocalAliasName() ' EXPECT-HEADER: FBL-DESIGN-007@BODY
    Dim first As Integer, second As Integer, third As Integer, fourth As Integer
    Dim fifth As Integer, sixth As Integer, seventh As Integer, eighth As Integer
    Dim ninth As Integer, tenth As Integer, eleventh As Integer, twelfth As Integer
    Dim thirteenth As Integer, fourteenth As Integer, fifteenth As Integer
    Type LocalAlias As Integer
End Sub
' end of test_binding_budgets.bas
