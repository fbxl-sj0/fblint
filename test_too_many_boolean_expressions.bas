' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_too_many_boolean_expressions.bas
'
' Purpose:
'
'     Verify compiler-backed counting of Boolean expressions in nested
'     If and ElseIf conditions.
'
' Responsibilities:
'
'     - check the five-expression default and configured thresholds
'     - cover And, Or, AndAlso, OrElse, and mixed Boolean chains
'     - recurse through grouped Boolean operators, but not integer masks
'
' This file intentionally does NOT contain:
'
'     - runtime behavior for the branch bodies
'     - compiler-less positive expectations

#lang "fb"

Sub CheckBooleanConditionComplexity(ByVal a As Boolean, ByVal b As Boolean, _
    ByVal c As Boolean, ByVal d As Boolean, ByVal e As Boolean, _
    ByVal f As Boolean, ByVal maskValue As Integer)

    If a And b And c And d And e And f Then ' EXPECT: FBL-DESIGN-002
        Print "and chain"
    End If

    If a Or b Or c Or d Or e Or f Then ' EXPECT: FBL-DESIGN-002
        Print "or chain"
    End If

    If a And b Or c And d Or e And f Then ' EXPECT: FBL-DESIGN-002
        Print "mixed chain"
    End If

    If a AndAlso b AndAlso c AndAlso d AndAlso e AndAlso f Then ' EXPECT: FBL-DESIGN-002
        Print "short-circuit chain"
    End If

    If a OrElse b OrElse c OrElse d OrElse e OrElse f Then ' EXPECT: FBL-DESIGN-002
        Print "short-circuit alternative chain"
    End If

    If a And b And c And d Then ' CUSTOM: FBL-DESIGN-002
        Print "configured threshold"
    End If

    If a And b And c And d And e Then ' CUSTOM: FBL-DESIGN-002
        Print "at default threshold"
    End If

    If a And b And c Then
        Print "at configured threshold"
    End If

    If (maskValue And &H0F) <> 0 And a And b And c Then ' CUSTOM: FBL-DESIGN-002
        Print "bitwise mask is not a Boolean expression"
    End If

    If (a Or b) And c And d And e And f Then ' EXPECT: FBL-DESIGN-002
        Print "nested group contributes its Boolean clauses"
    End If

    If a Then
        Print "initial branch"
    ElseIf a Or b Or c Or d Or e Or f Then ' EXPECT: FBL-DESIGN-002
        Print "elseif chain"
    End If
End Sub

' end of test_too_many_boolean_expressions.bas
