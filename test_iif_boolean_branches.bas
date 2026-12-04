' Project: FBLint regression fixtures
' -----------------------------------
'
' File: test_iif_boolean_branches.bas
'
' Purpose:
'
'     Verify compiler-backed simplification of Boolean IIf branches.
'
' Responsibilities:
'
'     - cover direct and negated Boolean conditions
'     - preserve evaluation when the condition calls a function
'     - handle compound conditions, nested calls, and quoted commas
'
' This file intentionally does NOT contain:
'
'     - compiler-less rule expectations
'     - non-Boolean result branches

#lang "fb"

Function NextBoolean(ByRef CallCount As Integer) As Boolean
    CallCount += 1
    Return (CallCount Mod 2) = 1
End Function

Function ContainsDelimiter(ByRef Text As String) As Boolean
    Return InStr(Text, ",") > 0
End Function

Sub CheckIifBooleanBranches()
    Dim As Boolean Flag
    Dim As Boolean OtherFlag
    Dim As Boolean Result
    Dim As Integer CallCount
    Dim As Integer NumericFlag

    Result = IIf(Flag, True, False) ' EXPECT: FBL-BOOL-024
    Result = IIf(Flag, False, True) ' EXPECT: FBL-BOOL-024
    Result = IIf(Flag AndAlso OtherFlag, True, False) ' EXPECT: FBL-BOOL-024
    Result = IIf(Flag AndAlso ContainsDelimiter("left,right"), True, False) ' EXPECT: FBL-BOOL-024
    Result = IIf(NextBoolean(CallCount), False, True) ' EXPECT: FBL-BOOL-024
    Result = IIf(NumericFlag, True, False) ' EXPECT: FBL-BOOL-024
    Result = IIf(Flag, Not False, False) ' EXPECT: FBL-BOOL-024

    If Result Then CallCount += 1
End Sub

' end of test_iif_boolean_branches.bas
