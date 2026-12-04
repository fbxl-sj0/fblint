' Project: fb-linter compiler-backed selection checks
' File: fb_linter_case_rules.bi
' Purpose: Check accepted CASE alternatives against selected compiler inputs.
' Responsibilities: Ordered comparison domains and cumulative first-match coverage.
' This file intentionally does NOT parse source or reproduce type promotion.
'
' The compiler records the actual operands before folding or runtime lowering.
' Numeric sets use sortable selector bits, preserving exact 64-bit boundaries.
' A signed selector compared as unsigned has two monotonic ordered regions.
' Branch direction is retained because inverse floating tests also admit NaN.
'
' This single-threaded pass stages findings for one complete model. Unknown
' alternatives discard previous coverage, since a call may modify a selector
' that the compiler reads directly. Work or storage exhaustion publishes no
' partially checked findings. The next root always starts with fresh state.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_CASE_RULES_BI
#Define FB_LINTER_CASE_RULES_BI

Const CASE_MAX_COMPARISONS As LongInt = 16777216

Type CaseSelectedValue
    ExpressionRow As LongInt
    ValueKind As String
    ValueText As String
End Type

Type CasePendingFinding
    HeaderRow As LongInt
    ExpressionRow As LongInt
    RuleId As String
    MessageText As String
End Type

Union CaseDoubleBits
    Bits As ULongInt
    RealValue As Double
End Union

Union CaseSingleBits
    Bits As ULong
    RealValue As Single
End Union

Type CaseInterval
    LowKey As String
    HighKey As String
    LowInfinite As Integer
    HighInfinite As Integer
    LowOpen As Integer
    HighOpen As Integer
    NextIndex As LongInt
End Type

Type CaseFrame
    Identity As LongInt
    SelectorType As Integer
    EnumId As LongInt
    StringKind As String
    DomainLow As ULongInt
    DomainHigh As ULongInt
    FirstInterval As LongInt
    EqualityGeneration As LongInt
    Valid As Integer
    MembersKnown As Integer
    NanCovered As Integer
End Type

Type CaseEquality
    FrameId As LongInt
    Generation As LongInt
    Signature As String
    HashNext As LongInt
End Type

Dim Shared CaseIntervals() As CaseInterval
Dim Shared CaseEqualities() As CaseEquality
Dim Shared CaseEqualityHeads() As LongInt
Dim Shared As LongInt CaseIntervalCount, CaseEqualityCount
Dim Shared As LongInt CaseComparisonCount, CaseRetainedChars
Dim Shared As Integer CaseCoverageComplete

' -------------------------------------------------------------------------
' Compiler-selected numeric comparison domains
' -------------------------------------------------------------------------

Function CaseChargeWork() As Integer
    CaseComparisonCount += 1
    If CaseComparisonCount > CASE_MAX_COMPARISONS Then CaseCoverageComplete = 0
    Return CaseCoverageComplete
End Function

Function CaseIntegerBits(ByVal TypeIndex As Integer) As Integer
    If TypeIndex < 0 OrElse TypeIndex > 26 Then Return 0
    If ConstantNumericTypeClasses(TypeIndex) <> "integer" Then Return 0
    Select Case ConstantNumericTypeBytes(TypeIndex)
    Case 1, 2, 4, 8: Return CInt(ConstantNumericTypeBytes(TypeIndex) * 8)
    End Select
    Return 0
End Function

Function CaseBitMask(ByVal BitCount As Integer) As ULongInt
    If BitCount = 64 Then Return &HFFFFFFFFFFFFFFFFULL
    Return (1ULL Shl BitCount) - 1ULL
End Function

Function CaseSignedBits(ByVal Bits As ULongInt, ByVal BitCount As Integer) As LongInt
    Select Case BitCount
    Case 8: Return CByte(Bits)
    Case 16: Return CShort(Bits)
    Case 32: Return CLng(Bits)
    Case 64: Return CLngInt(Bits)
    End Select
    Return 0
End Function

Function CaseOrdinalBits(ByVal Ordinal As ULongInt, ByVal TypeIndex As Integer) As ULongInt
    Dim As Integer BitCount = CaseIntegerBits(TypeIndex)
    If BitCount > 0 Then
        If ConstantNumericTypeSigned(TypeIndex) <> 0 Then Ordinal Xor= (1ULL Shl (BitCount - 1))
        Return Ordinal
    End If
    ' IEEE sortable keys reverse negative bits and flip the positive sign bit.
    If TypeIndex = 15 Then
        If (Ordinal And &H80000000ULL) <> 0 Then Return Ordinal Xor &H80000000ULL
        Return (Not Ordinal) And &HFFFFFFFFULL
    End If
    If (Ordinal And &H8000000000000000ULL) <> 0 Then Return Ordinal Xor &H8000000000000000ULL
    Return Not Ordinal
End Function

Function CaseOrdinalReal(ByVal Ordinal As ULongInt, ByVal TypeIndex As Integer, ByVal CommonType As Integer) As Double
    Dim As CaseDoubleBits DoubleValue
    Dim As CaseSingleBits SingleValue
    Dim As ULongInt Bits = CaseOrdinalBits(Ordinal, TypeIndex)
    Dim As Integer BitCount = CaseIntegerBits(TypeIndex)
    If BitCount > 0 Then
        If ConstantNumericTypeSigned(TypeIndex) <> 0 Then
            If CommonType = 15 Then Return CSng(CaseSignedBits(Bits, BitCount))
            Return CDbl(CaseSignedBits(Bits, BitCount))
        End If
        If CommonType = 15 Then Return CSng(Bits)
        Return CDbl(Bits)
    End If
    If TypeIndex = 15 Then
        SingleValue.Bits = CULng(Bits)
        Return SingleValue.RealValue
    End If
    DoubleValue.Bits = Bits
    Return DoubleValue.RealValue
End Function

Function CaseCompareOrdinal(ByVal Ordinal As ULongInt, ByVal SelectorType As Integer, _
    ByRef Fact As CaseSelectedValue, ByVal CommonType As Integer) As Integer
    Dim As Integer BitCount = CaseIntegerBits(CommonType)
    Dim As ULongInt LeftBits, RightBits
    Dim As LongInt LeftSigned, RightSigned
    Dim As CaseDoubleBits ConstantReal
    Dim As Double LeftReal, RightReal
    If BitCount > 0 Then
        LeftBits = CaseOrdinalBits(Ordinal, SelectorType)
        If ConstantNumericTypeSigned(SelectorType) <> 0 Then _
            LeftBits = CULngInt(CaseSignedBits(LeftBits, CaseIntegerBits(SelectorType)))
        With Fact
            If .ValueKind = "unsigned" Then
                RightBits = ValULng(.ValueText)
            Else
                RightBits = CULngInt(ValLng(.ValueText))
            End If
        End With
        LeftBits And= CaseBitMask(BitCount)
        RightBits And= CaseBitMask(BitCount)
        If ConstantNumericTypeSigned(CommonType) = 0 Then
            If LeftBits < RightBits Then Return -1
            If LeftBits > RightBits Then Return 1
        Else
            LeftSigned = CaseSignedBits(LeftBits, BitCount)
            RightSigned = CaseSignedBits(RightBits, BitCount)
            If LeftSigned < RightSigned Then Return -1
            If LeftSigned > RightSigned Then Return 1
        End If
    Else
        LeftReal = CaseOrdinalReal(Ordinal, SelectorType, CommonType)
        With Fact
            Select Case .ValueKind
            Case "float64-bits"
                ConstantReal.Bits = ValULng("&H" + Mid(.ValueText, 3))
                RightReal = ConstantReal.RealValue
                If CommonType = 15 Then RightReal = CSng(RightReal)
            Case "unsigned"
                If CommonType = 15 Then
                    RightReal = CSng(ValULng(.ValueText))
                Else
                    RightReal = CDbl(ValULng(.ValueText))
                End If
            Case Else
                If CommonType = 15 Then
                    RightReal = CSng(ValLng(.ValueText))
                Else
                    RightReal = CDbl(ValLng(.ValueText))
                End If
            End Select
        End With
        If LeftReal < RightReal Then Return -1
        If LeftReal > RightReal Then Return 1
    End If
    Return 0
End Function

Function CaseSearchBound(ByRef Frame As CaseFrame, ByRef Fact As CaseSelectedValue, _
    ByVal CommonType As Integer, ByVal LowOrdinal As ULongInt, ByVal HighOrdinal As ULongInt, _
    ByVal MinimumComparison As Integer, ByRef BoundOut As ULongInt) As Integer
    Dim As ULongInt MiddleOrdinal
    Dim As Integer Found
    Do While LowOrdinal <= HighOrdinal
        CaseComparisonCount += 1
        If CaseComparisonCount > CASE_MAX_COMPARISONS Then
            CaseCoverageComplete = 0
            Return 0
        End If
        MiddleOrdinal = LowOrdinal + (HighOrdinal - LowOrdinal) \ 2ULL
        If CaseCompareOrdinal(MiddleOrdinal, Frame.SelectorType, Fact, CommonType) >= MinimumComparison Then
            BoundOut = MiddleOrdinal
            Found = -1
            If MiddleOrdinal = LowOrdinal Then Exit Do
            HighOrdinal = MiddleOrdinal - 1ULL
        Else
            If MiddleOrdinal = HighOrdinal Then Exit Do
            LowOrdinal = MiddleOrdinal + 1ULL
        End If
    Loop
    Return Found
End Function

' -------------------------------------------------------------------------
' Closed numeric sets and ordered string intervals
' -------------------------------------------------------------------------

Function CaseIntervalsOverlap(ByRef FirstInterval As CaseInterval, ByRef SecondInterval As CaseInterval) As Integer
    If FirstInterval.HighInfinite = 0 AndAlso SecondInterval.LowInfinite = 0 Then
        If FirstInterval.HighKey < SecondInterval.LowKey Then Return 0
        If FirstInterval.HighKey = SecondInterval.LowKey AndAlso (FirstInterval.HighOpen OrElse SecondInterval.LowOpen) Then Return 0
    End If
    If SecondInterval.HighInfinite = 0 AndAlso FirstInterval.LowInfinite = 0 Then
        If SecondInterval.HighKey < FirstInterval.LowKey Then Return 0
        If SecondInterval.HighKey = FirstInterval.LowKey AndAlso (SecondInterval.HighOpen OrElse FirstInterval.LowOpen) Then Return 0
    End If
    Return -1
End Function

Function CaseIntervalContains(ByRef OuterInterval As CaseInterval, ByRef InnerInterval As CaseInterval) As Integer
    If OuterInterval.LowInfinite = 0 Then
        If InnerInterval.LowInfinite Then Return 0
        If OuterInterval.LowKey > InnerInterval.LowKey Then Return 0
        If OuterInterval.LowKey = InnerInterval.LowKey AndAlso OuterInterval.LowOpen AndAlso InnerInterval.LowOpen = 0 Then Return 0
    End If
    If OuterInterval.HighInfinite = 0 Then
        If InnerInterval.HighInfinite Then Return 0
        If OuterInterval.HighKey < InnerInterval.HighKey Then Return 0
        If OuterInterval.HighKey = InnerInterval.HighKey AndAlso OuterInterval.HighOpen AndAlso InnerInterval.HighOpen = 0 Then Return 0
    End If
    Return -1
End Function

Function CaseIntervalBefore(ByRef FirstInterval As CaseInterval, ByRef SecondInterval As CaseInterval) As Integer
    If FirstInterval.HighInfinite OrElse SecondInterval.LowInfinite Then Return 0
    If FirstInterval.HighKey < SecondInterval.LowKey Then Return -1
    Return (FirstInterval.HighKey = SecondInterval.LowKey AndAlso FirstInterval.HighOpen AndAlso SecondInterval.LowOpen)
End Function

Function CaseIntervalsConnected(ByRef FirstInterval As CaseInterval, ByRef SecondInterval As CaseInterval, _
    ByVal NumericDomain As Integer) As Integer
    If CaseIntervalsOverlap(FirstInterval, SecondInterval) Then Return -1
    If FirstInterval.HighInfinite OrElse SecondInterval.LowInfinite Then Return -1
    If FirstInterval.HighKey = SecondInterval.LowKey Then Return (FirstInterval.HighOpen = 0 OrElse SecondInterval.LowOpen = 0)
    If NumericDomain = 0 Then Return 0
    Dim As ULongInt HighOrdinal = ValULng("&H" + FirstInterval.HighKey)
    If HighOrdinal = &HFFFFFFFFFFFFFFFFULL Then Return 0
    Return (HighOrdinal + 1ULL = ValULng("&H" + SecondInterval.LowKey))
End Function

Sub CaseUnionInterval(ByRef Frame As CaseFrame, ByRef NewInterval As CaseInterval)
    Dim As LongInt PreviousIndex = -1
    Dim As LongInt EntryIndex = Frame.FirstInterval
    Dim As LongInt Capacity
    Dim As Integer NumericDomain = (Len(Frame.StringKind) = 0)
    Do While EntryIndex >= 0
        If CaseChargeWork() = 0 Then Exit Sub
        If CaseIntervalBefore(CaseIntervals(EntryIndex), NewInterval) AndAlso _
           CaseIntervalsConnected(CaseIntervals(EntryIndex), NewInterval, NumericDomain) = 0 Then
            PreviousIndex = EntryIndex
            EntryIndex = CaseIntervals(EntryIndex).NextIndex
            Continue Do
        End If
        If CaseIntervalsConnected(NewInterval, CaseIntervals(EntryIndex), NumericDomain) = 0 AndAlso _
           CaseIntervalsConnected(CaseIntervals(EntryIndex), NewInterval, NumericDomain) = 0 Then Exit Do
        With CaseIntervals(EntryIndex)
            If .LowInfinite OrElse (NewInterval.LowInfinite = 0 AndAlso .LowKey < NewInterval.LowKey) Then
                NewInterval.LowKey = .LowKey
                NewInterval.LowInfinite = .LowInfinite
                NewInterval.LowOpen = .LowOpen
            ElseIf .LowKey = NewInterval.LowKey Then
                NewInterval.LowOpen = (NewInterval.LowOpen AndAlso .LowOpen)
            End If
            If .HighInfinite OrElse (NewInterval.HighInfinite = 0 AndAlso .HighKey > NewInterval.HighKey) Then
                NewInterval.HighKey = .HighKey
                NewInterval.HighInfinite = .HighInfinite
                NewInterval.HighOpen = .HighOpen
            ElseIf .HighKey = NewInterval.HighKey Then
                NewInterval.HighOpen = (NewInterval.HighOpen AndAlso .HighOpen)
            End If
            EntryIndex = .NextIndex
        End With
    Loop
    If CaseIntervalCount >= FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS OrElse _
       Len(NewInterval.LowKey) + Len(NewInterval.HighKey) > CEXPR_MAX_VALUE_CHARS - CaseRetainedChars Then
        CaseCoverageComplete = 0
        Exit Sub
    End If
    If CaseIntervalCount > UBound(CaseIntervals) Then
        Capacity = (UBound(CaseIntervals) + 1) * 2
        If Capacity > FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS Then Capacity = FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS
        ReDim Preserve CaseIntervals(0 To Capacity - 1)
    End If
    NewInterval.NextIndex = EntryIndex
    CaseIntervals(CaseIntervalCount) = NewInterval
    CaseRetainedChars += Len(NewInterval.LowKey) + Len(NewInterval.HighKey)
    If PreviousIndex >= 0 Then
        CaseIntervals(PreviousIndex).NextIndex = CaseIntervalCount
    Else
        Frame.FirstInterval = CaseIntervalCount
    End If
    CaseIntervalCount += 1
End Sub

Function CaseSetCovered(ByRef Frame As CaseFrame, Bounds() As CaseInterval, ByVal BoundCount As Integer, _
    ByRef Overlaps As Integer) As Integer
    Dim As Integer Covered = -1
    Dim As Integer ThisCovered
    Dim As LongInt EntryIndex
    Overlaps = 0
    For BoundIndex As Integer = 0 To BoundCount - 1
        ThisCovered = 0
        EntryIndex = Frame.FirstInterval
        Do While EntryIndex >= 0
            CaseComparisonCount += 1
            If CaseComparisonCount > CASE_MAX_COMPARISONS Then
                CaseCoverageComplete = 0
                Return 0
            End If
            If CaseIntervalsOverlap(CaseIntervals(EntryIndex), Bounds(BoundIndex)) Then Overlaps = -1
            If CaseIntervalContains(CaseIntervals(EntryIndex), Bounds(BoundIndex)) Then ThisCovered = -1
            EntryIndex = CaseIntervals(EntryIndex).NextIndex
        Loop
        If ThisCovered = 0 Then Covered = 0
    Next BoundIndex
    Return Covered
End Function

Function CaseEqualitySeen(ByRef Frame As CaseFrame, Bounds() As CaseInterval, ByVal BoundCount As Integer) As Integer
    Dim As String Signature
    Dim As Integer Bucket
    Dim As LongInt EntryIndex, Capacity
    If BoundCount = 0 Then Return 0
    For BoundIndex As Integer = 0 To BoundCount - 1
        With Bounds(BoundIndex)
            Signature += .LowKey + "/" + .HighKey + ";"
        End With
    Next BoundIndex
    Bucket = ConstantExpressionTextHash(LTrim(Str(Frame.Identity)) + ":" + Signature)
    EntryIndex = CaseEqualityHeads(Bucket) - 1
    Do While EntryIndex >= 0
        If CaseChargeWork() = 0 Then Return 0
        With CaseEqualities(EntryIndex)
            If .FrameId = Frame.Identity AndAlso .Generation = Frame.EqualityGeneration AndAlso .Signature = Signature Then Return -1
            EntryIndex = .HashNext - 1
        End With
    Loop
    If CaseEqualityCount >= FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS OrElse _
       Len(Signature) > CEXPR_MAX_VALUE_CHARS - CaseRetainedChars Then
        CaseCoverageComplete = 0
        Return 0
    End If
    If CaseEqualityCount > UBound(CaseEqualities) Then
        Capacity = (UBound(CaseEqualities) + 1) * 2
        If Capacity > FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS Then Capacity = FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS
        ReDim Preserve CaseEqualities(0 To Capacity - 1)
    End If
    With CaseEqualities(CaseEqualityCount)
        .FrameId = Frame.Identity
        .Generation = Frame.EqualityGeneration
        .Signature = Signature
        .HashNext = CaseEqualityHeads(Bucket)
    End With
    CaseEqualityHeads(Bucket) = CaseEqualityCount + 1
    CaseEqualityCount += 1
    CaseRetainedChars += Len(Signature)
    Return 0
End Function

Sub CaseAddNumericBound(Bounds() As CaseInterval, ByRef BoundCount As Integer, _
    ByVal LowOrdinal As ULongInt, ByVal HighOrdinal As ULongInt)
    If LowOrdinal > HighOrdinal Then Exit Sub
    If BoundCount > UBound(Bounds) Then CaseCoverageComplete = 0: Exit Sub
    With Bounds(BoundCount)
        .LowKey = Hex(LowOrdinal, 16)
        .HighKey = Hex(HighOrdinal, 16)
        .LowOpen = 0: .HighOpen = 0: .LowInfinite = 0: .HighInfinite = 0
    End With
    BoundCount += 1
End Sub

Function CaseNumericPredicate(ByRef Frame As CaseFrame, ByRef Fact As CaseSelectedValue, _
    ByRef OperatorText As String, Bounds() As CaseInterval, ByRef BoundCount As Integer, _
    ByVal CommonType As Integer, ByVal NanBranch As Integer, ByRef NanMatches As Integer) As Integer
    Dim As Integer SegmentCount = 1
    Dim As ULongInt SegmentLow(0 To 1), SegmentHigh(0 To 1)
    Dim As ULongInt FirstEqual, FirstGreater, HighOrdinal
    Dim As Integer HasEqual, HasGreater
    Dim As CaseDoubleBits RealConstant
    BoundCount = 0
    NanMatches = ((Frame.SelectorType = 15 OrElse Frame.SelectorType = 16) AndAlso NanBranch)
    With Fact
        If .ValueKind <> "signed" AndAlso .ValueKind <> "unsigned" AndAlso .ValueKind <> "float64-bits" Then Return 0
        If .ValueKind = "float64-bits" Then
            RealConstant.Bits = ValULng("&H" + Mid(.ValueText, 3))
            If (RealConstant.Bits And &H7FF0000000000000ULL) = &H7FF0000000000000ULL AndAlso _
               (RealConstant.Bits And &H000FFFFFFFFFFFFFULL) <> 0 Then
                ' A NaN operand is not an ordered boundary. Evaluate only the
                ' compiler's direct/inverse relation, not a binary search.
                If NanBranch Then _
                    CaseAddNumericBound Bounds(), BoundCount, Frame.DomainLow, Frame.DomainHigh
                Return -1
            End If
        End If
    End With
    SegmentLow(0) = Frame.DomainLow
    SegmentHigh(0) = Frame.DomainHigh
    If CaseIntegerBits(Frame.SelectorType) > 0 AndAlso CaseIntegerBits(CommonType) > 0 AndAlso _
       ConstantNumericTypeSigned(Frame.SelectorType) <> 0 AndAlso ConstantNumericTypeSigned(CommonType) = 0 Then
        SegmentCount = 2
        SegmentHigh(0) = (1ULL Shl (CaseIntegerBits(Frame.SelectorType) - 1)) - 1ULL
        SegmentLow(1) = SegmentHigh(0) + 1ULL
        SegmentHigh(1) = Frame.DomainHigh
    End If
    For SegmentIndex As Integer = 0 To SegmentCount - 1
        HasEqual = CaseSearchBound(Frame, Fact, CommonType, SegmentLow(SegmentIndex), SegmentHigh(SegmentIndex), 0, FirstEqual)
        HasGreater = CaseSearchBound(Frame, Fact, CommonType, SegmentLow(SegmentIndex), SegmentHigh(SegmentIndex), 1, FirstGreater)
        Select Case OperatorText
        Case "=", "<>"
            If OperatorText = "<>" Then
                If HasEqual = 0 Then
                    CaseAddNumericBound Bounds(), BoundCount, SegmentLow(SegmentIndex), SegmentHigh(SegmentIndex)
                Else
                    If FirstEqual > SegmentLow(SegmentIndex) Then _
                        CaseAddNumericBound Bounds(), BoundCount, SegmentLow(SegmentIndex), FirstEqual - 1ULL
                    If HasGreater Then CaseAddNumericBound Bounds(), BoundCount, FirstGreater, SegmentHigh(SegmentIndex)
                End If
            ElseIf HasEqual Then
                HighOrdinal = SegmentHigh(SegmentIndex)
                If HasGreater Then
                    If FirstGreater = FirstEqual Then Continue For
                    HighOrdinal = FirstGreater - 1ULL
                End If
                CaseAddNumericBound Bounds(), BoundCount, FirstEqual, HighOrdinal
            End If
        Case "<", "<="
            If OperatorText = "<=" Then
                HasEqual = HasGreater
                FirstEqual = FirstGreater
            End If
            If HasEqual = 0 Then
                CaseAddNumericBound Bounds(), BoundCount, SegmentLow(SegmentIndex), SegmentHigh(SegmentIndex)
            ElseIf FirstEqual > SegmentLow(SegmentIndex) Then
                CaseAddNumericBound Bounds(), BoundCount, SegmentLow(SegmentIndex), FirstEqual - 1ULL
            End If
        Case ">", ">="
            If OperatorText = ">" Then
                HasEqual = HasGreater
                FirstEqual = FirstGreater
            End If
            If HasEqual Then CaseAddNumericBound Bounds(), BoundCount, FirstEqual, SegmentHigh(SegmentIndex)
        Case Else: Return 0
        End Select
    Next SegmentIndex
    Return (CaseCoverageComplete <> 0)
End Function

Function CaseStringPredicate(ByRef Frame As CaseFrame, ByRef Fact As CaseSelectedValue, _
    ByRef OperatorText As String, Bounds() As CaseInterval, ByRef BoundCount As Integer) As Integer
    Dim As String ValueText = Fact.ValueText
    Dim As Integer UnitChars = IIf(Frame.StringKind = "wide-units", 8, 2)
    Dim As String ConvertedText
    Dim As String UnitText
    Dim As ULongInt UnitValue
    If Fact.ValueKind = "wide-units" Then
        ' C contains producer units. The target prefix comes from FBC's actual
        ' literal emission, so UTF-16 surrogate pairs are never guessed as UTF-32.
        Dim As String SymbolId = Schema27Value(Fact.ExpressionRow, 13)
        Dim As LongInt PrefixRow = Schema27Find("K", "symbol", SymbolId, "literal-target-wide-prefix")
        If PrefixRow = 0 Then Return 0
        ValueText = Schema27Value(PrefixRow, 4)
        If ConstantNumericTypeBytes(7) = 4 Then
            ' Native wide comparison uses the target C runtime's WCHAR order.
            ' Non-Unicode units with the sign bit set are not portable ordered
            ' boundaries; retain their actual bytes without claiming coverage.
            For Position As LongInt = 1 To Len(ValueText) Step 8
                If CaseChargeWork() = 0 Then Return 0
                If ValULng("&H" + Mid(ValueText, Position, 8)) > &H7FFFFFFFULL Then Return 0
            Next Position
        End If
    End If
    If Fact.ValueKind <> Frame.StringKind Then
        ' ASCII has the same units in narrow/wide comparisons. Non-ASCII
        ' transcoding depends on the runtime locale, which Q/Y do not export.
        If Frame.StringKind = "wide-units" AndAlso Fact.ValueKind = "bytes" Then
            For Position As Integer = 1 To Len(ValueText) Step 2
                UnitText = Mid(ValueText, Position, 2)
                If UnitText > "7F" Then Return 0
                ConvertedText += "000000" + UnitText
            Next Position
        ElseIf Frame.StringKind = "bytes" AndAlso Fact.ValueKind = "wide-units" Then
            For Position As Integer = 1 To Len(ValueText) Step 8
                UnitText = Mid(ValueText, Position, 8)
                If UnitText > "0000007F" Then Return 0
                ConvertedText += Right(UnitText, 2)
            Next Position
        Else
            Return 0
        End If
        ValueText = ConvertedText
    End If
    ' Case literals are zero-terminated arguments to the comparison runtime.
    For Position As Integer = 1 To Len(ValueText) Step UnitChars
        If Mid(ValueText, Position, UnitChars) = String(UnitChars, "0") Then
            ValueText = Left(ValueText, Position - 1)
            Exit For
        End If
    Next Position
    BoundCount = 1
    Bounds(0).LowKey = ValueText: Bounds(0).HighKey = ValueText
    Bounds(0).LowOpen = 0: Bounds(0).HighOpen = 0
    Bounds(0).LowInfinite = 0: Bounds(0).HighInfinite = 0
    Select Case OperatorText
    Case "="
    Case "<", "<="
        Bounds(0).LowKey = ""
        Bounds(0).HighOpen = (OperatorText = "<")
        If Len(ValueText) = 0 AndAlso Bounds(0).HighOpen Then BoundCount = 0
    Case ">", ">="
        Bounds(0).LowOpen = (OperatorText = ">")
        Bounds(0).HighInfinite = -1
    Case "<>"
        Bounds(0).LowKey = "": Bounds(0).HighOpen = -1
        BoundCount = 0
        If Len(ValueText) > 0 Then BoundCount = 1
        Bounds(BoundCount).LowKey = ValueText
        Bounds(BoundCount).LowOpen = -1
        Bounds(BoundCount).HighInfinite = -1
        BoundCount += 1
    Case Else: Return 0
    End Select
    Return -1
End Function

' -------------------------------------------------------------------------
' Selected comparisons and accepted table values
' -------------------------------------------------------------------------

Function CaseRelation(ByVal Operation As LongInt, ByVal InverseBranch As Integer) As String
    Select Case Operation
    Case 45: Return IIf(InverseBranch, "<>", "=")
    Case 46: Return IIf(InverseBranch, "<=", ">")
    Case 47: Return IIf(InverseBranch, ">=", "<")
    Case 48: Return IIf(InverseBranch, "=", "<>")
    Case 49: Return IIf(InverseBranch, "<", ">=")
    Case 50: Return IIf(InverseBranch, ">", "<=")
    End Select
    Return ""
End Function

Function CaseReadSelected(ByVal ExpressionRow As LongInt, ByRef Fact As CaseSelectedValue) As Integer
    Dim As LongInt ValueRow = NumericSemanticValue(ExpressionRow)
    If ValueRow = 0 Then Return 0
    Fact.ExpressionRow = ExpressionRow
    Fact.ValueKind = Schema27Value(ValueRow, 3)
    Fact.ValueText = Schema27Value(ValueRow, 4)
    Return -1
End Function

Function CaseSelectedPredicate(ByRef Frame As CaseFrame, ByVal ComparisonRow As LongInt, _
    Bounds() As CaseInterval, ByRef BoundCount As Integer, ByRef NanMatches As Integer) As Integer
    Dim As String Fields(0 To 7)
    If SelectInputFields(ComparisonRow, Fields(), 8) = 0 Then Return 0
    If Fields(3) = "unclassified" OrElse Fields(3) = "unicode" Then Return 0
    Dim As LongInt Operation = ValLng(Fields(1))
    Dim As Integer InverseBranch = (Fields(2) = "fallthrough")
    Dim As String RelationText = CaseRelation(Operation, InverseBranch)
    Dim As CaseSelectedValue Fact
    If CaseReadSelected(Schema27Find("E", Fields(7)), Fact) = 0 Then Return 0
    NanMatches = 0
    If Len(Frame.StringKind) > 0 Then
        If Fields(3) <> "narrow" AndAlso Fields(3) <> "wide" Then Return 0
        ' A wide runtime conversion of an unknown narrow selector depends on
        ' locale. Its order cannot be established from an ASCII case boundary.
        If Frame.StringKind = "bytes" AndAlso Fields(3) = "wide" Then Return 0
        Return CaseStringPredicate(Frame, Fact, RelationText, Bounds(), BoundCount)
    End If
    If Fields(3) <> "scalar" Then Return 0
    Dim As LongInt LeftDtype = ValLng(Fields(4)), RightDtype = ValLng(Fields(5))
    If (LeftDtype And &H1E0) <> 0 OrElse (RightDtype And &H1E0) <> 0 Then Return 0
    Dim As Integer CommonType = CInt(LeftDtype And 31), RightType = CInt(RightDtype And 31)
    If CommonType > UBound(ConstantNumericTypeClasses) OrElse RightType > UBound(ConstantNumericTypeClasses) Then Return 0
    If ConstantNumericTypeClasses(CommonType) <> ConstantNumericTypeClasses(RightType) OrElse _
       ConstantNumericTypeBytes(CommonType) <> ConstantNumericTypeBytes(RightType) OrElse _
       ConstantNumericTypeSigned(CommonType) <> ConstantNumericTypeSigned(RightType) Then Return 0
    If CaseIntegerBits(CommonType) > 0 Then
        If CaseIntegerBits(Frame.SelectorType) = 0 OrElse _
           CaseIntegerBits(CommonType) < CaseIntegerBits(Frame.SelectorType) Then Return 0
    ElseIf CommonType <> 15 AndAlso CommonType <> 16 Then
        Return 0
    End If
    ' All ordinary ordered comparisons are false for unordered inputs. NE is
    ' true. The recorded fallthrough disposition complements that actual test.
    Dim As Integer NanBranch = (Operation = 48)
    If InverseBranch Then NanBranch = (NanBranch = 0)
    Return CaseNumericPredicate(Frame, Fact, RelationText, Bounds(), BoundCount, CommonType, NanBranch, NanMatches)
End Function

Sub CaseDiscardCoverage(ByRef Frame As CaseFrame)
    Frame.FirstInterval = -1
    Frame.EqualityGeneration += 1
    Frame.MembersKnown = 0
    Frame.NanCovered = 0
End Sub

Sub CaseStage(Pending() As CasePendingFinding, ByRef PendingCount As LongInt, _
    ByVal HeaderRow As LongInt, ByVal ExpressionRow As LongInt, ByRef RuleId As String, ByRef MessageText As String)
    Dim As String CategoryText = IIf(RuleId = "FBL600", "control-flow", "case")
    If RuleIsEnabled(RuleId, CategoryText) = 0 Then Exit Sub
    If PendingCount >= FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS OrElse _
       Len(MessageText) > CEXPR_MAX_VALUE_CHARS - CaseRetainedChars Then CaseCoverageComplete = 0: Exit Sub
    PendingCount += 1
    If PendingCount > UBound(Pending) Then
        Dim As LongInt Capacity = (UBound(Pending) + 1) * 2
        If Capacity > FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS + 1 Then Capacity = FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS + 1
        ReDim Preserve Pending(0 To Capacity - 1)
    End If
    With Pending(PendingCount)
        .HeaderRow = HeaderRow: .ExpressionRow = ExpressionRow
        .RuleId = RuleId: .MessageText = MessageText
    End With
    CaseRetainedChars += Len(MessageText)
End Sub

Private Function CaseIndexStrictSelectors(StrictExpressions() As UByte, ByRef WorkLeft As LongInt) As Integer
    ReDim StrictExpressions(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String IdentityText = Schema27Value(RowIndex, 1)
        Dim As LongInt SymbolId = Schema27Number(Schema27Find("K", "expression", IdentityText, "bound-value-symbol"), 4)
        If SymbolId < 1 Then SymbolId = Schema27Number(Schema27Find("K", "expression", IdentityText, "constant-symbol"), 4)
        If SymbolId < 1 Then SymbolId = Schema27Number(RowIndex, 13)
        Dim As LongInt ParameterRow = Schema27Alias(Schema27Key("source-parameter-variable", LTrim(Str(SymbolId))))
        If ParameterRow > 0 Then SymbolId = Schema27Number(ParameterRow, 2)
        Dim As LongInt SymbolRow = Schema27Find("T", LTrim(Str(SymbolId)))
        Dim As String NameText = UCase(Schema27Value(SymbolRow, 2))
        If Schema27Value(SymbolRow, 18) = "source" AndAlso _
           (InStr(NameText, "STRICT") OrElse InStr(NameText, "EXHAUSTIVE") OrElse InStr(NameText, "REQUIRE_CASE_ELSE")) Then
            StrictExpressions(RowIndex) = 1
        End If
        ' EX children and parser predecessor observations precede their users.
        ' Propagate the existing naming opt-in through actual compiler operands,
        ' never through quoted text, comments or unrelated source tokens.
        Dim As LongInt OperatorRow = Schema27Find("EX", IdentityText)
        For FieldIndex As Integer = 4 To 5
            Dim As LongInt ChildRow = Schema27Find("E", Schema27Value(OperatorRow, FieldIndex))
            If ChildRow > 0 Then StrictExpressions(RowIndex) Or= StrictExpressions(ChildRow)
        Next FieldIndex
        Dim As LongInt PreviousRow = Schema27Alias(Schema27Key("expression-predecessor", IdentityText))
        If PreviousRow > 0 Then
            Dim As LongInt ChildRow = Schema27Find("E", Schema27Value(PreviousRow, 4))
            If ChildRow > 0 Then StrictExpressions(RowIndex) Or= StrictExpressions(ChildRow)
        End If
        If TraceEnabled() Then TraceLog "strict-selector expression=" + IdentityText + _
            " symbol=" + LTrim(Str(SymbolId)) + " name=" + NameText + " previous=" + LTrim(Str(PreviousRow)) + _
            " marked=" + LTrim(Str(StrictExpressions(RowIndex)))
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Sub CasePrepareFrame(ByRef Group As SelectInputGroup, ByVal Identity As LongInt, ByRef Frame As CaseFrame)
    Frame.Identity = Identity: Frame.FirstInterval = -1: Frame.MembersKnown = -1
    Dim As LongInt OriginalDtype = Schema27Number(Group.SelectorRow, 12)
    If (OriginalDtype And &H1FF) = 10 Then Frame.EnumId = Schema27Number(Group.SelectorRow, 14)
    Dim As LongInt DtypeValue = Schema27Number(Group.StorageRow, 4)
    If Group.IsConstant Then DtypeValue = Group.TableDtype
    If (DtypeValue And &H1E0) <> 0 Then Exit Sub
    Frame.SelectorType = CInt(DtypeValue And 31)
    Select Case Frame.SelectorType
    Case 1 To 3, 5, 6, 8 To 14
        Dim As Integer BitCount = CaseIntegerBits(Frame.SelectorType)
        If BitCount = 0 Then Exit Sub
        Frame.DomainHigh = CaseBitMask(BitCount)
        If Frame.SelectorType = 1 Then
            ' FBC Boolean stores only zero or all-one bits, adjacent after
            ' the sign-bit transformation used by the ordered integer domain.
            Frame.DomainLow = (1ULL Shl (BitCount - 1)) - 1ULL
            Frame.DomainHigh = Frame.DomainLow + 1ULL
        End If
    Case 15
        Frame.DomainLow = &H007FFFFFULL: Frame.DomainHigh = &HFF800000ULL
    Case 16
        Frame.DomainLow = &H000FFFFFFFFFFFFFULL: Frame.DomainHigh = &HFFF0000000000000ULL
    Case 4, 17, 18
        Frame.StringKind = "bytes"
    Case 7
        Frame.StringKind = "wide-units"
    Case Else
        Exit Sub
    End Select
    Frame.Valid = -1
End Sub

Function CaseTableBounds(ByRef Frame As CaseFrame, ByVal ConstantRow As LongInt, _
    Bounds() As CaseInterval, ByRef BoundCount As Integer) As Integer
    Dim As String Fields(0 To 7)
    Dim As ULongInt FirstValue, LastValue
    If SelectInputFields(ConstantRow, Fields(), 5) = 0 OrElse _
       SelectLoweringUnsigned(Fields(2), FirstValue) = 0 OrElse _
       SelectLoweringUnsigned(Fields(3), LastValue) = 0 Then Return 0
    Dim As Integer BitCount = CaseIntegerBits(Frame.SelectorType)
    If BitCount = 0 Then Return 0
    FirstValue And= CaseBitMask(BitCount): LastValue And= CaseBitMask(BitCount)
    If ConstantNumericTypeSigned(Frame.SelectorType) Then
        FirstValue Xor= (1ULL Shl (BitCount - 1))
        LastValue Xor= (1ULL Shl (BitCount - 1))
    End If
    BoundCount = 0
    If FirstValue <= LastValue Then
        CaseAddNumericBound Bounds(), BoundCount, FirstValue, LastValue
    Else
        CaseAddNumericBound Bounds(), BoundCount, FirstValue, Frame.DomainHigh
        CaseAddNumericBound Bounds(), BoundCount, Frame.DomainLow, LastValue
    End If
    Return -1
End Function

Sub CaseIntersect(Bounds() As CaseInterval, ByRef BoundCount As Integer, _
    HighBounds() As CaseInterval, ByVal HighCount As Integer)
    Dim As CaseInterval Intersections(0 To 15)
    Dim As Integer Count
    For LowIndex As Integer = 0 To BoundCount - 1
        For HighIndex As Integer = 0 To HighCount - 1
            If CaseIntervalsOverlap(Bounds(LowIndex), HighBounds(HighIndex)) = 0 Then Continue For
            If Count > UBound(Intersections) Then CaseCoverageComplete = 0: Exit Sub
            Intersections(Count) = Bounds(LowIndex)
            With Intersections(Count)
                If .LowInfinite OrElse (HighBounds(HighIndex).LowInfinite = 0 AndAlso HighBounds(HighIndex).LowKey > .LowKey) Then
                    .LowKey = HighBounds(HighIndex).LowKey
                    .LowOpen = HighBounds(HighIndex).LowOpen
                    .LowInfinite = HighBounds(HighIndex).LowInfinite
                ElseIf HighBounds(HighIndex).LowKey = .LowKey Then
                    .LowOpen = (.LowOpen OrElse HighBounds(HighIndex).LowOpen)
                End If
                If .HighInfinite OrElse (HighBounds(HighIndex).HighInfinite = 0 AndAlso HighBounds(HighIndex).HighKey < .HighKey) Then
                    .HighKey = HighBounds(HighIndex).HighKey
                    .HighOpen = HighBounds(HighIndex).HighOpen
                    .HighInfinite = HighBounds(HighIndex).HighInfinite
                ElseIf HighBounds(HighIndex).HighKey = .HighKey Then
                    .HighOpen = (.HighOpen OrElse HighBounds(HighIndex).HighOpen)
                End If
            End With
            Count += 1
        Next HighIndex
    Next LowIndex
    If Count > UBound(Bounds) + 1 Then CaseCoverageComplete = 0: Exit Sub
    BoundCount = Count
    For Slot As Integer = 0 To Count - 1
        Bounds(Slot) = Intersections(Slot)
    Next Slot
End Sub

' -------------------------------------------------------------------------
' Coverage and fallback policies
' -------------------------------------------------------------------------

Sub CaseCheckSelectedAlternative(ByRef Group As SelectInputGroup, ByRef Clause As SelectInputClause, _
    ByRef Alternative As SelectInputAlternative, ByRef Frame As CaseFrame, _
    Pending() As CasePendingFinding, ByRef PendingCount As LongInt)
    If Frame.Valid = 0 Then Exit Sub
    Dim As CaseInterval Bounds(0 To 15), HighBounds(0 To 3)
    Dim As Integer BoundCount, HighCount, NanMatches, HighNanMatches
    If Group.IsConstant Then
        If CaseTableBounds(Frame, Alternative.ConstantRow, Bounds(), BoundCount) = 0 Then CaseDiscardCoverage Frame: Exit Sub
    Else
        If CaseSelectedPredicate(Frame, Alternative.FirstComparisonRow, Bounds(), BoundCount, NanMatches) = 0 Then
            CaseDiscardCoverage Frame: Exit Sub
        End If
        If Alternative.Kind = 1 Then
            If CaseSelectedPredicate(Frame, Alternative.LastComparisonRow, HighBounds(), HighCount, HighNanMatches) = 0 Then
                CaseDiscardCoverage Frame: Exit Sub
            End If
            NanMatches = (NanMatches AndAlso HighNanMatches)
            CaseIntersect Bounds(), BoundCount, HighBounds(), HighCount
        End If
    End If
    If Alternative.Kind = 1 AndAlso BoundCount = 0 AndAlso NanMatches = 0 Then
        CaseStage Pending(), PendingCount, Clause.StatementRow, Alternative.FirstRow, "FBL-CASE-005", _
            "constant Case range cannot match any value of the compiler-typed selector."
        Exit Sub
    End If
    Dim As Integer Overlaps, Covered = CaseSetCovered(Frame, Bounds(), BoundCount, Overlaps), Duplicate
    If NanMatches Then
        If Frame.NanCovered = 0 Then Covered = 0
        If Frame.NanCovered Then Overlaps = -1
    End If
    If Alternative.Kind <> 1 AndAlso Alternative.Operation = 45 Then Duplicate = CaseEqualitySeen(Frame, Bounds(), BoundCount)
    If Duplicate Then
        CaseStage Pending(), PendingCount, Clause.StatementRow, Alternative.FirstRow, "FBL-CASE-003", _
            "constant Case comparison matches the same selector values as an earlier constant alternative."
    ElseIf Covered AndAlso (BoundCount > 0 OrElse NanMatches OrElse Alternative.Kind <> 1) Then
        CaseStage Pending(), PendingCount, Clause.StatementRow, Alternative.FirstRow, "FBL-CASE-006", _
            "this constant Case alternative is fully covered by earlier constant alternatives; other items in its clause may still match."
    End If
    If Overlaps AndAlso Alternative.Kind = 1 Then
        CaseStage Pending(), PendingCount, Clause.StatementRow, Alternative.FirstRow, "FBL-CASE-004", _
            "constant Case range overlaps earlier constant alternatives; first-match ordering determines the selected branch."
    End If
    If CaseCoverageComplete = 0 Then Exit Sub
    For BoundIndex As Integer = 0 To BoundCount - 1
        CaseUnionInterval Frame, Bounds(BoundIndex)
    Next BoundIndex
    Frame.NanCovered Or= NanMatches
End Sub

Sub CaseCheckSelectedElse(ByRef Clause As SelectInputClause, ByRef Frame As CaseFrame, _
    Pending() As CasePendingFinding, ByRef PendingCount As LongInt)
    If Frame.Valid = 0 Then Exit Sub
    Dim As CaseInterval Bounds(0 To 0)
    If Len(Frame.StringKind) > 0 Then
        Bounds(0).HighInfinite = -1
    Else
        If CaseIntegerBits(Frame.SelectorType) = 0 AndAlso Frame.NanCovered = 0 Then Exit Sub
        Bounds(0).LowKey = Hex(Frame.DomainLow, 16): Bounds(0).HighKey = Hex(Frame.DomainHigh, 16)
    End If
    Dim As Integer Overlaps
    If CaseSetCovered(Frame, Bounds(), 1, Overlaps) Then _
        CaseStage Pending(), PendingCount, Clause.StatementRow, 0, "FBL-CASE-006", _
            "Case Else is unreachable because earlier constant alternatives cover every value of the compiler-typed selector."
End Sub

Sub CaseCheckSelectedEnd(ByRef Group As SelectInputGroup, ByRef Frame As CaseFrame, ByVal StrictSelector As Integer, _
    Pending() As CasePendingFinding, ByRef PendingCount As LongInt)
    If Group.HasElse Then Exit Sub
    If StrictSelector Then CaseStage Pending(), PendingCount, Group.HeaderRow, 0, "FBL600", _
        "Compiler-bound strict selector has no Case Else fallback."
    If Frame.EnumId = 0 Then
        If SelectedRuleCount > 0 Then _
            CaseStage Pending(), PendingCount, Group.HeaderRow, 0, "FBL-CASE-012", _
                "compiler-typed non-enum Select Case has no Case Else; explicit fallback policy requires handling unmatched values."
        Exit Sub
    End If
    CaseStage Pending(), PendingCount, Group.HeaderRow, 0, "FBL-CASE-001", _
        "compiler-typed enum Select Case has no Case Else fallback; unnamed enum values remain legal."
    If RuleIsEnabled("FBL-CASE-002", "case") = 0 OrElse Frame.Valid = 0 OrElse Frame.MembersKnown = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    If Frame.EnumId > UBound(EnumSummaries) OrElse EnumSummaries(Frame.EnumId).Complete = 0 Then Exit Sub
    Dim As CaseInterval Bound(0 To 0)
    Dim As Integer Overlaps, BitCount = CaseIntegerBits(Frame.SelectorType)
    If BitCount = 0 Then Exit Sub
    ' The fallback rule covers partial dispatches.
    ' List member gaps only when most enum values are covered.
    Const MaxEnumMemberGaps = 8
    Dim As LongInt EnumValueCount = EnumSummaries(Frame.EnumId).ValueCount
    Dim As LongInt MissingValues(0 To MaxEnumMemberGaps - 1)
    Dim As LongInt MissingCount = 0
    For MemberIndex As LongInt = 0 To EnumSummaries(Frame.EnumId).ValueCount - 1
        If CaseChargeWork() = 0 Then Exit Sub
        Dim As LongInt ValueIndex = EnumValueOrder(EnumSummaries(Frame.EnumId).FirstValue + MemberIndex)
        Dim As ULongInt Ordinal = CULngInt(ValLng(EnumValues(ValueIndex).ValueText)) And CaseBitMask(BitCount)
        If ConstantNumericTypeSigned(Frame.SelectorType) Then Ordinal Xor= (1ULL Shl (BitCount - 1))
        Bound(0).LowKey = Hex(Ordinal, 16): Bound(0).HighKey = Bound(0).LowKey
        If CaseSetCovered(Frame, Bound(), 1, Overlaps) Then Continue For
        MissingCount += 1
        If MissingCount > MaxEnumMemberGaps Then Exit Sub
        MissingValues(MissingCount - 1) = ValueIndex
    Next MemberIndex
    If MissingCount = 0 OrElse MissingCount >= EnumValueCount - MissingCount Then Exit Sub
    For MissingIndex As LongInt = 0 To MissingCount - 1
        Dim As LongInt ValueIndex = MissingValues(MissingIndex)
        Dim As String MissingName = ContractSymbols(EnumValues(ValueIndex).SymbolId).NameText
        CaseStage Pending(), PendingCount, Group.HeaderRow, 0, "FBL-CASE-002", _
            "compiler-defined enum member `" + MissingName + "` is not covered by this Select Case and there is no Case Else."
    Next MissingIndex
End Sub

#Include Once "fb_linter_case_ranges.bi"

' -------------------------------------------------------------------------
' Per-root ordered analysis and atomic reporting
' -------------------------------------------------------------------------

Sub CaseInitializePass()
    CaseIntervalCount = 0: CaseEqualityCount = 0
    CaseComparisonCount = 0: CaseRetainedChars = 0: CaseCoverageComplete = -1
    ReDim CaseIntervals(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim CaseEqualities(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim CaseEqualityHeads(0 To CEXPR_HASH_SIZE - 1)
    If RuleIsEnabled("FBL-CASE-002", "case") AndAlso ContractFactsComplete Then EnumBuildIndexes
End Sub

Sub CaseFinishPass()
    Erase CaseIntervals: Erase CaseEqualities: Erase CaseEqualityHeads
    ' Enum's own pass builds fresh indexes; roots never inherit these caches.
    EnumValueCount = 0
    Erase EnumValues: Erase EnumSummaries: Erase EnumValueOrder
End Sub

Sub CaseStageCalls(Clauses() As SelectInputClause, ByVal ClauseCount As LongInt, _
    Pending() As CasePendingFinding, ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt)
    If SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-CASE-008", "case") = 0 Then Exit Sub
    Dim As LongInt Maximum, ClauseRows()
    For Slot As LongInt = 1 To ClauseCount
        If Schema27Number(Clauses(Slot).StatementRow, 1) > Maximum Then Maximum = Schema27Number(Clauses(Slot).StatementRow, 1)
    Next Slot
    ReDim ClauseRows(0 To Maximum)
    For Slot As LongInt = 1 To ClauseCount
        ClauseRows(Schema27Number(Clauses(Slot).StatementRow, 1)) = Clauses(Slot).StatementRow
    Next Slot
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    Dim As LongInt ExpressionRow = Schema27First("E")
    Do While ExpressionRow > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso _
           Unevaluated(Schema27Number(ExpressionRow, 1)) = 0 AndAlso _
           (Schema27Number(ExpressionRow, 2) = 1 OrElse Schema27Find("MR", "expression", Schema27Value(ExpressionRow, 1), "start") > 0) Then
            Dim As LongInt StatementId = Schema27Number(Schema27Find("OWN", "expression", Schema27Value(ExpressionRow, 1)), 3)
            If StatementId > 0 AndAlso StatementId <= Maximum AndAlso ClauseRows(StatementId) > 0 Then _
                CaseStage Pending(), PendingCount, ClauseRows(StatementId), ExpressionRow, "FBL-CASE-008", _
                    "Case expression invokes a compiler-resolved call; earlier matching alternatives can skip it, so do not rely on its side effects."
        End If
        ExpressionRow = Schema27Rows(ExpressionRow).NextTag
    Loop
End Sub

Sub RunCaseRuleChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticCaseRulesEnabled() = 0 OrElse Schema27CurrentProducerAvailable() = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If (Options.EnableStrict OrElse SelectedRuleCount > 0) AndAlso RuleIsEnabled("FBL600", "control-flow") Then
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "bound-expression-symbols"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-expression-origins"), 3) <> "available" Then
                If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                    RecordAnalysisFailure "fb-linter: compiler-bound strict SELECT operands are unavailable for " + RootPath
                Exit Sub
            End If
        End If
        If RuleIsEnabled("FBL-CASE-002", "case") AndAlso EnumDeclarationInputsAvailable(ModuleOrdinal) = 0 Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: compiler enum membership is unavailable for " + RootPath
            Exit Sub
        End If
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "select-case-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "select-case-lowering-inputs"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: compiler-selected CASE comparisons and tables are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As SelectInputGroup Groups()
    Dim As SelectInputClause Clauses()
    Dim As SelectInputAlternative Alternatives()
    Dim As LongInt GroupCount, ClauseCount, AlternativeCount, WorkLeft = SELECT_INPUT_WORK_LIMIT
    If IndexSelectInputs(Groups(), GroupCount, Clauses(), ClauseCount, Alternatives(), AlternativeCount, WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: compiler CASE input index failed for " + RootPath: Exit Sub
    End If
    Dim As LongInt ClauseOffsets(), AlternativeOffsets(), Offset
    Dim As Long ClauseOrder(), AlternativeOrder()
    ReDim ClauseOffsets(0 To GroupCount): ReDim AlternativeOffsets(0 To ClauseCount)
    ReDim ClauseOrder(0 To ClauseCount): ReDim AlternativeOrder(0 To AlternativeCount)
    For Slot As LongInt = 1 To GroupCount
        ClauseOffsets(Slot) = Offset: Offset += Groups(Slot).ClauseCount
    Next Slot
    Offset = 0
    For Slot As LongInt = 1 To ClauseCount
        With Clauses(Slot)
            ClauseOrder(ClauseOffsets(.GroupSlot) + .Ordinal - 1) = CLng(Slot)
            AlternativeOffsets(Slot) = Offset: Offset += .AlternativeCount
        End With
    Next Slot
    For Slot As LongInt = 1 To AlternativeCount
        With Alternatives(Slot)
            AlternativeOrder(AlternativeOffsets(.ClauseSlot) + .Ordinal - 1) = CLng(Slot)
        End With
    Next Slot
    Dim As CasePendingFinding Pending()
    Dim As LongInt PendingCount
    Dim As UByte StrictExpressions()
    ReDim StrictExpressions(0 To Schema27RowCount)
    If (Options.EnableStrict OrElse SelectedRuleCount > 0) AndAlso RuleIsEnabled("FBL600", "control-flow") Then
        If CaseIndexStrictSelectors(StrictExpressions(), WorkLeft) = 0 Then
            RecordAnalysisFailure "fb-linter: strict SELECT naming budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ReDim Pending(0 To INITIAL_ARRAY_CAPACITY - 1)
    CaseInitializePass
    CaseStageCalls Clauses(), ClauseCount, Pending(), PendingCount, WorkLeft
    For GroupSlot As LongInt = 1 To GroupCount
        If CaseCoverageComplete = 0 OrElse WorkLeft < 0 Then Exit For
        Dim As CaseFrame Frame
        CasePrepareFrame Groups(GroupSlot), GroupSlot, Frame
        For Ordinal As LongInt = 0 To Groups(GroupSlot).ClauseCount - 1
            If CaseChargeWork() = 0 Then Exit For
            Dim As LongInt ClauseSlot = ClauseOrder(ClauseOffsets(GroupSlot) + Ordinal)
            With Clauses(ClauseSlot)
                If .IsElse Then
                    CaseCheckSelectedElse Clauses(ClauseSlot), Frame, Pending(), PendingCount
                Else
                    CaseCheckContiguous Groups(GroupSlot), Clauses(ClauseSlot), Alternatives(), AlternativeOrder(), _
                        AlternativeOffsets(ClauseSlot), Pending(), PendingCount
                    For AlternativeOrdinal As LongInt = 0 To .AlternativeCount - 1
                        If CaseChargeWork() = 0 Then Exit For
                        Dim As LongInt AlternativeSlot = AlternativeOrder(AlternativeOffsets(ClauseSlot) + AlternativeOrdinal)
                        CaseCheckSelectedAlternative Groups(GroupSlot), Clauses(ClauseSlot), Alternatives(AlternativeSlot), Frame, Pending(), PendingCount
                    Next AlternativeOrdinal
                End If
            End With
        Next Ordinal
        CaseCheckSelectedEnd Groups(GroupSlot), Frame, StrictExpressions(Groups(GroupSlot).SelectorRow), Pending(), PendingCount
    Next GroupSlot
    CaseFinishPass
    If CaseCoverageComplete = 0 OrElse WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: CASE comparison work or retained storage budget exceeded for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To PendingCount
        Dim As String SitePath
        Dim As Integer SiteLine, SiteColumn
        With Pending(Slot)
            If .RuleId = "FBL-CASE-011" Then
                CaseRangeReportSite .HeaderRow, SitePath, SiteLine, SiteColumn
            ElseIf .ExpressionRow > 0 Then
                BooleanExpressionSite RootPath, .ExpressionRow, 0, SitePath, SiteLine, SiteColumn
            Else
                EmptyBodyReportSite RootPath, .HeaderRow, SitePath, SiteLine, SiteColumn
            End If
            Dim As String CategoryText = IIf(.RuleId = "FBL600", "control-flow", "case")
            If SiteLine > 0 Then ConstantReportAt SitePath, SiteLine, SiteColumn, .RuleId, .MessageText, CategoryText
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_case_rules.bi
