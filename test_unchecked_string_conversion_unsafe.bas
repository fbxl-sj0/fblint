' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_unchecked_string_conversion_unsafe.bas
'
' Purpose:
'
'     Exercise direct string-to-number conversions that cannot report whether
'     the complete input was valid.
'
' Responsibilities:
'
'     - cover VAL-family conversions and string operands to numeric casts
'     - provide valid compiler input for semantic-aware cast checks
'
' This file intentionally does NOT contain:
'
'     - production parsing code
'     - preferred conversion helpers
'

#Lang "fb"

Sub ExerciseUncheckedConversions(ByRef TextValue As String, _
    ByRef WideValue As WString)
    Dim As Double RealValue = Val(TextValue)
    Dim As Double WideRealValue = Val(WideValue)
    Dim As Long IntegerValue = ValInt(TextValue)
    Dim As LongInt LongIntegerValue = ValLng(TextValue)
    Dim As UInteger UnsignedIntegerValue = ValUInt(TextValue)
    Dim As ULongInt UnsignedLongValue = ValULng(TextValue)
    Dim As Long CastIntegerValue = CInt(TextValue)
    Dim As Double CastDoubleValue = CDbl(Trim(TextValue))
    Dim As LongInt CastLongValue = CLngInt(TextValue)
    Dim As Long WideCastValue = CInt(WideValue)
    Dim As Double CastKeywordValue = Cast(Double, TextValue)
    Dim As Long LiteralCastValue = CInt("12trailing")
    Dim As Long LiteralColonCastValue = CInt("12:trailing")
    Dim As Long SafeNumericCast = CInt(42)

    If RealValue + WideRealValue + IntegerValue + LongIntegerValue + _
       UnsignedIntegerValue + UnsignedLongValue + CastIntegerValue + _
       CastDoubleValue + CastLongValue + WideCastValue + _
       CastKeywordValue + LiteralCastValue + LiteralColonCastValue + _
       SafeNumericCast = -1 Then End
End Sub

' end of test_unchecked_string_conversion_unsafe.bas
