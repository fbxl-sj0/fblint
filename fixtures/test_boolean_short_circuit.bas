/'
    Project: FBLint regression fixtures
    -----------------------------------

    File: test_boolean_short_circuit.bas

    Purpose:

        Exercise the compiler-backed Boolean eager-evaluation check.

    Responsibilities:

        - report Boolean And/Or with a proved safe right-side value
        - keep RHS calls, ByRef aliases and non-Boolean operations quiet

    This file intentionally does NOT contain:

        - overloaded Boolean operators
        - multi-line Boolean expressions
'/

#lang "fb"

Dim Shared globalFlag As Boolean
Const fixedFlag As Boolean = True

Function IsReady() As Boolean
    Return True
End Function

Function CheckValues(ByVal leftValue As Boolean, _
    ByVal rightValue As Boolean) As Boolean

    Dim localValue As Boolean = rightValue
    Dim result As Boolean

    result = leftValue And localValue ' EXPECT: FBL-NUM-007
    result = leftValue Or localValue ' EXPECT: FBL-NUM-007
    result = leftValue And rightValue ' EXPECT: FBL-NUM-007
    result = IsReady() And localValue ' EXPECT: FBL-NUM-007
    result = leftValue And fixedFlag ' EXPECT: FBL-NUM-007
    result = leftValue AndAlso localValue
    result = leftValue OrElse localValue
    If leftValue And localValue Then result = True ' EXPECT: FBL-NUM-007
    result = leftValue And IsReady()
    result = leftValue And (rightValue = IsReady())
    result = leftValue And globalFlag ' EXPECT: FBL-NUM-007
    result = leftValue Or fixedFlag ' EXPECT: FBL-NUM-007
    result = leftValue Xor fixedFlag
    result = leftValue Eqv fixedFlag
    result = leftValue Imp fixedFlag

    Return result
End Function

Function CheckByRef(ByVal leftValue As Boolean, _
    ByRef rightValue As Boolean) As Boolean

    Return leftValue And rightValue
End Function

Function CheckNumericBits(ByVal boolCountLeft As Integer, _
    ByVal boolCountRight As Integer) As Integer

    Return boolCountLeft And boolCountRight
End Function

/' end of test_boolean_short_circuit.bas '/
