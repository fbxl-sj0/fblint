' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_multiple_declarations_fblite.bas
'
' Purpose:
'
'     Verify the semantic declaration rule respects the existing mixed-type
'     declaration diagnostic under the fblite dialect.
'
' Responsibilities:
'
'     - avoid duplicating FBL-DECL-001 and FBL104 in style mode
'     - allow explicit selection of FBL-DECL-016 independently
'
' This file intentionally does NOT contain:
'
'     - runtime test harness logic
'     - production application behavior

#lang "fblite"

Sub TestMixedMultipleDeclarations()
    Dim a = 1, b As Integer = 2 ' EXPECT: FBL-DECL-001 EXPECT: FBL104 EXPECT-SELECTED: FBL-DECL-016
    Print a, b
End Sub

' end of test_multiple_declarations_fblite.bas
