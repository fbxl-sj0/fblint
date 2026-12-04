' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_bool_to_int_branches.bas
'
' Purpose:
'
'     Check Boolean-to-integer branch simplification boundaries.
'
' Responsibilities:
'
'     - cover Boolean and numeric conditions returning opposite 1/0 values
'     - reject non-equivalent result values and extra actions
'
' This file intentionally does NOT contain:
'
'     - runtime probes or automatic source rewrites
'
#lang "fb"

Function BooleanIdentity(ByVal value As Boolean) As Boolean
    Return value
End Function

Function BooleanAsInteger(ByVal enabled As Boolean) As Integer
    If enabled Then ' EXPECT: FBL-BOOL-017
        Return 1
    Else
        Return 0
    End If
End Function

Function NegatedBooleanAsInteger(ByVal enabled As Boolean) As Integer
    If enabled Then ' EXPECT: FBL-BOOL-017
        Return 0
    Else
        Return 1
    End If
End Function

Function BooleanCallAsInteger(ByVal enabled As Boolean) As Integer
    If BooleanIdentity(enabled) Then ' EXPECT: FBL-BOOL-017
        Return 1
    Else
        Return 0
    End If
End Function

Function NumericTruthinessAsInteger(ByVal value As Integer) As Integer
    If value Then ' EXPECT: FBL-BOOL-017
        Return 1
    Else
        Return 0
    End If
End Function

Function IntegerComparisonAsInteger(ByVal value As Integer) As Integer
    If value <> 0 Then ' EXPECT: FBL-BOOL-017
        Return 1
    Else
        Return 0
    End If
End Function

Function SameIntegerBranches(ByVal enabled As Boolean) As Integer
    If enabled Then
        Return 1
    Else
        Return 1
    End If
End Function

Function NonBooleanIntegerBranches(ByVal enabled As Boolean) As Integer
    If enabled Then
        Return 2
    Else
        Return 0
    End If
End Function

Function IntegerBranchesWithExtraStatement(ByVal enabled As Boolean) As Integer
    If enabled Then
        Print enabled
        Return 1
    Else
        Return 0
    End If
End Function

' end of test_bool_to_int_branches.bas
