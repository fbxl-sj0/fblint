' Project: fb-linter macro-precedence fixtures
' -------------------------------------------
'
' File: test_macro_parentheses_unsafe.bas
'
' Purpose:
'
'     Exercise unsafe FreeBASIC macro replacement expressions whose
'     precedence can change when callers pass compound expressions.
'
' Responsibilities:
'
'     - cover missing argument parentheses
'     - cover an unparenthesized object-like expression macro
'
' This file intentionally does NOT contain:
'
'     - runtime behavior
'     - compiler-specific macro expansion tricks
'
#lang "fb"

#define UNSAFE_SUM(left_value, right_value) left_value + right_value
#define UNSAFE_CONSTANT 10 * 2
#define SAFE_SUM(left_value, right_value) ((left_value) + (right_value))
#define SAFE_CALL(value) Abs(value)

' end of test_macro_parentheses_unsafe.bas
