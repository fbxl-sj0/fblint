' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_implicit_procedure_visibility_fblite.bas
'
' Purpose:
'
'     Check explicit visibility advice when Option Private changes the default.
'
' Responsibilities:
'
'     - report one compiler-confirmed implicitly private procedure
'     - preserve explicitly public and private procedure definitions
'
' This file intentionally does NOT contain:
'
'     - modern-fb-only syntax
'     - application behavior
'
#lang "fblite"

Option Private

' FB-LINTER: DISABLE-NEXT-LINE FBL-METH-001 REASON: empty body keeps this visibility fixture focused.
Sub DefaultPrivate() ' EXPECT: FBL-DECL-019
End Sub

' FB-LINTER: DISABLE-NEXT-LINE FBL-METH-001 REASON: empty body keeps this visibility fixture focused.
Public Sub ExplicitPublic()
End Sub

' FB-LINTER: DISABLE-NEXT-LINE FBL-METH-001 REASON: empty body keeps this visibility fixture focused.
Private Sub ExplicitPrivate()
End Sub

' end of test_implicit_procedure_visibility_fblite.bas
