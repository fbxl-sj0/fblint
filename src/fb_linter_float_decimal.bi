' Project: fb-linter
' File: fb_linter_float_decimal.bi
' Purpose: Prove decimal precision from exact IEEE rounding intervals.
' Responsibilities: Native significands, integer values and shortest digit counts.
' This file intentionally does NOT parse source, use host floats or format fixes.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FLOAT_DECIMAL_BI
#Define FB_LINTER_FLOAT_DECIMAL_BI

' Binary64's smallest midpoint has denominator 2^1076. Multiplying its
' numerator by 5^1076 needs fewer than 800 decimal digits, including carries.
Const FLOAT_DECIMAL_DIGIT_LIMIT As Integer = 800

Type FloatDecimalValue
    Mantissa As ULongInt
    Power As Integer
    Precision As Integer
    MinimumPower As Integer
    Finite As Integer
    Whole As Integer
End Type

Private Function FloatDecimalSpend(ByRef WorkLeft As LongInt, ByVal Cost As LongInt) As Integer
    If Cost < 0 OrElse WorkLeft < Cost Then WorkLeft = -1: Return 0
    WorkLeft -= Cost
    Return -1
End Function

Function FloatDecimalDecode(ByVal Bits As ULongInt, ByVal BitWidth As Integer, ByRef Value As FloatDecimalValue) As Integer
    Value.Mantissa = 0: Value.Power = 0: Value.Precision = 0
    Value.MinimumPower = 0: Value.Finite = 0: Value.Whole = 0
    If BitWidth <> 32 AndAlso BitWidth <> 64 Then Return 0
    Value.Precision = IIf(BitWidth = 32, 24, 53)
    Value.MinimumPower = IIf(BitWidth = 32, -149, -1074)
    Dim As Integer ExponentValue = CInt((Bits Shr 52) And &H7FFull)
    Dim As ULongInt Mantissa = Bits And &HFFFFFFFFFFFFFull
    If ExponentValue = &H7FF Then Return -1
    Value.Finite = -1
    If ExponentValue = 0 AndAlso Mantissa = 0 Then Value.Whole = -1: Return -1
    If ExponentValue > 0 Then Mantissa Or= 1ull Shl 52
    If BitWidth = 64 Then
        Value.Precision = 53: Value.MinimumPower = -1074
        Value.Power = IIf(ExponentValue = 0, -1074, ExponentValue - 1023 - 52)
    Else
        ' A Single is transported as its exact Double value. Recover its
        ' native grid, rejecting a payload which was never rounded to Single.
        If ExponentValue = 0 Then Return 0
        ExponentValue -= 1023
        If ExponentValue < -149 OrElse ExponentValue > 127 Then Return 0
        Dim As Integer ShiftWidth = 29
        If ExponentValue < -126 Then ShiftWidth = -ExponentValue - 97
        If (Mantissa And ((1ull Shl ShiftWidth) - 1)) <> 0 Then Return 0
        Mantissa Shr= ShiftWidth
        Value.Precision = 24: Value.MinimumPower = -149
        Value.Power = IIf(ExponentValue < -126, -149, ExponentValue - 23)
    End If
    Value.Mantissa = Mantissa
    If Value.Power >= 0 Then
        Value.Whole = -1
    ElseIf Value.Power > -64 Then
        Value.Whole = ((Mantissa And ((1ull Shl -Value.Power) - 1)) = 0)
    End If
    Return -1
End Function

Private Function FloatDecimalMultiply(ByRef Digits As String, ByVal Factor As Integer, ByRef WorkLeft As LongInt) As Integer
    If (Factor <> 2 AndAlso Factor <> 5) OrElse Len(Digits) < 1 OrElse Len(Digits) >= FLOAT_DECIMAL_DIGIT_LIMIT Then Return 0
    If FloatDecimalSpend(WorkLeft, Len(Digits)) = 0 Then Return 0
    Dim As String Result = Space(Len(Digits) + 1)
    Dim As Integer CarryValue
    For Position As Integer = Len(Digits) To 1 Step -1
        Dim As Integer DigitValue = Asc(Digits, Position) - Asc("0")
        If DigitValue < 0 OrElse DigitValue > 9 Then Return 0
        Dim As Integer Product = DigitValue * Factor + CarryValue
        Mid(Result, Position + 1, 1) = Chr(Asc("0") + (Product Mod 10))
        CarryValue = Product \ 10
    Next Position
    If CarryValue Then
        Mid(Result, 1, 1) = Chr(Asc("0") + CarryValue)
        Digits = Result
    Else
        Digits = Mid(Result, 2)
    End If
    Return -1
End Function

Function FloatDecimalWhole(ByRef Value As FloatDecimalValue, ByRef Digits As String, ByRef WorkLeft As LongInt) As Integer
    If Value.Finite = 0 OrElse Value.Whole = 0 OrElse FloatDecimalSpend(WorkLeft, 1) = 0 Then Return 0
    If Value.Mantissa = 0 Then Digits = "0": Return -1
    Dim As ULongInt IntegerValue = Value.Mantissa
    If Value.Power < 0 Then
        If Value.Power <= -64 Then Return 0
        IntegerValue Shr= -Value.Power
    End If
    Digits = LTrim(Str(IntegerValue))
    For PowerIndex As Integer = 1 To Value.Power
        If FloatDecimalMultiply(Digits, 2, WorkLeft) = 0 Then Return 0
    Next PowerIndex
    Return -1
End Function

Private Function FloatDecimalIncrement(ByRef Digits As String, ByRef WorkLeft As LongInt) As Integer
    If Len(Digits) < 1 OrElse FloatDecimalSpend(WorkLeft, Len(Digits)) = 0 Then Return 0
    For Position As Integer = Len(Digits) To 1 Step -1
        Dim As Integer DigitValue = Asc(Digits, Position) - Asc("0")
        If DigitValue < 0 OrElse DigitValue > 9 Then Return 0
        If DigitValue < 9 Then
            Mid(Digits, Position, 1) = Chr(Asc("0") + DigitValue + 1): Return -1
        End If
        Mid(Digits, Position, 1) = "0"
    Next Position
    If Len(Digits) >= FLOAT_DECIMAL_DIGIT_LIMIT Then Return 0
    Digits = "1" + Digits
    Return -1
End Function

Private Function FloatDecimalDecrement(ByRef Digits As String, ByRef WorkLeft As LongInt) As Integer
    If Len(Digits) < 1 OrElse Digits = "0" OrElse FloatDecimalSpend(WorkLeft, Len(Digits)) = 0 Then Return 0
    For Position As Integer = Len(Digits) To 1 Step -1
        Dim As Integer DigitValue = Asc(Digits, Position) - Asc("0")
        If DigitValue < 0 OrElse DigitValue > 9 Then Return 0
        If DigitValue > 0 Then
            Mid(Digits, Position, 1) = Chr(Asc("0") + DigitValue - 1)
            If Len(Digits) > 1 AndAlso Left(Digits, 1) = "0" Then Digits = Mid(Digits, 2)
            Return -1
        End If
        Mid(Digits, Position, 1) = "9"
    Next Position
    Return 0
End Function

Private Function FloatDecimalCut(ByRef Coefficient As String, ByVal Places As Integer, _
    ByRef Result As String, ByRef Exact As Integer, ByRef WorkLeft As LongInt) As Integer
    If Len(Coefficient) < 1 OrElse Len(Coefficient) > FLOAT_DECIMAL_DIGIT_LIMIT Then Return 0
    If FloatDecimalSpend(WorkLeft, Len(Coefficient)) = 0 Then Return 0
    Exact = -1
    If Places <= 0 Then
        If Places < -FLOAT_DECIMAL_DIGIT_LIMIT OrElse Len(Coefficient) - Places > FLOAT_DECIMAL_DIGIT_LIMIT Then Return 0
        Result = Coefficient + String(-Places, "0")
    ElseIf Places >= Len(Coefficient) Then
        Result = "0": Exact = (Coefficient = "0")
    Else
        Result = Left(Coefficient, Len(Coefficient) - Places)
        Exact = (Right(Coefficient, Places) = String(Places, "0"))
    End If
    Return -1
End Function

Function FloatDecimalShortestDigits(ByRef Value As FloatDecimalValue, ByRef WorkLeft As LongInt) As Integer
    If Value.Finite = 0 OrElse FloatDecimalSpend(WorkLeft, 1) = 0 Then Return -1
    If Value.Mantissa = 0 Then Return 0
    If Value.Precision <> 24 AndAlso Value.Precision <> 53 Then Return -1
    If Value.Mantissa >= (1ull Shl Value.Precision) Then Return -1
    If Value.MinimumPower <> IIf(Value.Precision = 24, -149, -1074) OrElse _
       Value.Power < Value.MinimumPower OrElse Value.Power > IIf(Value.Precision = 24, 104, 971) Then Return -1
    ' Work in quarter units to retain the smaller predecessor gap at a normal
    ' power of two. At the smallest normal value, subnormal spacing is uniform.
    Dim As ULongInt LowerGap = 2
    If Value.Mantissa = (1ull Shl (Value.Precision - 1)) AndAlso Value.Power > Value.MinimumPower Then LowerGap = 1
    Dim As String Lower = LTrim(Str(Value.Mantissa * 4 - LowerGap))
    Dim As String Upper = LTrim(Str(Value.Mantissa * 4 + 2))
    Dim As Integer DecimalPlaces, Factor, PowerCount
    If Value.Power < 2 Then
        Factor = 5: PowerCount = 2 - Value.Power: DecimalPlaces = PowerCount
    Else
        Factor = 2: PowerCount = Value.Power - 2
    End If
    For PowerIndex As Integer = 1 To PowerCount
        If FloatDecimalMultiply(Lower, Factor, WorkLeft) = 0 OrElse _
           FloatDecimalMultiply(Upper, Factor, WorkLeft) = 0 Then Return -1
    Next PowerIndex
    Dim As Integer LowerExponent = Len(Lower) - DecimalPlaces - 1
    Dim As Integer UpperExponent = Len(Upper) - DecimalPlaces - 1
    Dim As Integer Inclusive = ((Value.Mantissa And 1) = 0)
    ' Nine/17 significant decimal digits suffice to round-trip binary32/64.
    ' Search exact integer intervals, including both decimal exponents when
    ' the rounding cell crosses a power of ten. No host conversion is involved.
    For DigitCount As Integer = 1 To IIf(Value.Precision = 24, 9, 17)
        For ScalePower As Integer = LowerExponent - DigitCount + 1 To UpperExponent - DigitCount + 1
            Dim As String FirstInteger, LastInteger
            Dim As Integer LowerExact, UpperExact
            If FloatDecimalCut(Lower, DecimalPlaces + ScalePower, FirstInteger, LowerExact, WorkLeft) = 0 OrElse _
               FloatDecimalCut(Upper, DecimalPlaces + ScalePower, LastInteger, UpperExact, WorkLeft) = 0 Then Return -1
            If Inclusive = 0 OrElse LowerExact = 0 Then
                If FloatDecimalIncrement(FirstInteger, WorkLeft) = 0 Then Return -1
            End If
            If Inclusive = 0 AndAlso UpperExact Then
                If FloatDecimalDecrement(LastInteger, WorkLeft) = 0 Then Return -1
            End If
            If Len(FirstInteger) < Len(LastInteger) OrElse _
               (Len(FirstInteger) = Len(LastInteger) AndAlso FirstInteger <= LastInteger) Then Return DigitCount
        Next ScalePower
    Next DigitCount
    Return -1
End Function

#EndIf
' end of fb_linter_float_decimal.bi
