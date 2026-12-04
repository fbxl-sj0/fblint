' Project: fb-linter magic comparison configuration
' File: fb_linter_magic_value_options.bi
' Purpose: Decode bounded JSON lists of allowed literal types and values.
' Responsibilities: Exact integer text, finite floats and decoded string bytes.
' This file intentionally does NOT parse or evaluate FreeBASIC expressions.
#Ifndef FB_LINTER_MAGIC_VALUE_OPTIONS_BI
#Define FB_LINTER_MAGIC_VALUE_OPTIONS_BI

Const MAGIC_VALUE_LIST_LIMIT As Integer = 256
Const MAGIC_VALUE_TEXT_LIMIT As Integer = 16384

Type MagicAllowedValue
    KindText As String
    ValueText As String
    FloatValue As Double
End Type

Private Sub MagicJsonSpace(ByRef Text As String, ByRef Position As Integer)
    Do While Position <= Len(Text)
        If InStr(Chr(9, 10, 13, 32), Mid(Text, Position, 1)) = 0 Then Exit Do
        Position += 1
    Loop
End Sub

Private Function MagicUtf8(ByVal Codepoint As UInteger) As String
    If Codepoint < &H80 Then Return Chr(Codepoint)
    If Codepoint < &H800 Then Return Chr(&HC0 Or (Codepoint Shr 6), &H80 Or (Codepoint And &H3F))
    If Codepoint < &H10000 Then Return Chr(&HE0 Or (Codepoint Shr 12), &H80 Or ((Codepoint Shr 6) And &H3F), &H80 Or (Codepoint And &H3F))
    Return Chr(&HF0 Or (Codepoint Shr 18), &H80 Or ((Codepoint Shr 12) And &H3F), &H80 Or ((Codepoint Shr 6) And &H3F), &H80 Or (Codepoint And &H3F))
End Function

Private Function MagicJsonHex(ByRef Text As String, ByRef Position As Integer, ByRef Codepoint As UInteger) As Integer
    Codepoint = 0
    If Position + 3 > Len(Text) Then Return 0
    For Slot As Integer = 0 To 3
        Dim As Integer Digit = InStr("0123456789abcdef", LCase(Mid(Text, Position + Slot, 1))) - 1
        If Digit < 0 Then Return 0
        Codepoint = Codepoint * 16 + CUInt(Digit)
    Next Slot
    Position += 4
    Return -1
End Function

Private Function MagicJsonString(ByRef Text As String, ByRef Position As Integer, ByRef ValueText As String) As Integer
    ValueText = ""
    If Mid(Text, Position, 1) <> Chr(34) Then Return 0
    Position += 1
    Do While Position <= Len(Text)
        Dim As UInteger Codepoint = Asc(Text, Position)
        Position += 1
        Select Case Codepoint
        Case 34: Return -1
        Case 0 To 31: Return 0
        Case 92
            If Position > Len(Text) Then Return 0
            Dim As String EscapeText = Mid(Text, Position, 1)
            Position += 1
            Select Case EscapeText
            Case Chr(34), "/", Chr(92): ValueText += EscapeText
            Case "b": ValueText += Chr(8)
            Case "f": ValueText += Chr(12)
            Case "n": ValueText += Chr(10)
            Case "r": ValueText += Chr(13)
            Case "t": ValueText += Chr(9)
            Case "u"
                If MagicJsonHex(Text, Position, Codepoint) = 0 Then Return 0
                If Codepoint >= &HD800 AndAlso Codepoint <= &HDBFF Then
                    If Mid(Text, Position, 2) <> Chr(92) + "u" Then Return 0
                    Position += 2
                    Dim As UInteger LowUnit
                    If MagicJsonHex(Text, Position, LowUnit) = 0 OrElse LowUnit < &HDC00 OrElse LowUnit > &HDFFF Then Return 0
                    Codepoint = &H10000 + (Codepoint - &HD800) * 1024 + LowUnit - &HDC00
                ElseIf Codepoint >= &HDC00 AndAlso Codepoint <= &HDFFF Then
                    Return 0
                End If
                ValueText += MagicUtf8(Codepoint)
            Case Else: Return 0
            End Select
        Case Else: ValueText += Chr(Codepoint)
        End Select
    Loop
    Return 0
End Function

Private Function MagicIntegerText(ByRef Text As String, ByRef Canonical As String) As Integer
    Canonical = ""
    Dim As Integer Position = 1, NegativeValue
    If Left(Text, 1) = "-" Then NegativeValue = -1: Position += 1
    If Position > Len(Text) OrElse Len(Text) > 40 Then Return 0
    For Slot As Integer = Position To Len(Text)
        If Mid(Text, Slot, 1) < "0" OrElse Mid(Text, Slot, 1) > "9" Then Return 0
    Next Slot
    Do While Position < Len(Text) AndAlso Mid(Text, Position, 1) = "0"
        Position += 1
    Loop
    Canonical = Mid(Text, Position)
    Dim As String MaximumText = IIf(NegativeValue, "170141183460469231731687303715884105728", "340282366920938463463374607431768211455")
    If Len(Canonical) > Len(MaximumText) OrElse (Len(Canonical) = Len(MaximumText) AndAlso Canonical > MaximumText) Then Return 0
    If NegativeValue AndAlso Canonical <> "0" Then Canonical = "-" + Canonical
    Return -1
End Function

Private Function MagicJsonNumber(ByRef Text As String, ByRef Position As Integer, ByRef Value As MagicAllowedValue) As Integer
    Dim As Integer StartPosition = Position, DigitsStart, FloatingValue
    If Mid(Text, Position, 1) = "-" Then Position += 1
    DigitsStart = Position
    If Mid(Text, Position, 1) = "0" Then
        Position += 1
    Else
        Do While Position <= Len(Text)
            Dim As String Digit = Mid(Text, Position, 1)
            If Digit < "0" OrElse Digit > "9" Then Exit Do
            Position += 1
        Loop
    End If
    If Position = DigitsStart Then Return 0
    If Mid(Text, Position, 1) = "." Then
        FloatingValue = -1: Position += 1: DigitsStart = Position
        Do While Position <= Len(Text)
            Dim As String Digit = Mid(Text, Position, 1)
            If Digit < "0" OrElse Digit > "9" Then Exit Do
            Position += 1
        Loop
        If Position = DigitsStart Then Return 0
    End If
    If LCase(Mid(Text, Position, 1)) = "e" Then
        FloatingValue = -1: Position += 1
        If Mid(Text, Position, 1) = "+" OrElse Mid(Text, Position, 1) = "-" Then Position += 1
        DigitsStart = Position
        Do While Position <= Len(Text)
            Dim As String Digit = Mid(Text, Position, 1)
            If Digit < "0" OrElse Digit > "9" Then Exit Do
            Position += 1
        Loop
        If Position = DigitsStart Then Return 0
    End If
    Value.ValueText = Mid(Text, StartPosition, Position - StartPosition)
    If FloatingValue Then
        Value.KindText = "float": Value.FloatValue = Val(Value.ValueText)
        Dim As ULongInt Bits = *CPtr(ULongInt Ptr, @Value.FloatValue)
        If (Bits And &H7FF0000000000000ull) = &H7FF0000000000000ull Then Return 0
    Else
        Value.KindText = "int"
        Dim As String Canonical
        If MagicIntegerText(Value.ValueText, Canonical) = 0 Then Return 0
        Value.ValueText = Canonical
    End If
    Return -1
End Function

Function MagicParseValues(ByRef Text As String, Values() As MagicAllowedValue, ByRef Count As Integer, ByRef FailureText As String) As Integer
    If Len(Text) > MAGIC_VALUE_TEXT_LIMIT Then FailureText = "magic-value list exceeds 16KiB": Return 0
    Dim As Integer Position = 1
    MagicJsonSpace Text, Position
    If Mid(Text, Position, 1) <> "[" Then FailureText = "magic values require a JSON array of numbers and strings": Return 0
    Position += 1: MagicJsonSpace Text, Position
    If Mid(Text, Position, 1) <> "]" Then
        Do
            If Count >= MAGIC_VALUE_LIST_LIMIT Then FailureText = "magic values exceed 256 entries": Return 0
            Dim As MagicAllowedValue Value
            If Mid(Text, Position, 1) = Chr(34) Then
                Value.KindText = "str"
                If MagicJsonString(Text, Position, Value.ValueText) = 0 Then FailureText = "invalid magic-value JSON string": Return 0
            Else
                If MagicJsonNumber(Text, Position, Value) = 0 Then FailureText = "invalid or out-of-range magic-value number": Return 0
            End If
            Values(Count) = Value: Count += 1
            MagicJsonSpace Text, Position
            If Mid(Text, Position, 1) <> "," Then Exit Do
            Position += 1: MagicJsonSpace Text, Position
        Loop
    End If
    If Mid(Text, Position, 1) <> "]" Then FailureText = "invalid magic-value JSON array separator": Return 0
    Position += 1: MagicJsonSpace Text, Position
    If Position <= Len(Text) Then FailureText = "unexpected text after magic-value JSON array": Return 0
    Return -1
End Function

Function MagicParseTypes(ByRef Text As String, ByRef Mask As UByte, ByRef FailureText As String) As Integer
    Dim As MagicAllowedValue Values(0 To MAGIC_VALUE_LIST_LIMIT - 1)
    Dim As Integer Count
    Mask = 0
    If MagicParseValues(Text, Values(), Count, FailureText) = 0 Then Return 0
    For Slot As Integer = 0 To Count - 1
        If Values(Slot).KindText <> "str" Then FailureText = "magic-value types must be JSON strings": Return 0
        Select Case LCase(Values(Slot).ValueText)
        Case "int", "integer": Mask Or= 1
        Case "float": Mask Or= 2
        Case "str", "string": Mask Or= 12
        Case "bytes": Mask Or= 4
        Case "wstring": Mask Or= 8
        Case Else: FailureText = "magic-value type must be int, float, str, bytes or wstring": Return 0
        End Select
    Next Slot
    Return -1
End Function

Sub ValidateMagicOption(ByRef OptionName As String, ByRef Text As String, ByVal Types As Integer)
    Dim As String FailureText
    Dim As UByte Mask
    Dim As MagicAllowedValue Values(0 To MAGIC_VALUE_LIST_LIMIT - 1)
    Dim As Integer Count, Accepted
    If Types Then
        Accepted = MagicParseTypes(Text, Mask, FailureText)
    Else
        Accepted = MagicParseValues(Text, Values(), Count, FailureText)
    End If
    If Accepted = 0 Then
        ' Command-line validation reports an actionable usage error.
        ' fblint: disable-next-line FBL012
        Print "fb-linter: "; OptionName; ": "; FailureText
        End 2
    End If
End Sub

#EndIf
' end of fb_linter_magic_value_options.bi
