' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_boolean_positional_parameters.bas
'
' Purpose:
'
'     Verify that FBL-API-009 reports compiler-confirmed scalar Boolean
'     parameters in original definitions and prototypes.
'
' Responsibilities:
'
'     - cover direct and aliased Boolean scalar parameters
'     - verify locations across continued declarations
'     - exclude pointers, arrays and non-Boolean parameters
'
' This file intentionally does NOT contain:
'
'     - external dependencies
'     - runtime output assertions

#lang "fb"

Private Type BooleanValue As Boolean

Private Sub SetEnabled(ByVal enabled As Boolean) ' EXPECT: FBL-API-009
    If enabled Then Print "enabled"
End Sub

Private Sub SetByReference(ByRef selected As Boolean) ' EXPECT: FBL-API-009
    If selected Then Print "selected"
End Sub

Private Sub SetAliased(ByVal active As BooleanValue) ' EXPECT: FBL-API-009
    If active Then Print "active"
End Sub

Private Sub SetOptional(ByVal visible As Boolean = False) ' EXPECT: FBL-API-009
    If visible Then Print "visible"
End Sub

Private Sub SetContinued( _
    ByVal caption As String, _
    ByVal enabled As Boolean) ' EXPECT: FBL-API-009
    If enabled Then Print caption
End Sub

Private Sub SetTwoStates( _
    ByVal active As Boolean, ByVal visible As Boolean) ' EXPECT: FBL-API-009 x2
    If active AndAlso visible Then Print "both"
End Sub

Private Sub IgnoreNonBoolean(ByVal mode As Integer = True)
    If mode <> 0 Then Print mode
End Sub

Private Sub IgnoreNonScalar(ByVal flagPointer As Boolean Ptr, _
    flags() As Boolean)
    If flagPointer <> 0 AndAlso flags(0) Then Print "flagged"
End Sub

Declare Sub PrototypeOnly(ByVal enabled As Boolean) ' EXPECT: FBL-API-009

Private Function BooleanResult(ByVal value As Integer) As Boolean
    Return value <> 0
End Function

' end of test_boolean_positional_parameters.bas
