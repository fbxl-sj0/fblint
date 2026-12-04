' Project: fb-linter
' File: fb_linter_bit_mask_facts.bi
' Purpose: Prove constant and ineffective typed integer mask comparisons.
' Responsibilities: Forced bits, native conversions and aligned boundaries.
' This file intentionally does NOT evaluate source text or remove side effects.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BIT_MASK_FACTS_BI
#Define FB_LINTER_BIT_MASK_FACTS_BI

' -------------------------------------------------------------------------
' Fixed bits and selected integer conversions
' -------------------------------------------------------------------------

Private Function BitMaskRangeBits(ByRef Value As NumericRangeValue, ByVal BitWidth As Integer) As ULongInt
    Dim As ULongInt Bits = Value.Magnitude
    If Value.NegativeValue AndAlso Value.Magnitude <> 0 Then Bits = Not(Value.Magnitude - 1)
    Return Bits And NumericRangeMask(BitWidth)
End Function

Private Sub BitMaskRangeValue(ByVal Bits As ULongInt, ByRef NumericType As ConversionNumericType, _
    ByRef Value As NumericRangeValue)
    Dim As ULongInt WidthMask = NumericRangeMask(NumericType.BitWidth)
    Bits And= WidthMask
    Value.NegativeValue = 0: Value.Magnitude = Bits
    If NumericType.IsSigned AndAlso (Bits And (1ull Shl (NumericType.BitWidth - 1))) Then
        Value.NegativeValue = -1
        Value.Magnitude = (Not(Bits) And WidthMask) + 1ull
    End If
End Sub

Private Sub BitMaskFixedRange(ByVal KnownZero As ULongInt, ByVal KnownOne As ULongInt, _
    ByRef NumericType As ConversionNumericType, ByRef ValueRange As NumericOperandRange)
    Dim As ULongInt SignBit = 1ull Shl (NumericType.BitWidth - 1)
    Dim As ULongInt MinimumBits = KnownOne
    Dim As ULongInt MaximumBits = NumericRangeMask(NumericType.BitWidth) And Not KnownZero
    ' Signed order places the sign-set half before the sign-clear half.
    ' An unknown sign therefore belongs in the minimum, not the maximum.
    If NumericType.IsSigned Then
        If (KnownZero And SignBit) = 0 Then MinimumBits Or= SignBit
        If (KnownOne And SignBit) = 0 Then MaximumBits And= Not SignBit
    End If
    BitMaskRangeValue MinimumBits, NumericType, ValueRange.Minimum
    BitMaskRangeValue MaximumBits, NumericType, ValueRange.Maximum
End Sub

Private Sub BitMaskInputBits(ByRef ValueRange As NumericOperandRange, ByRef NumericType As ConversionNumericType, _
    ByRef KnownZero As ULongInt, ByRef KnownOne As ULongInt)
    Dim As ULongInt MinimumBits = BitMaskRangeBits(ValueRange.Minimum, NumericType.BitWidth)
    Dim As ULongInt MaximumBits = BitMaskRangeBits(ValueRange.Maximum, NumericType.BitWidth)
    Dim As ULongInt FixedMask = NumericRangeMask(NumericType.BitWidth)
    ' Only the common high prefix is fixed throughout an interval. A bit
    ' below the first differing endpoint bit can change inside the interval.
    For BitIndex As Integer = NumericType.BitWidth - 1 To 0 Step -1
        If ((MinimumBits Xor MaximumBits) And (1ull Shl BitIndex)) Then
            FixedMask And= Not NumericRangeMask(BitIndex + 1)
            Exit For
        End If
    Next BitIndex
    KnownOne = MinimumBits And FixedMask
    KnownZero = Not MinimumBits And FixedMask
End Sub

Private Sub BitMaskConvertBits(ByRef KnownZero As ULongInt, ByRef KnownOne As ULongInt, _
    ByRef AffectedBits As ULongInt, ByRef SourceType As ConversionNumericType, ByRef TargetType As ConversionNumericType)
    Dim As ULongInt TargetMask = NumericRangeMask(TargetType.BitWidth)
    If TargetType.BitWidth > SourceType.BitWidth Then
        Dim As ULongInt ExtensionMask = TargetMask And Not NumericRangeMask(SourceType.BitWidth)
        Dim As ULongInt SignBit = 1ull Shl (SourceType.BitWidth - 1)
        If SourceType.IsSigned Then
            If KnownZero And SignBit Then KnownZero Or= ExtensionMask
            If KnownOne And SignBit Then KnownOne Or= ExtensionMask
            If AffectedBits And SignBit Then AffectedBits Or= ExtensionMask
        Else
            KnownZero Or= ExtensionMask
        End If
    End If
    ' Narrowing preserves only the destination bits. Later widening must use
    ' this destination's signedness, so every explicit cast is retained.
    KnownZero And= TargetMask: KnownOne And= TargetMask: AffectedBits And= TargetMask
    SourceType = TargetType
End Sub

' -------------------------------------------------------------------------
' A relation changes only at the boundary between adjacent integer blocks
' -------------------------------------------------------------------------

Private Function BitMaskBoundaryUnaffected(ByRef OperationText As String, ByVal ExpectedBits As ULongInt, _
    ByVal AffectedBits As ULongInt, ByRef NumericType As ConversionNumericType) As Integer
    Dim As ULongInt WidthMask = NumericRangeMask(NumericType.BitWidth)
    Dim As ULongInt SignBit = 1ull Shl (NumericType.BitWidth - 1)
    Dim As ULongInt MinimumBits = 0, MaximumBits = WidthMask
    If NumericType.IsSigned Then MinimumBits = SignBit: MaximumBits = SignBit - 1
    Dim As ULongInt Boundary = ExpectedBits
    Select Case OperationText
    Case "greater-than", "less-or-equal"
        If ExpectedBits = MaximumBits Then Return -1
        If Boundary = WidthMask Then
            Boundary = 0
        Else
            Boundary += 1ull
        End If
    Case "less-than", "greater-or-equal"
        ' The type-boundary policy owns this comparison when a nonzero
        ' mask adds no information. A zero mask still has direct identity advice.
        If ExpectedBits = MinimumBits Then Return (AffectedBits = 0)
    Case Else: Return 0
    End Select
    Dim As Integer BitLimit = NumericType.BitWidth
    If NumericType.IsSigned Then BitLimit -= 1
    Dim As Integer LowBits
    Do While LowBits < BitLimit
        If Boundary And (1ull Shl LowBits) Then Exit Do
        LowBits += 1
    Loop
    ' The boundary need only be aligned, not a power of two. For example,
    ' 24 separates two eight-value blocks, so changing bits 0..2 cannot cross
    ' it. Signed comparisons also preserve the sign bit at the zero boundary.
    Return ((AffectedBits And Not NumericRangeMask(LowBits)) = 0)
End Function

Private Function NumericBitMaskFacts(ByVal MaskedRow As LongInt, ByVal ComparedRow As LongInt, _
    ByVal ComparisonInput As LongInt, ByRef OperationText As String, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As ConversionNumericType CastTypes(0 To NUMERIC_SEMANTIC_DEPTH_LIMIT)
    Dim As Integer CastCount
    Do
        MaskedRow = ExpressionProvenanceOriginal(MaskedRow, OriginHeads(), NextOrigins(), WorkLeft)
        WorkLeft -= 1: If WorkLeft < 0 OrElse MaskedRow = 0 Then Return 0
        Dim As LongInt CastRow = Schema27Find("EX", Schema27Value(MaskedRow, 1))
        If Schema27Value(CastRow, 2) <> "cast" Then Exit Do
        If CastCount > UBound(CastTypes) Then WorkLeft = -1: Return 0
        If NumericSemanticExpressionType(MaskedRow, CastTypes(CastCount)) = 0 OrElse _
           CastTypes(CastCount).IsFloating Then Return 0
        CastCount += 1
        MaskedRow = Schema27Find("E", Schema27Value(CastRow, 4))
    Loop
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(MaskedRow, 1))
    If Schema27Value(OperandRow, 2) <> "binary" OrElse Schema27Value(MaskedRow, 11) = "overloaded" Then Return 0
    Dim As String MaskOperation = Schema27Value(OperandRow, 3)
    If MaskOperation <> "and" AndAlso MaskOperation <> "or" AndAlso MaskOperation <> "xor" Then Return 0
    Dim As ConversionNumericType MaskType, ComparisonType
    If NumericSemanticExpressionType(MaskedRow, MaskType) = 0 OrElse MaskType.IsFloating OrElse _
       NumericSemanticExpressionType(ComparisonInput, ComparisonType) = 0 OrElse ComparisonType.IsFloating Then Return 0
    Dim As LongInt MaskId = Schema27Number(MaskedRow, 1)
    Dim As LongInt LeftRow = NumericSelectedOperand(MaskId, 0), RightRow = NumericSelectedOperand(MaskId, -1)
    Dim As ULongInt MaskBits, ExpectedBits
    Dim As LongInt OtherOriginal = Schema27Find("E", Schema27Value(OperandRow, 4)), OtherSelected = LeftRow
    If NumericIntegerBits(RightRow, MaskType, MaskBits) = 0 Then
        If NumericIntegerBits(LeftRow, MaskType, MaskBits) = 0 Then Return 0
        OtherOriginal = Schema27Find("E", Schema27Value(OperandRow, 5)): OtherSelected = RightRow
    End If
    If NumericIntegerBits(ComparedRow, ComparisonType, ExpectedBits) = 0 Then Return 0
    Dim As NumericOperandRange OtherRange
    If NumericRangeForOperand(OtherOriginal, OtherSelected, OtherRange) = 0 Then NumericRangeForType MaskType, OtherRange
    Dim As ULongInt KnownZero, KnownOne, AffectedBits = MaskBits
    BitMaskInputBits OtherRange, MaskType, KnownZero, KnownOne
    Select Case MaskOperation
    Case "and"
        KnownZero Or= Not MaskBits And NumericRangeMask(MaskType.BitWidth)
        KnownOne And= MaskBits
    Case "or"
        KnownZero And= Not MaskBits: KnownOne Or= MaskBits
    Case "xor"
        Dim As ULongInt PreviousZero = KnownZero
        KnownZero = (KnownZero And Not MaskBits) Or (KnownOne And MaskBits)
        KnownOne = (KnownOne And Not MaskBits) Or (PreviousZero And MaskBits)
    End Select
    Dim As ConversionNumericType ResultType = MaskType
    For CastIndex As Integer = CastCount - 1 To 0 Step -1
        BitMaskConvertBits KnownZero, KnownOne, AffectedBits, ResultType, CastTypes(CastIndex)
    Next CastIndex
    BitMaskConvertBits KnownZero, KnownOne, AffectedBits, ResultType, ComparisonType
    If OperationText = "equal" OrElse OperationText = "not-equal" Then
        If (ExpectedBits And KnownZero) OrElse (KnownOne And Not ExpectedBits) Then Return 8
    End If
    If MaskOperation <> "xor" OrElse (MaskBits = 0 AndAlso ExpectedBits = 0 AndAlso _
       ComparisonType.IsSigned = 0 AndAlso (OperationText = "less-than" OrElse OperationText = "greater-or-equal")) Then
        Dim As NumericOperandRange MaskRange, ExpectedRange
        BitMaskFixedRange KnownZero, KnownOne, ComparisonType, MaskRange
        BitMaskRangeValue ExpectedBits, ComparisonType, ExpectedRange.Minimum
        ExpectedRange.Maximum = ExpectedRange.Minimum
        If NumericRangeTruth(OperationText, MaskRange, ExpectedRange) <> 0 Then Return 8
    End If
    If MaskOperation = "or" OrElse MaskOperation = "xor" Then
        If BitMaskBoundaryUnaffected(OperationText, ExpectedBits, AffectedBits, ComparisonType) Then Return 64
    End If
    Return 0
End Function

#EndIf
' end of fb_linter_bit_mask_facts.bi
