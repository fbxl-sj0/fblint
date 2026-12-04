' Project: fb-linter macro-precedence fixtures
' -------------------------------------------
'
' File: test_macro_parentheses_safe.bas
'
' Purpose:
'
'     Exercise parenthesized expression macros and statement macros that
'     should not be treated as unprotected expression replacements.
'
' Responsibilities:
'
'     - cover fully parenthesized object-like and function-like macros
'     - cover a normal function-call argument
'     - cover a multiline statement macro
'
' This file intentionally does NOT contain:
'
'     - runtime behavior
'     - compiler-specific macro expansion tricks
'
#lang "fb"

#define SAFE_SUM(left_value, right_value) ((left_value) + (right_value))
#define SAFE_CONSTANT (10 * 2)
#define SAFE_CALL(value) Abs(value)

#macro PRINT_TWICE(value)
    Print value
    Print value
#endmacro

' end of test_macro_parentheses_safe.bas
