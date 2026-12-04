' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_fake_generality.bas
'
' Purpose:
'
'     Guard against compiler-family and string rules that infer facts from
'     fixture-specific names instead of source or compiler evidence.
'
' Responsibilities:
'
'     - exercise a compiler command without making project-level claims
'     - verify that arbitrary dynamic-string variables are recognized
'     - cover the retired SizeText and Unicode-name heuristics
'
' This file intentionally does NOT contain:
'
'     - runtime test harness logic
'     - production application behavior

#lang "fb"

Type StringAppendPart
    Value As String
End Type

Operator + (ByRef leftText As String, _
    ByRef appendPart As StringAppendPart) As String
    Return leftText + appendPart.Value
End Operator

Sub TestFakeGenerality()
    Dim sizeText As Integer = 16
    Dim unicodeText As String = "A"
    Dim unicodeByte As Integer = 65
    Dim wideText As WString * 8 = WChr(&H03A9)
    Dim measuredLength As Integer = Len(sizeText)
    Dim codePoint As Integer = Asc(unicodeText)
    Dim glyph As String = Chr(unicodeByte)
    Dim narrowCharacter As String = Chr(&H03A9) ' EXPECT: FBL-STR-007
    Dim narrowSequence As String = Chr(65, &H03A9) ' EXPECT: FBL-STR-007
    Dim maximumByteCharacter As String = Chr(255)
    Dim computedNarrowCharacter As String = Chr(65 + 192)
    Dim wideCodePoint As ULong = Asc(wideText)
    Dim wideGlyph As WString * 2 = WChr(wideCodePoint)
    Dim wideCharacter As WString * 2 = WChr(&H03A9)
    Dim NameText As String
    Dim outputText As String
    Dim result As String
    Dim accumulator As String
    Dim overloadedText As String
    Dim As StringAppendPart appendPart
    Dim As Integer numericCount
    Dim fixedText As String * 32
    Dim unrelated As String

    For index As Integer = 1 To 2
        NameText = NameText + ".suffix" ' EXPECT: FBL-STR-008
        outputText = outputText + ".suffix" ' EXPECT: FBL-STR-008
        result = result + ".suffix" ' EXPECT: FBL-STR-008
        outputText = outputText & ".suffix" ' EXPECT: FBL-STR-008
        accumulator = accumulator + ".suffix" ' EXPECT: FBL-STR-008
        overloadedText = overloadedText + appendPart
        numericCount = numericCount + 1
        fixedText = fixedText + ".suffix"
        unrelated = NameText + ".suffix"
    Next

    Shell "fbc -w none"
End Sub

' end of test_fake_generality.bas
