' Project: fb-linter regression fixtures
' ---------------------------------------
'
' File: test_implicit_function_result_qb.bas
'
' Purpose:
'
'     Exercise result-type advice using QB dialect function suffix rules.
'
' Responsibilities:
'
'     - report an omitted legacy result type
'     - recommend only syntax accepted by QB mode
'
' This file intentionally does NOT contain:
'
'     - modern FreeBASIC syntax
'     - application behavior
'
' FB-LINTER: DISABLE-NEXT-LINE FBL-OPT-008 REASON: this fixture isolates QB result-type syntax.
#lang "qb"

Function ImplicitQbResult(ByVal value%) ' EXPECT: FBL-DECL-020
    ImplicitQbResult = value
End Function

Function ExplicitQbSuffix%(ByVal value%)
    ExplicitQbSuffix = value
' FB-LINTER: DISABLE-NEXT-LINE FBL-RET-001 REASON: this fixture isolates the QB function-name assignment form.
End Function

Print ImplicitQbResult(1), ExplicitQbSuffix(2)

' end of test_implicit_function_result_qb.bas
