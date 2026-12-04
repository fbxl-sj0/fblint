' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_implicit_variable_type_qb.bas
'
' Purpose:
'
'     Verify compiler-confirmed type inference under the QB dialect.
'
' Responsibilities:
'
'     - cover module and procedure-local untyped DIM scalars
'     - reject explicit and suffix-typed declarations
'
' This file intentionally does NOT contain:
'
'     - FreeBASIC fblite or deprecated dialect behavior
'     - compiler-incompatible declarations

#lang "qb"

Dim implicitModuleValue ' EXPECT: FBL-DECL-021
Dim explicitModuleValue As Integer
Dim suffixedModuleValue%

Sub CheckLocalValues()
    Dim implicitLocalValue ' EXPECT: FBL-DECL-021
    Dim explicitLocalValue As Integer
    Dim suffixedLocalValue%

    Print implicitLocalValue, explicitLocalValue, suffixedLocalValue
End Sub

Call CheckLocalValues
Print implicitModuleValue, explicitModuleValue, suffixedModuleValue

' end of test_implicit_variable_type_qb.bas
