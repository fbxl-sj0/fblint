' Project: FBLint regression fixtures
' -----------------------------------
'
' File: test_boolean_constant_result_safe.bas
'
' Purpose:
'
'     Distinguish constant Boolean outcomes from non-Boolean bitwise masks.
'
' Responsibilities:
'
'     - identify constant results without claiming calls can be removed
'     - support shared/static annihilators without equating repeated loads
'     - retain non-normalized integer bitwise operands
'
' This file intentionally does NOT contain:
'
'     - automatic rewrites or discarded operand side effects
'     - compiler-less rule expectations

#lang "fb"

' FB-LINTER: DISABLE-NEXT-LINE FBL301 REASON: this fixture verifies shared operands are excluded.
Dim Shared SharedFlag As Boolean

Function SideEffectFlag(ByRef CallCount As Integer) As Boolean
    CallCount += 1
    Return True
End Function

Sub CheckBooleanConstantResultBoundaries(ByVal Flag As Boolean, _
    ByRef CallCount As Integer)

    Dim As Boolean Result
    Dim As Integer NumericFlag
    Static As Boolean PersistentFlag

    Result = NumericFlag And False
    Result = NumericFlag Or True
    Result = SideEffectFlag(CallCount) And False ' EXPECT: FBL-BOOL-023
    Result = SideEffectFlag(CallCount) Or True ' EXPECT: FBL-BOOL-023
    Result = SharedFlag And False ' EXPECT: FBL-BOOL-023
    Result = PersistentFlag Or True ' EXPECT: FBL-BOOL-023
    Result = Flag AndAlso False ' EXPECT: FBL-BOOL-023
    Result = False AndAlso SideEffectFlag(CallCount) ' EXPECT: FBL-BOOL-023
    Result = Flag OrElse True ' EXPECT: FBL-BOOL-023
    Result = True OrElse SideEffectFlag(CallCount) ' EXPECT: FBL-BOOL-023

    If Result Then Result = False
End Sub

' end of test_boolean_constant_result_safe.bas
