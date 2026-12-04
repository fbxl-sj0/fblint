' Project: FBLint regression fixtures
' -----------------------------------
'
' File: test_redundant_boolean_identity_safe.bas
'
' Purpose:
'
'     Keep non-identity expressions quiet and verify a nested neutral operand.
'
' Responsibilities:
'
'     - retain side effects in annihilator expressions
'     - reject numeric and non-Boolean operands
'
' This file intentionally does NOT contain:
'
'     - runtime test harness logic
'     - compiler-less rule expectations

#lang "fb"

Function SideEffectFlag(ByRef CallCount As Integer) As Boolean
    CallCount += 1
    Return True
End Function

Sub CheckBooleanIdentityBoundaries(ByVal Flag As Boolean, _
    ByRef CallCount As Integer)

    Dim As Boolean Result
    Dim As Integer NumericFlag

    Result = SideEffectFlag(CallCount) And False
    Result = SideEffectFlag(CallCount) Or True
    Result = SideEffectFlag(CallCount) AndAlso False
    Result = SideEffectFlag(CallCount) OrElse True
    Result = False AndAlso SideEffectFlag(CallCount)
    Result = True OrElse SideEffectFlag(CallCount)

    If Flag And False Then Result = True
    If Flag Or True Then Result = True
    If NumericFlag And True Then Result = True
    If NumericFlag Or False Then Result = True
    If NumericFlag And False Then Result = True
    If NumericFlag Or True Then Result = True
    Result = Flag And True AndAlso Flag ' EXPECT: FBL-BOOL-020
End Sub

Sub CheckMutableBooleanValue(ByVal Flag As Boolean)
    ' The built-in True name cannot be redeclared in this compiler. A mutable
    ' Boolean is still not a constant, even when its name suggests truth.
    Dim As Boolean TrueValue
    Dim As Boolean Result

    TrueValue = False
    Result = Flag And TrueValue
End Sub

' end of test_redundant_boolean_identity_safe.bas
