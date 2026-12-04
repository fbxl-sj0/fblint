' Project: fb-linter numeric conversion checks
' File: fb_linter_conversion_policy.bi
' Purpose: Classify value loss from resolved numeric types and compiler values.
' Responsibilities: Integer ranges, IEEE precision and bounded value decoding.
' This file intentionally does NOT read source, launch FBC or report findings.
'
' Widths are supplied by the analyzed compiler target, not the linter host.
' Boolean conversion deliberately normalizes truth and is a separate policy.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_CONVERSION_POLICY_BI
#Define FB_LINTER_CONVERSION_POLICY_BI

Const CONVERSION_LOSS_RANGE As Integer = 1
Const CONVERSION_LOSS_SIGN As Integer = 2
Const CONVERSION_LOSS_PRECISION As Integer = 4
Const CONVERSION_LOSS_FRACTION As Integer = 8

Type ConversionNumericType
    IsFloating As Integer
    IsSigned As Integer
    IsBoolean As Integer
    BitWidth As Integer
End Type

' The wire format stores a binary64 bit pattern, even for a Single constant.
' This union reinterprets the bits; it does not convert a hexadecimal number
' into a floating value through locale-sensitive decimal parsing.
Union ConversionFloat64
    Bits As ULongInt
    Value As Double
End Union

' -------------------------------------------------------------------------
' Type-domain classification
' -------------------------------------------------------------------------

Function ConversionTypeValid(ByRef NumericType As Const ConversionNumericType, _
    ByVal AllowWideInteger As Integer = 0) As Integer
    Select Case NumericType.BitWidth
    Case 8, 16, 32, 64
    Case 128: If AllowWideInteger = 0 Then Return 0
    Case Else: Return 0
    End Select
    If NumericType.IsFloating <> 0 Then _
        Return (NumericType.BitWidth = 32 OrElse NumericType.BitWidth = 64)
    Return -1
End Function

Function ConversionTypeLoss(ByRef SourceType As Const ConversionNumericType, _
    ByRef TargetType As Const ConversionNumericType) As Integer
    Dim As Integer LossFlags
    Dim As Integer SourceValueBits
    Dim As Integer TargetPrecision
    If ConversionTypeValid(SourceType, -1) = 0 OrElse ConversionTypeValid(TargetType, -1) = 0 Then Return 0
    If TargetType.IsBoolean <> 0 Then Return 0
    If SourceType.IsFloating <> 0 Then
        If TargetType.IsFloating <> 0 Then
            If TargetType.BitWidth < SourceType.BitWidth Then _
                Return CONVERSION_LOSS_RANGE Or CONVERSION_LOSS_PRECISION
            Return 0
        End If
        LossFlags = CONVERSION_LOSS_RANGE Or CONVERSION_LOSS_FRACTION
        If TargetType.IsSigned = 0 Then LossFlags Or= CONVERSION_LOSS_SIGN
        Return LossFlags
    End If
    If SourceType.IsBoolean <> 0 Then
        ' FreeBASIC Boolean values are zero and minus one, not C's zero/one.
        If TargetType.IsFloating = 0 AndAlso TargetType.IsSigned = 0 Then Return CONVERSION_LOSS_SIGN
        Return 0
    End If
    If TargetType.IsFloating <> 0 Then
        ' IEEE binary32/binary64 have 24/53 significant bits, including the
        ' implicit leading bit. Signed integers reserve one bit for the sign.
        TargetPrecision = IIf(TargetType.BitWidth = 32, 24, 53)
        SourceValueBits = SourceType.BitWidth
        If SourceType.IsSigned <> 0 Then SourceValueBits -= 1
        If SourceValueBits > TargetPrecision Then Return CONVERSION_LOSS_PRECISION
        Return 0
    End If
    If TargetType.BitWidth < SourceType.BitWidth Then LossFlags Or= CONVERSION_LOSS_RANGE
    If SourceType.IsSigned <> 0 AndAlso TargetType.IsSigned = 0 Then LossFlags Or= CONVERSION_LOSS_SIGN
    If SourceType.IsSigned = 0 AndAlso TargetType.IsSigned <> 0 AndAlso _
       TargetType.BitWidth <= SourceType.BitWidth Then LossFlags Or= CONVERSION_LOSS_RANGE
    Return LossFlags
End Function

' -------------------------------------------------------------------------
' Strict compiler-value decoding
' -------------------------------------------------------------------------

Function ConversionIntegerMagnitude(ByRef ValueText As Const String, _
    ByRef MagnitudeOut As ULongInt, ByRef NegativeOut As Integer) As Integer
    Dim As Integer Position = 1
    Dim As Integer DigitValue
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    MagnitudeOut = 0
    NegativeOut = 0
    If Len(ValueText) < 1 OrElse Len(ValueText) > 21 Then Return 0
    If Left(ValueText, 1) = "-" Then
        NegativeValue = -1
        Position += 1
    End If
    If Position > Len(ValueText) Then Return 0
    Do While Position <= Len(ValueText)
        DigitValue = Asc(ValueText, Position) - Asc("0")
        If DigitValue < 0 OrElse DigitValue > 9 Then Return 0
        ' Check before multiplying, including the ULongInt maximum itself.
        If Magnitude > (&hffffffffffffffffull - CULngInt(DigitValue)) \ 10ull Then Return 0
        Magnitude = Magnitude * 10ull + CULngInt(DigitValue)
        Position += 1
    Loop
    If NegativeValue <> 0 AndAlso Magnitude > &h8000000000000000ull Then Return 0
    MagnitudeOut = Magnitude
    NegativeOut = (NegativeValue <> 0 AndAlso Magnitude <> 0)
    Return -1
End Function

Function ConversionFloatBits(ByRef ValueText As Const String, ByRef BitsOut As ULongInt) As Integer
    Dim As Integer DigitValue
    Dim As String CharacterText
    Dim As ULongInt BitsValue
    BitsOut = 0
    If Len(ValueText) <> 18 OrElse Left(ValueText, 2) <> "0x" Then Return 0
    For Position As Integer = 3 To 18
        CharacterText = UCase(Mid(ValueText, Position, 1))
        DigitValue = InStr("0123456789ABCDEF", CharacterText) - 1
        If DigitValue < 0 Then Return 0
        BitsValue = (BitsValue Shl 4) Or CULngInt(DigitValue)
    Next Position
    BitsOut = BitsValue
    Return -1
End Function

' -------------------------------------------------------------------------
' Exact known values narrow a possible type-domain warning
' -------------------------------------------------------------------------

Function ConversionIntegerFits(ByVal Magnitude As ULongInt, ByVal IsNegative As Integer, _
    ByRef TargetType As Const ConversionNumericType) As Integer
    Dim As ULongInt LimitValue
    Dim As Integer SignificantBits
    Dim As Integer PrecisionBits
    If ConversionTypeValid(TargetType, -1) = 0 OrElse TargetType.IsBoolean <> 0 Then Return 0
    If TargetType.IsFloating <> 0 Then
        PrecisionBits = IIf(TargetType.BitWidth = 32, 24, 53)
        ' Large powers of two can be represented exactly. Counting the
        ' original magnitude's bits alone would falsely reject those values.
        If Magnitude = 0 Then Return -1
        Do While (Magnitude And 1ull) = 0
            Magnitude Shr= 1
        Loop
        Do While Magnitude > 0
            SignificantBits += 1
            Magnitude Shr= 1
        Loop
        Return (SignificantBits <= PrecisionBits)
    End If
    ' This decoder carries only a 64-bit magnitude. Every such magnitude
    ' fits a signed 128-bit destination; unsigned storage still rejects
    ' negative values. Do not shift the 64-bit carrier by a wide bit count.
    If TargetType.BitWidth = 128 Then Return (TargetType.IsSigned OrElse IsNegative = 0)
    If TargetType.IsSigned <> 0 Then
        LimitValue = 1ull Shl (TargetType.BitWidth - 1)
        If IsNegative <> 0 Then Return (Magnitude <= LimitValue)
        Return (Magnitude < LimitValue)
    End If
    If IsNegative <> 0 Then Return 0
    ' Shifting a 64-bit one by 64 is not a portable maximum calculation.
    If TargetType.BitWidth = 64 Then Return -1
    LimitValue = (1ull Shl TargetType.BitWidth) - 1ull
    Return (Magnitude <= LimitValue)
End Function

Function ConversionFloatFits(ByVal BitsValue As ULongInt, _
    ByRef TargetType As Const ConversionNumericType) As Integer
    Dim As ConversionFloat64 FloatingValue
    Dim As Double UpperLimit = 1.0
    Dim As Double LowerLimit
    Dim As Integer ValueBits
    Dim As Integer NonfiniteValue
    If ConversionTypeValid(TargetType, -1) = 0 OrElse TargetType.IsBoolean <> 0 Then Return 0
    FloatingValue.Bits = BitsValue
    ' The eleven all-one exponent bits identify infinities and NaNs.
    NonfiniteValue = ((BitsValue And &h7ff0000000000000ull) = &h7ff0000000000000ull)
    If TargetType.IsFloating <> 0 Then
        If TargetType.BitWidth = 64 Then Return -1
        If NonfiniteValue <> 0 Then
            ' Infinity preserves its value. A NaN's payload can be narrowed;
            ' do not claim that an arbitrary NaN payload is preserved.
            Return ((BitsValue And &h000fffffffffffffull) = 0)
        End If
        ' The maximum finite binary32 value, represented exactly as binary64.
        Dim As ConversionFloat64 LargestSingle
        LargestSingle.Bits = &h47efffffe0000000ull
        If Abs(FloatingValue.Value) > LargestSingle.Value Then Return 0
        Return (CDbl(CSng(FloatingValue.Value)) = FloatingValue.Value)
    End If
    If NonfiniteValue <> 0 Then Return 0
    If Fix(FloatingValue.Value) <> FloatingValue.Value Then Return 0
    ValueBits = TargetType.BitWidth
    If TargetType.IsSigned <> 0 Then ValueBits -= 1
    For BitIndex As Integer = 1 To ValueBits
        UpperLimit *= 2.0
    Next BitIndex
    If TargetType.IsSigned <> 0 Then LowerLimit = -UpperLimit
    ' Exclusive upper bounds avoid rounding ULongInt's maximum to 2^64.
    Return (FloatingValue.Value >= LowerLimit AndAlso FloatingValue.Value < UpperLimit)
End Function

Function ConversionValueFits(ByRef ValueKind As Const String, ByRef ValueText As Const String, _
    ByRef TargetType As Const ConversionNumericType) As Integer
    Dim As ULongInt Magnitude
    Dim As ULongInt BitsValue
    Dim As Integer IsNegative
    Select Case ValueKind
    Case "signed", "unsigned"
        If ConversionIntegerMagnitude(ValueText, Magnitude, IsNegative) = 0 Then Return 0
        If ValueKind = "unsigned" AndAlso Left(ValueText, 1) = "-" Then Return 0
        If ValueKind = "signed" AndAlso IsNegative = 0 AndAlso Magnitude > &h7fffffffffffffffull Then Return 0
        Return ConversionIntegerFits(Magnitude, IsNegative, TargetType)
    Case "float64-bits"
        If ConversionFloatBits(ValueText, BitsValue) = 0 Then Return 0
        Return ConversionFloatFits(BitsValue, TargetType)
    End Select
    Return 0
End Function

#EndIf
' end of fb_linter_conversion_policy.bi
