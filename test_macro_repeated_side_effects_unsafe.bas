' Project: fb-linter macro-evaluation fixtures
' --------------------------------------------
'
' File: test_macro_repeated_side_effects_unsafe.bas
'
' Purpose:
'
'     Exercise macro parameters that are expanded more than once when the
'     caller supplies a function call with observable state changes.
'
' Responsibilities:
'
'     - cover repeated substitution in a function-like #define
'     - cover repeated substitution in a multiline #macro
'
' This file intentionally does NOT contain:
'
'     - external dependencies
'     - timing-dependent behavior
'
#lang "fb"

Function NextValue() As Integer
    Static As Integer Value
    Value += 1
    Return Value
End Function

#define DOUBLE_VALUE(value) ((value) + (value))

#macro PRINT_TWICE(value)
    Print value
    Print value
#endmacro

Print DOUBLE_VALUE(NextValue())
PRINT_TWICE(NextValue())

' end of test_macro_repeated_side_effects_unsafe.bas
