/'
    Project: fb-linter macro-branch fixtures
    -----------------------------------------

    File: test_macro_multiple_statements_if.bas

    Purpose:

        Verify that simple multi-statement #macro expansions are recognized
        only when invoked as a same-line If branch body.

    Responsibilities:

        - cover the escaping second-statement case
        - exclude single-statement macros and block If bodies
        - ignore matching text in comments and string literals

    This file intentionally does NOT contain:

        - production application behavior
        - external dependencies
'/

#lang "fb"

#macro BumpTwo(firstValue, secondValue)
    firstValue += 1
    secondValue += 1
#endmacro

#macro BumpOne(value)
    value += 1
#endmacro

Dim As Integer firstValue
Dim As Integer secondValue

If 0 Then BumpTwo(firstValue, secondValue) ' EXPECT: FBL-PP-003
If 0 Then BumpOne(firstValue)
If firstValue = 0 Then BumpOne(firstValue) Else BumpTwo(firstValue, secondValue) ' EXPECT: FBL-PP-003

If 0 Then
    BumpTwo(firstValue, secondValue)
End If

' If 0 Then BumpTwo(firstValue, secondValue)
Print "If 0 Then BumpTwo(firstValue, secondValue)"
Print firstValue; ","; secondValue

' end of test_macro_multiple_statements_if.bas
