' Project: fb-linter
' File: fb_linter_numeric_decimal.bi
' Purpose: Compare an observed whole decimal token with its stored binary value.
' Responsibilities: Bounded decimal normalization and exact IEEE integer output.
' This file intentionally does NOT parse source text or use rounded host values.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NUMERIC_DECIMAL_BI
#Define FB_LINTER_NUMERIC_DECIMAL_BI

' Binary64 has at most 309 decimal integer digits. A larger positive decimal
' exponent can establish loss without allocating the enormous written value.
Const NUMERIC_DECIMAL_INTEGER_LIMIT As Integer = 309
Const NUMERIC_DECIMAL_EXPONENT_LIMIT As Integer = 10000

Function NumericDecimalWhole(ByRef TokenText As String, ByRef WholeText As String) As Integer
    Dim As String Digits
    Dim As Integer Position = 1
    Dim As Integer FractionDigits, HasDot, HasDigit
    While Position <= Len(TokenText)
        Dim As Integer CharacterCode = Asc(TokenText, Position)
        If CharacterCode >= Asc("0") AndAlso CharacterCode <= Asc("9") Then
            Digits += Chr(CharacterCode): HasDigit = -1
            If HasDot Then FractionDigits += 1
        ElseIf CharacterCode = Asc(".") AndAlso HasDot = 0 Then
            HasDot = -1
        Else
            Exit While
        End If
        Position += 1
    Wend
    If HasDigit = 0 Then Return 0
    Dim As Integer ExponentValue, ExponentNegative
    If Position <= Len(TokenText) Then
        If InStr("eEdD", Mid(TokenText, Position, 1)) = 0 Then Return 0
        Position += 1
        If Mid(TokenText, Position, 1) = "-" Then
            ExponentNegative = -1: Position += 1
        ElseIf Mid(TokenText, Position, 1) = "+" Then
            Position += 1
        End If
        If Position > Len(TokenText) Then Return 0
        While Position <= Len(TokenText)
            Dim As Integer DigitValue = Asc(TokenText, Position) - Asc("0")
            If DigitValue < 0 OrElse DigitValue > 9 Then Return 0
            If ExponentValue < NUMERIC_DECIMAL_EXPONENT_LIMIT Then
                ExponentValue = ExponentValue * 10 + DigitValue
                If ExponentValue > NUMERIC_DECIMAL_EXPONENT_LIMIT Then ExponentValue = NUMERIC_DECIMAL_EXPONENT_LIMIT
            End If
            Position += 1
        Wend
    End If
    While Len(Digits) > 1 AndAlso Left(Digits, 1) = "0"
        Digits = Mid(Digits, 2)
    Wend
    If Digits = "0" Then WholeText = "0": Return -1
    If ExponentNegative Then ExponentValue = -ExponentValue
    Dim As Integer DecimalScale = ExponentValue - FractionDigits
    While DecimalScale < 0 AndAlso Len(Digits) > 0 AndAlso Right(Digits, 1) = "0"
        Digits = Left(Digits, Len(Digits) - 1): DecimalScale += 1
    Wend
    If DecimalScale < 0 Then Return 0
    If Len(Digits) + DecimalScale > NUMERIC_DECIMAL_INTEGER_LIMIT Then
        WholeText = "overflow"
    Else
        WholeText = Digits + String(DecimalScale, "0")
    End If
    Return -1
End Function

Function NumericDecimalDoubleWhole(ByVal ExpressionRow As LongInt, ByRef WholeText As String, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt ValueRow = NumericSemanticValue(ExpressionRow)
    If Schema27Value(ValueRow, 3) <> "float64-bits" Then Return 0
    Dim As ULongInt Bits
    If ConversionFloatBits(Schema27Value(ValueRow, 4), Bits) = 0 Then Return 0
    Dim As Integer ExponentValue = CInt((Bits Shr 52) And &H7FFull)
    Dim As ULongInt Significand = Bits And &HFFFFFFFFFFFFFull
    If ExponentValue = &H7FF Then Return 0
    If ExponentValue = 0 Then
        If Significand <> 0 Then Return 0
        WholeText = "0": Return -1
    End If
    ' Compare magnitudes. A parsed unary minus changes the sign, not whether
    ' the decimal literal's exact magnitude survived floating conversion.
    ExponentValue -= 1023
    Significand Or= 1ull Shl 52
    If ExponentValue < 0 Then Return 0
    If ExponentValue < 52 Then
        Dim As Integer FractionWidth = 52 - ExponentValue
        If (Significand And ((1ull Shl FractionWidth) - 1)) <> 0 Then Return 0
        WholeText = LTrim(Str(Significand Shr FractionWidth))
        Return -1
    End If
    WholeText = LTrim(Str(Significand))
    For PowerIndex As Integer = 1 To ExponentValue - 52
        WorkLeft -= Len(WholeText)
        If WorkLeft < 0 Then Return 0
        Dim As String DoubledText = Space(Len(WholeText) + 1)
        Dim As Integer CarryValue
        For DigitIndex As Integer = Len(WholeText) To 1 Step -1
            Dim As Integer DoubledDigit = (Asc(WholeText, DigitIndex) - Asc("0")) * 2 + CarryValue
            Mid(DoubledText, DigitIndex + 1, 1) = Chr(Asc("0") + (DoubledDigit Mod 10))
            CarryValue = DoubledDigit \ 10
        Next DigitIndex
        If CarryValue Then
            Mid(DoubledText, 1, 1) = "1": WholeText = DoubledText
        Else
            WholeText = Mid(DoubledText, 2)
        End If
        If Len(WholeText) > NUMERIC_DECIMAL_INTEGER_LIMIT Then Return 0
    Next PowerIndex
    Return -1
End Function

#EndIf
' end of fb_linter_numeric_decimal.bi
