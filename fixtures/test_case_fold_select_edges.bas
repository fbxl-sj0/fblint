' Project: fb-linter case-folded SELECT qualification
' File: test_case_fold_select_edges.bas
' Purpose: Cover constant units, native binding, provenance and quiet boundaries.
' Responsibilities: Real grammar examples, not a duplicate matching algorithm.
' This file intentionally does NOT execute a runtime or alter locale.
#lang "fb"

Namespace FakeCase
    Function LCase(ByRef ValueText As Const String, ByVal Mode As Long) As String
        Return ValueText
    End Function
End Namespace

#Define FOLD_LOW(ValueText) LCase(ValueText, 1)
#Define BAD_PATTERN "BAD"
Const AsciiMode = 1

Sub CheckEdges(ByRef NarrowText As String, ByRef WideText As WString, ByRef UnicodeText As UString, ByVal Mode As Long)
    Select Case (FOLD_LOW(NarrowText))
    Case BAD_PATTERN ' BAD: BAD_PATTERN
    Case ("A" + "B") ' BAD: (
    Case Chr(65, 0, 66) ' BAD: Chr
    Case !"\0A" ' BAD: !"
    Case !"\xffa"
    End Select
    Select Case LCase(WideText, AsciiMode)
    Case WChr(0, 65)
    Case WChr(65, 0, 66) ' BAD: WChr
    Case "UPPER" ' BAD: "UPPER"
    End Select
    Select Case UCase(UnicodeText, Mode)
    Case "lower" ' BAD: "lower"
    Case !"\u00df"
    End Select
    Select Case UCase(UnicodeText, 2)
    Case !"\u0390" ' BAD: !"
    Case !"\u0399\u0308\u0301"
    ' Older C-value receipts flatten host UTF-16 pairs even on UTF-32 targets.
    ' The shared string query deliberately leaves this conversion unknown.
    Case !"\U00010428"
    Case !"\U00010400"
    Case !"\xf0\x90\x90\xa8" ' BAD: !"
    Case !"\xC3\x9F" ' BAD: !"
    End Select
    Select Case LCase(UnicodeText, 1)
    Case !"\u03A3"
    Case !"A\0B" ' BAD: !"
    End Select
    Select Case LCase(UnicodeText)
    Case !"\u03C2", !"\u03C3"
    Case !"\u0130" ' BAD: !"
    Case !"i\u0307"
    End Select
    Select Case FakeCase.LCase(NarrowText, 1)
    Case "UPPER"
    End Select
    Select Case LCase(NarrowText, 1)
    Case NarrowText
    Case Is < "UPPER"
    Case Is > "UPPER"
    Case Is <= "UPPER"
    Case Is >= "UPPER"
    Case Is <> "UPPER"
    Case "A" To "ZZZ"
    End Select
#If 0
    Select Case LCase(NarrowText, 1)
    Case "INACTIVE"
    End Select
#EndIf
    Select Case _
        UCase(NarrowText, 2 - 1)
    Case _
        "lower" ' BAD: "lower"
    End Select
End Sub

' end of test_case_fold_select_edges.bas
