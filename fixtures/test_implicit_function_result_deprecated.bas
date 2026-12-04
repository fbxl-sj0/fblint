' Project: fb-linter regression fixtures
' ---------------------------------------
'
' File: test_implicit_function_result_deprecated.bas
'
' Purpose:
'
'     Exercise compiler-backed result-type advice in deprecated mode.
'
' Responsibilities:
'
'     - report a simple function with no explicit result type
'     - preserve a typed function result
'
' This file intentionally does NOT contain:
'
'     - modern-fb-only syntax
'     - application behavior
'
#lang "deprecated"

Function ImplicitDeprecatedResult() ' EXPECT: FBL-DECL-020
    Return 3
End Function

Function ExplicitDeprecatedResult() As Integer
    Return 6
End Function

Print ImplicitDeprecatedResult(), ExplicitDeprecatedResult()

' end of test_implicit_function_result_deprecated.bas
