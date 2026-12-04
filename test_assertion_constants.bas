' Project: fb-linter regression tests
' ----------------------------------
'
' File: test_assertion_constants.bas
'
' Purpose:
'
'     Exercise constant-condition detection for FreeBASIC assertions.
'
' Responsibilities:
'
'     - report compiler-confirmed literal, named, and folded conditions
'     - ignore comments and strings without treating them as assertions
'     - check typed Boolean comparisons inside assertion macro arguments
'
' This file intentionally does NOT contain:
'
'     - runtime assertion checks
'     - tests for compile-time #assert directives

#lang "fb"

Const NamedFalse As Boolean = False
Declare Function GetBooleanFlag() As Boolean

Sub CheckAssertionConstants()
    Assert(True) ' EXPECT: FBL-TEST-006
    Assert(False) ' EXPECT: FBL-TEST-006
    Assert(0) ' EXPECT: FBL-TEST-006
    Assert(1) ' EXPECT: FBL-TEST-006
    Assert(-1) ' EXPECT: FBL-TEST-006
    Assert(&H20) ' EXPECT: FBL-TEST-006
    Assert(((0))) ' EXPECT: FBL-TEST-006
    AssertWarn(False) ' EXPECT: FBL-TEST-006
    AssertWarn(-1) ' EXPECT: FBL-TEST-006
    Assert(NamedFalse) ' EXPECT: FBL-TEST-006
    Assert(0 = 0) ' EXPECT: FBL-TEST-006
    Assert(0 + 1) ' EXPECT: FBL-TEST-006
    Print "Assert(FALSE)"
    ' Assert(FALSE)
End Sub

' The enabled compiler query retains typed conditions even when the normal
' build removes builtin assertion expressions from its runtime AST.
Sub CheckBooleanAssertions(ByVal Flag As Boolean, ByVal Other As Boolean, _
    ByVal Number As Integer)
    Assert(Flag = True) ' EXPECT: FBL-BOOL-014
    Assert(Flag = False) ' EXPECT: FBL-BOOL-014
    Assert(True = Flag) ' EXPECT: FBL-BOOL-014
    Assert(False = Flag) ' EXPECT: FBL-BOOL-014
    Assert(Flag <> True) ' EXPECT: FBL-BOOL-014
    Assert(Flag <> False) ' EXPECT: FBL-BOOL-014
    Assert(True <> Flag) ' EXPECT: FBL-BOOL-014
    Assert(False <> Flag) ' EXPECT: FBL-BOOL-014
    AssertWarn(Other = True) ' EXPECT: FBL-BOOL-014
    AssertWarn(Other = False) ' EXPECT: FBL-BOOL-014

    ' Integer operands stay quiet; Boolean results and folded constants are typed.
    Assert(Number = True)
    Assert(Flag = Number)
    Assert(GetBooleanFlag() = True) ' EXPECT: FBL-BOOL-014
    Assert(Flag = (True Or False)) ' EXPECT: FBL-BOOL-014
    Assert(Flag)
End Sub

Function GetBooleanFlag() As Boolean
    Return True
End Function

' end of test_assertion_constants.bas
