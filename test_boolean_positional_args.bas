' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_boolean_positional_args.bas
'
' Purpose:
'
'     Verify that FBL-API-008 reports direct Boolean literals passed to
'     compiler-selected calls, independently of their formal types.
'
' Responsibilities:
'
'     - cover direct literal arguments to Function and Sub procedures
'     - ignore Boolean variables, computed expressions and omitted defaults
'     - keep diagnostics anchored to compiler-resolved procedure calls
'
' This file intentionally does NOT contain:
'
'     - external dependencies
'     - runtime output assertions

#lang "fb"

Private Sub SetWindowState(ByVal visible As Boolean, ByVal title As String)
    If visible Then Print title
End Sub

Private Function StateFromCode(ByVal stateCode As Integer) As Boolean
    Return stateCode <> 0
End Function

Private Function KeepVisibility(ByVal visible As Boolean) As Boolean
    Return visible
End Function

Private Sub SetNamedState(ByVal description As String, _
    ByVal enabled As Boolean)
    If enabled Then Print description
End Sub

Private Sub SetTwoBooleanStates(ByVal active As Boolean, _
    ByVal visible As Boolean)
    If active AndAlso visible Then Print "visible"
End Sub

Private Sub SetOptionalBoolean(ByVal mode As Integer = 0, _
    ByVal active As Boolean = False)
    If active Then Print mode
End Sub

Private Sub RecordInteger(ByVal value As Integer)
    If value <> 0 Then Print value
End Sub

Sub TestBooleanPositionalArguments()
    Dim As Boolean currentVisibility

    SetWindowState(True, "shown") ' EXPECT: FBL-API-008
    SetWindowState(False, "hidden") ' EXPECT: FBL-API-008
    SetWindowState(currentVisibility, "current")
    SetWindowState(StateFromCode(1), "computed")
    SetNamedState("ready ""now"", False", True) ' EXPECT: FBL-API-008
    SetTwoBooleanStates(True, False) ' EXPECT: FBL-API-008 x2
    SetOptionalBoolean(, True) ' EXPECT: FBL-API-008
    If KeepVisibility(True) Then Print "kept" ' EXPECT: FBL-API-008
    SetWindowState True, "parentheses may be omitted for Subs" ' EXPECT: FBL-API-008
    Print "SetWindowState(False, ""hidden"")"
    RecordInteger(True) ' EXPECT: FBL-API-008
End Sub

' end of test_boolean_positional_args.bas
