' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_ambiguous_names.bas
'
' Purpose:
'
'     Exercise compiler-confirmed ambiguous identifier diagnostics and
'     their symbol-class boundaries.
'
' Responsibilities:
'
'     - require findings for ambiguous values, procedures, and types
'     - keep namespace, field, alias, comment, and string names quiet
'
' This file intentionally does NOT contain:
'
'     - lint implementation logic
'     - compiler-side semantic model code
'
#lang "fb"

Namespace values
    Dim l As Long ' EXPECT: FBL-NAME-001
End Namespace

Namespace constants
    Const O As Long = 1 ' EXPECT: FBL-NAME-001
End Namespace

Sub O(ByVal I As Long) ' EXPECT: FBL-NAME-001 EXPECT-PROC: FBL-NAME-003
    Print "I L O"
End Sub

Type L ' EXPECT: FBL-NAME-002
    I As Long
End Type

Type BaseType
    BaseValue As Long
End Type

Type I Extends BaseType ' EXPECT: FBL-NAME-002
    ClassValue As Long
End Type

Enum EnumName
    EnumValue
End Enum

Namespace namespacedValues
    Dim descriptiveValue As Long
End Namespace

Namespace procedures
    Function l() As Long ' EXPECT-PROC: FBL-NAME-003
        Return 0
    End Function
End Namespace

Type AliasName As Long

' I, L, and O in comments and strings are not declaration findings.
' end of test_ambiguous_names.bas
