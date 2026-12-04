' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_boolean_parameter_defaults_qb.bas
'
' Purpose:
'
'     Verify the Boolean default mapping uses QB's compiler-resolved
'     __TRUE and __FALSE constant spellings.
'
' Responsibilities:
'
'     - cover both QB Boolean constants on a non-Boolean formal
'     - reject a named constant that aliases a Boolean constant
'
' This file intentionally does NOT contain:
'
'     - external dependencies
'     - runtime output assertions

#lang "qb"
Option Private

Const QbEnabled = __TRUE

Sub QbBooleanDefaults(ByVal trueDefault As Integer = __TRUE, ByVal falseDefault As Integer = __FALSE) ' EXPECT: FBL-API-010 x2
    Print trueDefault, falseDefault
End Sub

Sub QbNamedDefault(ByVal mode As Integer = QbEnabled)
    Print mode
End Sub

' end of test_boolean_parameter_defaults_qb.bas
