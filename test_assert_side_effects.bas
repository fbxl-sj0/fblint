' Project: fb-linter regression tests
' ----------------------------------
'
' File: test_assert_side_effects.bas
'
' Purpose:
'
'     Exercise side-effect detection in Assert and AssertWarn arguments.
'
' Responsibilities:
'
'     - review selected calls without the compiler clone-safe contract
'     - ignore side effects in later statements, strings, and comments
'
' This file intentionally does NOT contain:
'
'     - a build configuration that enables runtime assertions
'     - test execution or production application behavior

#lang "fb"

Function Side_Effect() As Integer
    Function = 1
End Function

Function StatefulCounter() As Integer
    Static counterState As Integer
    counterState += 1
    Function = counterState
End Function

Function LocalCounter() As Integer
    Dim localValue As Integer
    localValue += 1
    Function = localValue
End Function

Function ReadStaticState() As Integer
    Static retainedValue As Integer
    Function = retainedValue
End Function

Function OverloadedCounter Overload(ByVal stepValue As Integer) As Integer
    Static overloadedState As Integer
    overloadedState += stepValue
    Function = overloadedState
End Function

Function OverloadedCounter Overload(ByVal stepValue As Double) As Integer
    Function = CInt(stepValue)
End Function

Function Ready() As Integer
    Function = 1
End Function

Sub CheckAssertions()
    Randomize Timer  ' Seed the asserted Rnd call in this fixture. FB-LINTER: DISABLE-LINE FBL-NUM-012
    ' Source bodies do not establish the compiler clone-safe call contract.
    Assert(StatefulCounter()) ' EXPECT: FBL-TEST-001
    Assert(Side_Effect()) ' EXPECT: FBL-TEST-001
    Assert(LocalCounter()) ' EXPECT: FBL-TEST-001
    Assert(ReadStaticState()) ' EXPECT: FBL-TEST-001
    Assert(OverloadedCounter(1)) ' EXPECT: FBL-TEST-001
    Assert(OverloadedCounter(1.0)) ' EXPECT: FBL-TEST-001
    Assert(Rnd()) ' EXPECT: FBL-TEST-001
    AssertWarn(Rnd()) ' EXPECT: FBL-TEST-001

    Assert(Ready()) ' EXPECT: FBL-TEST-001

    Assert(True) : Shell "echo side effect outside assertion"
    Assert(True) : Rnd()
    Assert(True) : StatefulCounter()
    Assert(True) ' StatefulCounter()
    Print "Assert(Side_Effect())"
End Sub

' end of test_assert_side_effects.bas
