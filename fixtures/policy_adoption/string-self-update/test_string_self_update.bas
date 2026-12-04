' Project: fb-linter upstream audit
' File: test_string_self_update.bas
' Purpose: Exercise built-in String self-concatenation independently of loops.
' Responsibilities: Real typed assignments and distinct storage controls.
' This file intentionally does NOT execute foreign APIs or require linking.
#lang "fb"

Type TextRecord
    Value As String
End Type

Function SuffixText() As String
    Return ".suffix"
End Function

Sub CheckStrings(ByRef ResultText As String, ByRef OtherText As String, ByVal Position As Integer)
    Dim As TextRecord RecordText
    Dim As String Items(0 To 2)
    Dim As String Ptr TextPointer = @ResultText
    ResultText = ResultText + ".suffix" ' SELF: ResultText =
    ResultText = (ResultText) & OtherText ' SELF: ResultText =
    ResultText = ResultText + SuffixText() ' SELF: ResultText =
    ResultText = ResultText + (OtherText + "more") ' SELF: ResultText =
    RecordText.Value = RecordText.Value + OtherText ' SELF: RecordText.Value =
    Items(Position) = Items(Position) + OtherText ' SELF: Items(Position) =
    *TextPointer = *TextPointer + OtherText ' SELF: *TextPointer =
    If Position > 0 Then ResultText = ResultText + OtherText ' SELF: ResultText =
    For Index As Integer = 0 To 1
        ResultText = ResultText + OtherText ' SELF: ResultText =
    Next Index
    ResultText = _
        ResultText + OtherText ' SELF-PREV: ResultText =
    ResultText += OtherText
    ResultText = OtherText + ResultText
    ResultText = OtherText + ".suffix"
    ResultText = ResultText + OtherText + "more"
    Items(0) = Items(1) + OtherText
    Dim As String * 16 FixedText
    Dim As ZString * 16 ZeroText
    Dim As WString * 16 WideText
    FixedText = FixedText + OtherText
    ZeroText = ZeroText + OtherText
    WideText = WideText + WStr(OtherText)
End Sub

' end of test_string_self_update.bas
