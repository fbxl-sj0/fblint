' Project: fb-linter regression fixtures
' File: test_single_letter_scopes.bas
' Purpose: Prove lexical single-letter counting independently of I/L/O advice.
' Responsibilities: Parameters, siblings, shadowing, declaration order and loops.
' This file intentionally does NOT equate all locals in a procedure with one scope.
#lang "fb"
Sub RootNames(ByVal a As Integer, ByVal b As Integer) ' EXPECT: FBL-NAME-007@a
    Dim As Integer c, d, e
    Scope
        Dim As Integer f, g ' EXPECT: FBL-NAME-007@f
    End Scope
    Scope
        Dim a As Integer
    End Scope
End Sub
Sub SiblingNames(ByVal a As Integer, ByVal b As Integer, ByVal c As Integer)
    Scope
        Dim As Integer d, e ' EXPECT: FBL-NAME-007@d
    End Scope
    Scope
        Dim As Integer f, g ' EXPECT: FBL-NAME-007@f
    End Scope
End Sub
Sub LaterParentNames(ByVal a As Integer, ByVal b As Integer) ' EXPECT: FBL-NAME-007@a
    Scope
        Dim As Integer c, d
    End Scope
    Dim As Integer e, f, g
End Sub
Sub SameLineScopes(ByVal a As Integer, ByVal b As Integer) ' EXPECT: FBL-NAME-007@a
    Scope: Dim As Integer c, d: End Scope: Dim As Integer e, f, g
End Sub
Sub LoopNames(ByVal a As Integer, ByVal b As Integer, ByVal c As Integer)
    For d As Integer = 0 To 1
        Dim e As Integer ' EXPECT: FBL-NAME-007@e
    Next
End Sub
Sub LongNames(ByVal firstValue As Integer, ByVal secondValue As Integer)
    Dim As Integer _a, _b, longerValue
    Const c = 3
End Sub
' end of test_single_letter_scopes.bas
