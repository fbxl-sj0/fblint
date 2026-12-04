' Project: fb-linter bidirectional context tests
' File: bidi_context_runner.bas
' Purpose: Exercise the production balancing helper with runtime bounds checks.
' Responsibilities: Context nesting, byte boundaries and compiler-value layouts.
' This file intentionally does NOT implement a second balancing algorithm.
#Lang "fb"
#Include Once "../../src/fb_linter_bidi_context.bi"

Sub CheckValue(ByRef ValueKind As String, ByRef ValueText As String, ByVal Expected As Integer)
    Dim As Integer Valid
    Dim As Integer Actual = BidiDecodedLiteral(ValueKind, ValueText, Valid)
    If Valid = 0 OrElse (Actual <> 0) <> (Expected <> 0) Then
        Print "Bidirectional value assertion failed."
        End 1
    End If
End Sub

' -------------------------------------------------------------------------
' Validated constant layouts and context transitions
' -------------------------------------------------------------------------

CheckValue "bytes", "E280AE", -1
CheckValue "bytes", "E280AEE280AC", 0
CheckValue "bytes", "E281A7E280AEE281A9", 0
CheckValue "bytes", "E281A7E280AEE280AC", -1
CheckValue "bytes", "E280AE00E280AC", 0
CheckValue "bytes", "00E280AE", -1
CheckValue "bytes", "E280AE0A", 0
CheckValue "bytes", "E280AEE280A9", 0
CheckValue "bytes", "E280AE0C", -1
CheckValue "bytes", "E280AEC285", -1
CheckValue "bytes", "FFE280AE", -1
CheckValue "bytes", "E280E280AE", -1
CheckValue "bytes", "E280", 0
CheckValue "bytes", "", 0
CheckValue "wide-units", "0000202E", -1
CheckValue "wide-units", "0000202E0000202C", 0
CheckValue "wide-units", "000020670000202E00002069", 0
CheckValue "wide-units", "0000202E000000000000202C", 0
CheckValue "wide-units", "0000D83D0000DE000000202E", -1
CheckValue "wide-units", "0001F6000000202E", -1
CheckValue "wide-units", "0000202E00002029", 0
CheckValue "wide-units", "0000202E00000085", -1
CheckValue "wide-units", "", 0

Dim As BidiContextState State
Dim As Integer Valid
If BidiDecodedLiteral("bytes", "F", Valid) <> 0 OrElse Valid <> 0 Then End 1
If BidiDecodedLiteral("wide-units", "0000202", Valid) <> 0 OrElse Valid <> 0 Then End 1
If BidiDecodedLiteral("signed", "8238", Valid) <> 0 OrElse Valid <> 0 Then End 1
If BidiUtf8ControlAt("x", 0) <> 0 OrElse BidiUtf8ControlAt("x", 2) <> 0 Then End 1

' Geometric growth and PDI removal of its enclosed embeddings are tested
' beyond the initial buffer and the source lexer's unrelated nesting bound.
For ContextIndex As Integer = 1 To 8192
    If BidiAdvanceContext(State, &H2067) = 0 OrElse BidiAdvanceContext(State, &H202E) = 0 Then End 1
Next ContextIndex
For ContextIndex As Integer = 1 To 8192
    If BidiAdvanceContext(State, &H2069) = 0 Then End 1
Next ContextIndex
If State.Depth <> 0 OrElse State.LastIsolate <> 0 Then End 1
For ResetValue As Integer = 9 To 31
    Select Case ResetValue
    Case 9, 10, 11, 13, 28 To 31
        If BidiAdvanceContext(State, &H202E) = 0 Then End 1
        If BidiAdvanceContext(State, CULng(ResetValue)) = 0 OrElse State.Depth <> 0 Then End 1
    End Select
Next ResetValue
State.Depth = -1
If BidiAdvanceContext(State, &H202E) <> 0 Then End 1
BidiResetContext State
State.LastIsolate = 1
If BidiAdvanceContext(State, &H2069) <> 0 Then End 1
BidiResetContext State
Print "Bidirectional context unit checks passed."
' end of bidi_context_runner.bas
