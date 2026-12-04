' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_implicit_procedure_visibility_qb.bas
'
' Purpose:
'
'     Ensure the visibility check does not suggest unavailable QB modifiers.
'
' Responsibilities:
'
'     - provide a compiler-confirmed unqualified QB Sub
'
' This file intentionally does NOT contain:
'
'     - a selectable visibility diagnostic
'     - modern dialect syntax
'
' FB-LINTER: DISABLE-NEXT-LINE FBL-OPT-008 REASON: this fixture isolates QB visibility syntax.
#lang "qb"

' FB-LINTER: DISABLE-NEXT-LINE FBL-METH-001 REASON: empty body keeps this visibility fixture focused.
Sub QbDefaultProcedure
End Sub

' end of test_implicit_procedure_visibility_qb.bas
