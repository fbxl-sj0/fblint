' Project: fb-linter macro-evaluation fixtures
' --------------------------------------------
'
' File: test_macro_repeated_side_effects_safe.bas
'
' Purpose:
'
'     Exercise repeated macro parameters with stable values and a known-pure
'     intrinsic call, which should remain free of side-effect warnings.
'
' Responsibilities:
'
'     - cover repeated substitution of a variable
'     - cover repeated substitution of Abs()
'
' This file intentionally does NOT contain:
'
'     - external dependencies
'     - state-changing function calls
'
#lang "fb"

Function NextValue() As Integer
    Static As Integer Value
    Value += 1
    Return Value
End Function

#define DOUBLE_VALUE(value) ((value) + (value))
#define ONCE_VALUE(value) (value)
#define QUOTE_TWICE(value) (__FB_QUOTE__(value) & __FB_QUOTE__(value))

#macro PRINT_NAME_TWICE(value)
    Print #value
    Print #value
#endmacro

Dim As Integer SampleValue = 10
Print DOUBLE_VALUE(SampleValue)
Print DOUBLE_VALUE(Abs(SampleValue))
Print ONCE_VALUE(NextValue())
Print QUOTE_TWICE(NextValue())
PRINT_NAME_TWICE(NextValue())

' end of test_macro_repeated_side_effects_safe.bas
