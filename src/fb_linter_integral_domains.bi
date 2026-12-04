' Project: fb-linter integer domain infrastructure
' File: fb_linter_integral_domains.bi
' Purpose: Compare bounded integer sets without signed host overflow.
' Responsibilities: Canonical endpoints, modular conversions and relation proofs.
' This file intentionally does NOT parse BASIC or infer compiler-selected types.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_INTEGRAL_DOMAINS_BI
#Define FB_LINTER_INTEGRAL_DOMAINS_BI

' A negative endpoint stores its magnitude, including 2^63, in ULongInt.
' This avoids negating the signed minimum or converting a full-width unsigned
' maximum to LongInt. All intervals are inclusive and ordered mathematically.
' These caller-owned values contain no compiler handles or shared state.
Type IntegralBound
    Negative As Integer
    Magnitude As ULongInt
End Type

Type IntegralInterval
    Lower As IntegralBound
    Upper As IntegralBound
End Type

Type IntegralDomain
    Bits As Integer
    SignedValue As Integer
    Count As Integer
    Exact As Integer
    Intervals(0 To 1) As IntegralInterval
End Type

Const INTEGRAL_BOUND_MAX As ULongInt = &hffffffffffffffffull
Const INTEGRAL_DOMAIN_SCRATCH As Integer = 8

' -------------------------------------------------------------------------
' Checked endpoints and primitive type limits
' -------------------------------------------------------------------------

Function IntegralBoundValid(ByRef Value As IntegralBound) As Integer
    Return ((Value.Negative = 0 OrElse Value.Negative = -1) AndAlso _
        (Value.Negative = 0 OrElse Value.Magnitude > 0))
End Function

Function IntegralBoundCompare(ByRef LeftValue As IntegralBound, ByRef RightValue As IntegralBound) As Integer
    If LeftValue.Negative <> RightValue.Negative Then
        If LeftValue.Negative Then Return -1 Else Return 1
    End If
    If LeftValue.Magnitude = RightValue.Magnitude Then Return 0
    Dim As Integer Ordering = IIf(LeftValue.Magnitude < RightValue.Magnitude, -1, 1)
    If LeftValue.Negative Then Ordering = -Ordering
    Return Ordering
End Function

Function IntegralBoundParse(ByVal TextValue As String, ByRef Value As IntegralBound) As Integer
    Dim As IntegralBound EmptyValue, Parsed
    Value = EmptyValue
    If Len(TextValue) < 1 OrElse Len(TextValue) > 21 Then Return 0
    If Left(TextValue, 1) = "-" Then Parsed.Negative = -1: TextValue = Mid(TextValue, 2)
    If Len(TextValue) < 1 OrElse Len(TextValue) > 20 Then Return 0
    If Len(TextValue) > 1 AndAlso Left(TextValue, 1) = "0" Then Return 0
    For Position As Integer = 1 To Len(TextValue)
        Dim As Integer Digit = Asc(TextValue, Position) - Asc("0")
        If Digit < 0 OrElse Digit > 9 Then Return 0
        ' Test before multiply/add. No host integer overflow is intentional.
        If Parsed.Magnitude > (INTEGRAL_BOUND_MAX - CULngInt(Digit)) \ 10ull Then Return 0
        Parsed.Magnitude = Parsed.Magnitude * 10ull + CULngInt(Digit)
    Next Position
    If IntegralBoundValid(Parsed) = 0 Then Return 0
    Value = Parsed
    Return -1
End Function

Function IntegralBoundText(ByRef Value As IntegralBound) As String
    If IntegralBoundValid(Value) = 0 Then Return ""
    Return IIf(Value.Negative, "-", "") + LTrim(Str(Value.Magnitude))
End Function

Function IntegralTypeDomain(ByVal Bits As Integer, ByVal SignedValue As Integer, ByRef Domain As IntegralDomain) As Integer
    Dim As IntegralDomain EmptyDomain, Result
    Domain = EmptyDomain
    If Bits <> 8 AndAlso Bits <> 16 AndAlso Bits <> 32 AndAlso Bits <> 64 Then Return 0
    If SignedValue <> 0 AndAlso SignedValue <> -1 Then Return 0
    Result.Bits = Bits: Result.SignedValue = SignedValue: Result.Count = 1: Result.Exact = -1
    If SignedValue Then
        Result.Intervals(0).Lower.Negative = -1
        Result.Intervals(0).Lower.Magnitude = 1ull Shl (Bits - 1)
        Result.Intervals(0).Upper.Magnitude = Result.Intervals(0).Lower.Magnitude - 1ull
    ElseIf Bits = 64 Then
        Result.Intervals(0).Upper.Magnitude = INTEGRAL_BOUND_MAX
    Else
        Result.Intervals(0).Upper.Magnitude = (1ull Shl Bits) - 1ull
    End If
    Domain = Result
    Return -1
End Function

Function IntegralDomainValid(ByRef Domain As IntegralDomain) As Integer
    Dim As IntegralDomain Limits
    If IntegralTypeDomain(Domain.Bits, Domain.SignedValue, Limits) = 0 OrElse _
       Domain.Count < 1 OrElse Domain.Count > 2 OrElse (Domain.Exact <> 0 AndAlso Domain.Exact <> -1) Then Return 0
    For Slot As Integer = 0 To Domain.Count - 1
        With Domain.Intervals(Slot)
            If IntegralBoundValid(.Lower) = 0 OrElse IntegralBoundValid(.Upper) = 0 Then Return 0
            If IntegralBoundCompare(.Lower, .Upper) > 0 OrElse _
               IntegralBoundCompare(.Lower, Limits.Intervals(0).Lower) < 0 OrElse _
               IntegralBoundCompare(.Upper, Limits.Intervals(0).Upper) > 0 Then Return 0
            If Slot > 0 Then
                If IntegralBoundCompare(Domain.Intervals(Slot - 1).Upper, .Lower) >= 0 Then Return 0
            End If
        End With
    Next Slot
    Return -1
End Function

' -------------------------------------------------------------------------
' Modular integer conversion, including disconnected signedness images
' -------------------------------------------------------------------------

Function IntegralBoundResidue(ByRef Value As IntegralBound, ByVal Mask As ULongInt) As ULongInt
    If Value.Negative Then
        ' Negative zero is excluded. Therefore complement-plus-one cannot
        ' overflow ULongInt, even when the magnitude is the signed minimum.
        Return ((Not Value.Magnitude) + 1ull) And Mask
    End If
    Return Value.Magnitude And Mask
End Function

Function IntegralResidueBound(ByVal Residue As ULongInt, ByVal Bits As Integer, ByVal SignedValue As Integer) As IntegralBound
    Dim As IntegralBound Value
    If SignedValue AndAlso Residue >= (1ull Shl (Bits - 1)) Then
        Value.Negative = -1
        If Bits = 64 Then
            Value.Magnitude = (Not Residue) + 1ull
        Else
            Value.Magnitude = (1ull Shl Bits) - Residue
        End If
    Else
        Value.Magnitude = Residue
    End If
    Return Value
End Function

Sub IntegralResidueInterval(ByVal LowerResidue As ULongInt, ByVal UpperResidue As ULongInt, _
    ByVal Bits As Integer, ByVal SignedValue As Integer, Scratch() As IntegralInterval, ByRef Count As Integer)
    Dim As ULongInt Pivot = 1ull Shl (Bits - 1)
    If SignedValue AndAlso LowerResidue < Pivot AndAlso UpperResidue >= Pivot Then
        Scratch(Count).Lower = IntegralResidueBound(LowerResidue, Bits, SignedValue)
        Scratch(Count).Upper = IntegralResidueBound(Pivot - 1ull, Bits, SignedValue): Count += 1
        Scratch(Count).Lower = IntegralResidueBound(Pivot, Bits, SignedValue)
        Scratch(Count).Upper = IntegralResidueBound(UpperResidue, Bits, SignedValue): Count += 1
    Else
        Scratch(Count).Lower = IntegralResidueBound(LowerResidue, Bits, SignedValue)
        Scratch(Count).Upper = IntegralResidueBound(UpperResidue, Bits, SignedValue): Count += 1
    End If
End Sub

Function IntegralIntervalsTouch(ByRef LeftValue As IntegralInterval, ByRef RightValue As IntegralInterval) As Integer
    If IntegralBoundCompare(RightValue.Lower, LeftValue.Upper) <= 0 Then Return -1
    Dim As IntegralBound Successor = LeftValue.Upper
    If Successor.Negative Then
        Successor.Magnitude -= 1ull
        If Successor.Magnitude = 0 Then Successor.Negative = 0
    Else
        If Successor.Magnitude = INTEGRAL_BOUND_MAX Then Return 0
        Successor.Magnitude += 1ull
    End If
    Return (IntegralBoundCompare(RightValue.Lower, Successor) = 0)
End Function

Function IntegralDomainProject(ByRef InputDomain As IntegralDomain, ByVal Bits As Integer, _
    ByVal SignedValue As Integer, ByRef OutputDomain As IntegralDomain) As Integer
    Dim As IntegralDomain EmptyDomain, Limits, Result, SourceDomain = InputDomain
    OutputDomain = EmptyDomain
    If IntegralDomainValid(SourceDomain) = 0 OrElse IntegralTypeDomain(Bits, SignedValue, Limits) = 0 Then Return 0
    Dim As ULongInt Mask = Limits.Intervals(0).Upper.Magnitude
    If Bits = 64 Then Mask = INTEGRAL_BOUND_MAX Else Mask = (1ull Shl Bits) - 1ull
    Dim As IntegralInterval Scratch(0 To INTEGRAL_DOMAIN_SCRATCH - 1)
    Dim As Integer Count
    For Slot As Integer = 0 To SourceDomain.Count - 1
        Dim As IntegralInterval Part = SourceDomain.Intervals(Slot)
        If Bits < 64 Then
            Dim As ULongInt Span
            If Part.Lower.Negative AndAlso Part.Upper.Negative Then
                Span = Part.Lower.Magnitude - Part.Upper.Magnitude
            ElseIf Part.Lower.Negative Then
                ' Both endpoints fit one primitive type. Their summed
                ' magnitudes cannot exceed the unsigned 64-bit maximum.
                Span = Part.Lower.Magnitude + Part.Upper.Magnitude
            Else
                Span = Part.Upper.Magnitude - Part.Lower.Magnitude
            End If
            If Span >= Mask Then
                Limits.Exact = SourceDomain.Exact: OutputDomain = Limits: Return -1
            End If
        End If
        Dim As ULongInt LowerResidue = IntegralBoundResidue(Part.Lower, Mask)
        Dim As ULongInt UpperResidue = IntegralBoundResidue(Part.Upper, Mask)
        ' One source interval can wrap once and split again at the destination
        ' sign bit. Two source intervals therefore need at most eight slots.
        If LowerResidue > UpperResidue Then
            IntegralResidueInterval LowerResidue, Mask, Bits, SignedValue, Scratch(), Count
            IntegralResidueInterval 0ull, UpperResidue, Bits, SignedValue, Scratch(), Count
        Else
            IntegralResidueInterval LowerResidue, UpperResidue, Bits, SignedValue, Scratch(), Count
        End If
    Next Slot
    For Slot As Integer = 1 To Count - 1
        Dim As IntegralInterval Item = Scratch(Slot)
        Dim As Integer Position = Slot
        Do While Position > 0
            If IntegralBoundCompare(Scratch(Position - 1).Lower, Item.Lower) <= 0 Then Exit Do
            Scratch(Position) = Scratch(Position - 1): Position -= 1
        Loop
        Scratch(Position) = Item
    Next Slot
    Dim As Integer Merged
    For Slot As Integer = 0 To Count - 1
        If Merged > 0 AndAlso IntegralIntervalsTouch(Scratch(Merged - 1), Scratch(Slot)) Then
            If IntegralBoundCompare(Scratch(Slot).Upper, Scratch(Merged - 1).Upper) > 0 Then _
                Scratch(Merged - 1).Upper = Scratch(Slot).Upper
        Else
            Scratch(Merged) = Scratch(Slot): Merged += 1
        End If
    Next Slot
    If Merged > 2 Then
        ' Arbitrary caller-supplied disconnected sets can need more intervals.
        ' Keep a sound superset, explicitly marked inexact, instead of silently
        ' dropping a piece. Primitive full-type conversions remain exact.
        Limits.Exact = 0: OutputDomain = Limits: Return -1
    End If
    Result.Bits = Bits: Result.SignedValue = SignedValue: Result.Exact = SourceDomain.Exact: Result.Count = Merged
    For Slot As Integer = 0 To Merged - 1
        Result.Intervals(Slot) = Scratch(Slot)
    Next Slot
    If IntegralDomainValid(Result) = 0 Then Return 0
    OutputDomain = Result
    Return -1
End Function

' -------------------------------------------------------------------------
' Universal relation proofs over inclusive interval unions
' -------------------------------------------------------------------------

Function IntegralIntervalRelation(ByRef LeftValue As IntegralInterval, ByRef RightValue As IntegralInterval, _
    ByVal OperatorText As String, ByRef Known As Integer, ByRef Truth As Integer) As Integer
    Known = 0: Truth = 0
    Select Case OperatorText
    Case "equal", "not-equal"
        If IntegralBoundCompare(LeftValue.Upper, RightValue.Lower) < 0 OrElse _
           IntegralBoundCompare(RightValue.Upper, LeftValue.Lower) < 0 Then
            Known = -1
        ElseIf IntegralBoundCompare(LeftValue.Lower, LeftValue.Upper) = 0 AndAlso _
               IntegralBoundCompare(RightValue.Lower, RightValue.Upper) = 0 AndAlso _
               IntegralBoundCompare(LeftValue.Lower, RightValue.Lower) = 0 Then
            Known = -1: Truth = -1
        End If
        If Known AndAlso OperatorText = "not-equal" Then Truth = Not Truth
    Case "less-than", "less-or-equal"
        Dim As Integer HighLow = IntegralBoundCompare(LeftValue.Upper, RightValue.Lower)
        Dim As Integer LowHigh = IntegralBoundCompare(LeftValue.Lower, RightValue.Upper)
        If HighLow < 0 OrElse (HighLow = 0 AndAlso OperatorText = "less-or-equal") Then
            Known = -1: Truth = -1
        ElseIf LowHigh > 0 OrElse (LowHigh = 0 AndAlso OperatorText = "less-than") Then
            Known = -1
        End If
    Case "greater-than", "greater-or-equal"
        Return IntegralIntervalRelation(RightValue, LeftValue, _
            IIf(OperatorText = "greater-than", "less-than", "less-or-equal"), Known, Truth)
    Case Else: Return 0
    End Select
    Return -1
End Function

Function IntegralDomainRelation(ByRef LeftDomain As IntegralDomain, ByRef RightDomain As IntegralDomain, _
    ByVal OperatorText As String, ByRef Known As Integer, ByRef Truth As Integer) As Integer
    Known = 0: Truth = 0
    If IntegralDomainValid(LeftDomain) = 0 OrElse IntegralDomainValid(RightDomain) = 0 Then Return 0
    Dim As Integer Seen, ResultTruth
    For LeftSlot As Integer = 0 To LeftDomain.Count - 1
        For RightSlot As Integer = 0 To RightDomain.Count - 1
            Dim As Integer PartKnown, PartTruth
            If IntegralIntervalRelation(LeftDomain.Intervals(LeftSlot), RightDomain.Intervals(RightSlot), _
                OperatorText, PartKnown, PartTruth) = 0 Then Return 0
            If PartKnown = 0 Then Return -1
            If Seen AndAlso PartTruth <> ResultTruth Then Return -1
            Seen = -1: ResultTruth = PartTruth
        Next RightSlot
    Next LeftSlot
    Known = Seen: Truth = ResultTruth
    Return -1
End Function

#EndIf
' end of fb_linter_integral_domains.bi
