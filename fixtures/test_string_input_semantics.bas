' Project: fb-linter regression fixtures
' File: test_string_input_semantics.bas
' Purpose: Review original string inputs after compiler folding and lowering.
' Responsibilities: CHR families, trim selectors, macros and inactive source.
' This file intentionally does NOT execute string operations or read input.
#lang "fb"

#define BAD_CHARACTER Chr(300)
Const NamedCharacter As Integer = 300
Sub StringInputs(ByVal codePoint As Integer, ByRef textValue As String)
    Dim As String literalCharacter = Chr(&H3A9)
    Dim As String runtimeCharacters = Chr(0, codePoint, 256)
    Dim As String namedCharacterResult = Chr(NamedCharacter)
    Dim As String computedCharacter = Chr(300 - 1)
    Dim As WString * 8 wideCharacter = WChr(&H3A9)
    Dim As UString unicodeCharacter = UChr(&H3A9)
    Dim As String macroCharacter = BAD_CHARACTER
    Dim As String ordinaryTrim = Trim(textValue)
    Dim As String exactTrim = Trim(textValue, ".txt")
    Dim As String leftSet = LTrim(textValue, Any !"f\&h66x")
    Dim As String rightSet = RTrim(textValue, Any "aaba")
    Dim As WString * 8 wideSet = Trim(wideCharacter, Any ".tt")
    Dim As Double convertedValue = Val(textValue)
    Dim As Integer castValue = CInt(textValue)
    Const EmptyLength As Integer = 0
    Dim As String textArray(0 To 1)
    Dim As String * 16 fixedText
    If Len(textValue) = 0 + 0 Then Print "empty" ' EXPECT: FBL-STR-017
    If EmptyLength <> Len((textValue)) Then Print "nonempty" ' EXPECT: FBL-STR-017
    If Len(textArray) = 0 Then Print "array storage"
    If Len(fixedText) = 0 Then Print "fixed storage"
    If Len(textValue) + 1 = 0 Then Print "arithmetic"
#if 0
    Dim As String inactiveCharacter = Chr(400)
#endif
End Sub

Function MakeText() As String
    Return "value"
End Function
Sub StringCallInputs()
    If Len(MakeText()) = 0 Then Print "empty result" ' EXPECT: FBL-STR-017
End Sub

' end of test_string_input_semantics.bas
