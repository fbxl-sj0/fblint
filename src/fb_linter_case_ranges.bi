' Project: fb-linter compiler-backed selection checks
' File: fb_linter_case_ranges.bi
' Purpose: Recognize complete contiguous integer CASE alternatives.
' Responsibilities: Selected domains, wide constants and bounded interval merging.
' This file intentionally does NOT parse labels, infer purity or rewrite source.
#Ifndef FB_LINTER_CASE_RANGES_BI
#Define FB_LINTER_CASE_RANGES_BI

Type CaseRangeSpan
    Lower As String
    Upper As String
End Type

Type CaseRangeWord
    Low As ULongInt
    High As ULongInt
End Type

' Two sort buffers and their 32-digit endpoints stay below 64 MiB.
Const CASE_RANGE_SPAN_LIMIT As LongInt = 262144

Private Function CaseRangeType(ByVal ExpressionRow As LongInt, ByRef SignedValue As Integer) As Integer
    If ExpressionRow = 0 Then Return 0
    Dim As LongInt Dtype = Schema27Number(ExpressionRow, 12)
    If Dtype < 0 OrElse (Dtype And &H1E0) <> 0 Then Return 0
    Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(Schema27Rows(ExpressionRow).ModuleOrdinal)), LTrim(Str(Dtype And 31)))
    If Schema27Value(TypeRow, 3) <> "integer" Then Return 0
    SignedValue = (Schema27Number(TypeRow, 6) <> 0)
    Select Case Schema27Number(TypeRow, 4)
    Case 1, 2, 4, 8, 16: Return CInt(Schema27Number(TypeRow, 4) * 8)
    End Select
    Return 0
End Function

' A selected wide constant can still be an explicit builtin conversion because
' FBC lowers 128-bit values through runtime helpers. Follow only the accepted
' expression graph and immutable integer atoms. Calls and loads never qualify.
Private Function CaseRangeWordValue(ByVal ExpressionRow As LongInt, ByRef Value As CaseRangeWord, _
    ByVal Depth As Integer = 0) As Integer
    If Depth > 128 OrElse CaseChargeWork() = 0 Then Return 0
    Dim As Integer SignedValue, Bits = CaseRangeType(ExpressionRow, SignedValue)
    If Bits = 0 Then Return 0
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(ExpressionRow, Magnitude, NegativeValue) Then
        Value.High = 0: Value.Low = Magnitude
        If NegativeValue Then Value.High = &HFFFFFFFFFFFFFFFFULL: Value.Low = (Not Magnitude) + 1ULL
    Else
        Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
        Dim As LongInt OperandRow = Schema27Find("EX", IdentityText)
        If OperandRow = 0 Then
            OperandRow = Schema27Alias(Schema27Key("expression-predecessor", IdentityText))
            If OperandRow = 0 OrElse CaseRangeWordValue(Schema27Find("E", Schema27Value(OperandRow, 4)), Value, Depth + 1) = 0 Then Return 0
        Else
            Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
            Dim As String KindText = Schema27Value(OperandRow, 2), OperationText = Schema27Value(OperandRow, 3)
            If KindText = "group" OrElse (KindText = "cast" AndAlso Schema27Value(ExpressionRow, 11) = "builtin") Then
                If CaseRangeWordValue(LeftRow, Value, Depth + 1) = 0 Then Return 0
            ElseIf Bits = 128 AndAlso KindText = "binary" AndAlso Schema27Value(ExpressionRow, 11) = "builtin" Then
                Dim As CaseRangeWord LeftValue, RightValue
                If CaseRangeWordValue(LeftRow, LeftValue, Depth + 1) = 0 OrElse _
                   CaseRangeWordValue(Schema27Find("E", Schema27Value(OperandRow, 5)), RightValue, Depth + 1) = 0 Then Return 0
                Select Case OperationText
                Case "add", "subtract"
                    Dim As Integer LeftNegative = ((LeftValue.High And &H8000000000000000ULL) <> 0)
                    Dim As Integer RightNegative = ((RightValue.High And &H8000000000000000ULL) <> 0)
                    If OperationText = "add" Then
                        Value.Low = LeftValue.Low + RightValue.Low
                        Value.High = LeftValue.High + RightValue.High
                        If Value.Low < LeftValue.Low Then Value.High += 1ULL
                    Else
                        Value.Low = LeftValue.Low - RightValue.Low
                        Value.High = LeftValue.High - RightValue.High
                        If LeftValue.Low < RightValue.Low Then Value.High -= 1ULL
                    End If
                    If SignedValue Then
                        Dim As Integer ResultNegative = ((Value.High And &H8000000000000000ULL) <> 0)
                        If OperationText = "add" Then
                            If LeftNegative = RightNegative AndAlso ResultNegative <> LeftNegative Then Return 0
                        Else
                            If LeftNegative <> RightNegative AndAlso ResultNegative <> LeftNegative Then Return 0
                        End If
                    End If
                Case "shift-left", "shift-right"
                    If RightValue.High <> 0 OrElse RightValue.Low >= 128ULL Then Return 0
                    Value = LeftValue
                    For ShiftIndex As Integer = 1 To CInt(RightValue.Low)
                        If CaseChargeWork() = 0 Then Return 0
                        If OperationText = "shift-left" Then
                            Value.High = (Value.High Shl 1) Or (Value.Low Shr 63)
                            Value.Low Shl= 1
                        Else
                            Value.Low = (Value.Low Shr 1) Or (Value.High Shl 63)
                            Dim As ULongInt SignBit = 0
                            If SignedValue Then SignBit = Value.High And &H8000000000000000ULL
                            Value.High = (Value.High Shr 1) Or SignBit
                        End If
                    Next ShiftIndex
                Case "and": Value.Low = LeftValue.Low And RightValue.Low: Value.High = LeftValue.High And RightValue.High
                Case "or": Value.Low = LeftValue.Low Or RightValue.Low: Value.High = LeftValue.High Or RightValue.High
                Case "xor": Value.Low = LeftValue.Low Xor RightValue.Low: Value.High = LeftValue.High Xor RightValue.High
                Case Else: Return 0
                End Select
            Else
                Return 0
            End If
        End If
    End If
    If Bits <= 64 Then
        Dim As ULongInt Mask = CaseBitMask(Bits)
        Value.Low And= Mask: Value.High = 0
        If SignedValue AndAlso (Value.Low And (1ULL Shl (Bits - 1))) Then
            Value.Low Or= Not Mask: Value.High = &HFFFFFFFFFFFFFFFFULL
        End If
    End If
    Return -1
End Function

' Fixed-width hexadecimal keys order all 128-bit words without converting them
' through a signed host integer. Carry/borrow is bounded by the key's 32 digits.
Private Function CaseRangeAdjacent(ByRef KeyText As String, ByVal Direction As Integer) As String
    Dim As String Result = KeyText, Digits = "0123456789ABCDEF"
    For Position As Integer = Len(Result) To 1 Step -1
        Dim As Integer Digit = InStr(Digits, Mid(Result, Position, 1)) - 1
        If Digit < 0 Then Return ""
        Digit += Direction
        If Digit >= 0 AndAlso Digit <= 15 Then Mid(Result, Position, 1) = Mid(Digits, Digit + 1, 1): Return Result
        Mid(Result, Position, 1) = IIf(Direction > 0, "0", "F")
    Next Position
    Return ""
End Function

Private Function CaseRangeFlipSign(ByRef KeyText As String) As String
    Dim As String Digits = "0123456789ABCDEF"
    Dim As Integer Digit = InStr(Digits, Left(KeyText, 1)) - 1
    If Len(KeyText) <> 32 OrElse Digit < 0 Then Return ""
    Return Mid(Digits, (Digit Xor 8) + 1, 1) + Mid(KeyText, 2)
End Function

Private Sub CaseRangeWideBound(Bounds() As CaseInterval, ByRef Count As Integer, _
    ByVal Lower As String, ByVal Upper As String, ByVal FlipSign As Integer)
    If Len(Lower) <> 32 OrElse Len(Upper) <> 32 OrElse Lower > Upper Then Exit Sub
    Const MiddleKey = "80000000000000000000000000000000"
    If FlipSign Then
        If Lower < MiddleKey AndAlso Upper >= MiddleKey Then
            CaseRangeWideBound Bounds(), Count, String(32, "0"), CaseRangeFlipSign(Upper), 0
            CaseRangeWideBound Bounds(), Count, CaseRangeFlipSign(Lower), String(32, "F"), 0
            Exit Sub
        End If
        Lower = CaseRangeFlipSign(Lower): Upper = CaseRangeFlipSign(Upper)
    End If
    If Count > UBound(Bounds) Then CaseCoverageComplete = 0: Exit Sub
    Bounds(Count).LowKey = Lower: Bounds(Count).HighKey = Upper: Count += 1
End Sub

Private Function CaseRangeWidePredicate(ByRef Frame As CaseFrame, ByVal ComparisonRow As LongInt, _
    ByVal SourceRow As LongInt, Bounds() As CaseInterval, ByRef Count As Integer) As Integer
    Dim As String Fields(0 To 7)
    If SelectInputFields(ComparisonRow, Fields(), 8) = 0 OrElse Fields(3) <> "scalar" Then Return 0
    Dim As LongInt LeftDtype = ValLng(Fields(4)), RightDtype = ValLng(Fields(5))
    If (LeftDtype And &H1FF) <> (RightDtype And &H1FF) OrElse _
       ((LeftDtype And &H1FF) <> 27 AndAlso (LeftDtype And &H1FF) <> 28) Then Return 0
    Dim As CaseRangeWord Value
    Dim As LongInt SelectedRow = Schema27Find("E", Fields(7))
    If CaseRangeWordValue(SelectedRow, Value) = 0 Then
        ' SELECT independently pairs each original endpoint with its selected
        ' comparison. A synthetic wide cast may have no predecessor H record.
        ' Its builtin target type plus that original endpoint prove conversion;
        ' no adjacent expression or generated temporary is used as a substitute.
        ' Win32 can materialize this same builtin integer conversion through
        ' address-backed storage. Original integral types cannot select a user
        ' conversion; the paired scalar comparison supplies its actual target.
        If CaseRangeWordValue(SourceRow, Value) = 0 Then Return 0
    End If
    Dim As String KeyText = Hex(Value.High, 16) + Hex(Value.Low, 16)
    Dim As Integer CommonSigned = ((LeftDtype And 31) = 27)
    If CommonSigned Then KeyText = CaseRangeFlipSign(KeyText)
    Dim As Integer FrameSigned = (Frame.SelectorType = 27)
    If Frame.SelectorType <= 26 Then FrameSigned = (ConstantNumericTypeSigned(Frame.SelectorType) <> 0)
    Dim As Integer FlipSign = (CommonSigned <> FrameSigned)
    Dim As String RelationText = CaseRelation(ValLng(Fields(1)), Fields(2) = "fallthrough")
    Count = 0
    Select Case RelationText
    Case "=": CaseRangeWideBound Bounds(), Count, KeyText, KeyText, FlipSign
    Case "<>", "<"
        CaseRangeWideBound Bounds(), Count, String(32, "0"), CaseRangeAdjacent(KeyText, -1), FlipSign
        If RelationText = "<>" Then CaseRangeWideBound Bounds(), Count, CaseRangeAdjacent(KeyText, 1), String(32, "F"), FlipSign
    Case "<=": CaseRangeWideBound Bounds(), Count, String(32, "0"), KeyText, FlipSign
    Case ">": CaseRangeWideBound Bounds(), Count, CaseRangeAdjacent(KeyText, 1), String(32, "F"), FlipSign
    Case ">=": CaseRangeWideBound Bounds(), Count, KeyText, String(32, "F"), FlipSign
    Case Else: Return 0
    End Select
    If Frame.SelectorType <= 26 Then
        ' A wide comparison can consume a narrow selector. Clip in the same
        ' mathematical 128-bit order, retaining mixed signed/unsigned wrap.
        Dim As Integer Bits = CaseIntegerBits(Frame.SelectorType)
        If Bits = 0 Then Return 0
        Dim As CaseRangeWord LowerValue, UpperValue
        UpperValue.Low = CaseBitMask(Bits)
        If FrameSigned Then
            Dim As ULongInt SignMagnitude = 1ULL Shl (Bits - 1)
            LowerValue.High = &HFFFFFFFFFFFFFFFFULL: LowerValue.Low = (Not SignMagnitude) + 1ULL
            UpperValue.Low = SignMagnitude - 1ULL
        End If
        Dim As String LowerKey = Hex(LowerValue.High, 16) + Hex(LowerValue.Low, 16)
        Dim As String UpperKey = Hex(UpperValue.High, 16) + Hex(UpperValue.Low, 16)
        If FrameSigned Then LowerKey = CaseRangeFlipSign(LowerKey): UpperKey = CaseRangeFlipSign(UpperKey)
        Dim As Integer KeptCount
        For Slot As Integer = 0 To Count - 1
            If Bounds(Slot).LowKey < LowerKey Then Bounds(Slot).LowKey = LowerKey
            If Bounds(Slot).HighKey > UpperKey Then Bounds(Slot).HighKey = UpperKey
            If Bounds(Slot).LowKey <= Bounds(Slot).HighKey Then
                Bounds(KeptCount) = Bounds(Slot): KeptCount += 1
            End If
        Next Slot
        Count = KeptCount
    End If
    Return CaseCoverageComplete
End Function

Private Function CaseRangeKey64(ByRef KeyText As String, ByRef Frame As CaseFrame) As String
    Dim As CaseRangeWord Value
    Dim As Integer Bits = CaseIntegerBits(Frame.SelectorType)
    Value.Low = CaseOrdinalBits(ValULng("&H" + KeyText), Frame.SelectorType)
    If ConstantNumericTypeSigned(Frame.SelectorType) Then
        If Value.Low And (1ULL Shl (Bits - 1)) Then
            Value.Low Or= Not CaseBitMask(Bits): Value.High = &HFFFFFFFFFFFFFFFFULL
        End If
        Value.High Xor= &H8000000000000000ULL
    End If
    Return Hex(Value.High, 16) + Hex(Value.Low, 16)
End Function

Private Function CaseRangePredicate(ByRef Frame As CaseFrame, ByVal ComparisonRow As LongInt, _
    ByVal SourceRow As LongInt, Bounds() As CaseInterval, ByRef Count As Integer) As Integer
    Dim As String Fields(0 To 7)
    If SelectInputFields(ComparisonRow, Fields(), 8) = 0 Then Return 0
    Dim As LongInt CommonDtype = ValLng(Fields(4)) And &H1FF
    If CommonDtype = 27 OrElse CommonDtype = 28 Then Return CaseRangeWidePredicate(Frame, ComparisonRow, SourceRow, Bounds(), Count)
    Dim As Integer NanMatches
    If CaseSelectedPredicate(Frame, ComparisonRow, Bounds(), Count, NanMatches) = 0 Then Return 0
    For Slot As Integer = 0 To Count - 1
        Bounds(Slot).LowKey = CaseRangeKey64(Bounds(Slot).LowKey, Frame)
        Bounds(Slot).HighKey = CaseRangeKey64(Bounds(Slot).HighKey, Frame)
    Next Slot
    Return CaseCoverageComplete
End Function

Private Function CaseRangeSort(Spans() As CaseRangeSpan, ByVal Count As LongInt) As Integer
    If Count < 2 Then Return -1
    Dim As CaseRangeSpan Sorted()
    ReDim Sorted(0 To Count - 1)
    Dim As LongInt MergeWidth = 1
    Do While MergeWidth < Count
        Dim As LongInt StartSlot
        Do While StartSlot < Count
            Dim As LongInt MiddleSlot = StartSlot + MergeWidth, EndSlot = MiddleSlot + MergeWidth
            If MiddleSlot > Count Then MiddleSlot = Count
            If EndSlot > Count Then EndSlot = Count
            Dim As LongInt LeftSlot = StartSlot, RightSlot = MiddleSlot
            For OutputSlot As LongInt = StartSlot To EndSlot - 1
                If CaseChargeWork() = 0 Then Return 0
                Dim As Integer TakeLeft = (RightSlot >= EndSlot)
                If LeftSlot < MiddleSlot AndAlso RightSlot < EndSlot Then _
                    TakeLeft = (Spans(LeftSlot).Lower < Spans(RightSlot).Lower OrElse _
                        (Spans(LeftSlot).Lower = Spans(RightSlot).Lower AndAlso Spans(LeftSlot).Upper <= Spans(RightSlot).Upper))
                If TakeLeft Then Sorted(OutputSlot) = Spans(LeftSlot): LeftSlot += 1 Else Sorted(OutputSlot) = Spans(RightSlot): RightSlot += 1
            Next OutputSlot
            StartSlot = EndSlot
        Loop
        For Slot As LongInt = 0 To Count - 1
            If CaseChargeWork() = 0 Then Return 0
            Spans(Slot) = Sorted(Slot)
        Next Slot
        MergeWidth *= 2
    Loop
    Return -1
End Function

Private Function CaseRangeReportSite(ByVal StatementRow As LongInt, ByRef SitePath As String, _
    ByRef SiteLine As Integer, ByRef SiteColumn As Integer) As Integer
    SitePath = "": SiteLine = 0: SiteColumn = 1
    Dim As String StatementText = Schema27Value(StatementRow, 1)
    Dim As LongInt LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
    Dim As LongInt MacroRow = Schema27Find("MI", Schema27Value(Schema27Find("MR", "statement", StatementText, "start"), 3))
    Dim As Integer Depth
    Do While MacroRow > 0
        Depth += 1
        If Depth > 128 OrElse CaseChargeWork() = 0 Then Return 0
        LocationRow = Schema27Find("LOC", "macro-attempt", Schema27Value(MacroRow, 1), "name")
        MacroRow = Schema27Find("MI", Schema27Value(MacroRow, 2))
    Loop
    If Schema27Value(LocationRow, 11) <> "mapped" Then Return 0
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As LongInt LineValue = Schema27Number(LocationRow, 5), ColumnValue = Schema27Number(LocationRow, 6)
    If FileRow < 1 OrElse LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then Return 0
    SitePath = Schema27Value(FileRow, 2): SiteLine = CInt(LineValue): SiteColumn = CInt(ColumnValue + 1)
    Return -1
End Function

Sub CaseCheckContiguous(ByRef Group As SelectInputGroup, ByRef Clause As SelectInputClause, _
    Alternatives() As SelectInputAlternative, AlternativeOrder() As Long, ByVal Offset As LongInt, _
    Pending() As CasePendingFinding, ByRef PendingCount As LongInt)
    If Clause.AlternativeCount < 2 OrElse RuleIsEnabled("FBL-CASE-011", "case") = 0 Then Exit Sub
    Dim As CaseFrame Frame
    CasePrepareFrame Group, 0, Frame
    Dim As Integer WideSelector = (Frame.SelectorType = 27 OrElse Frame.SelectorType = 28)
    If WideSelector = 0 AndAlso (Frame.Valid = 0 OrElse CaseIntegerBits(Frame.SelectorType) = 0) Then Exit Sub
    ' Boolean's two normalized values do not form an integer range pattern.
    If (Schema27Number(Group.SelectorRow, 12) And &H1FF) = 1 Then Exit Sub
    Dim As CaseRangeSpan Spans()
    Dim As LongInt SpanCount
    Dim As Integer HasRange
    ReDim Spans(0 To 15)
    For Ordinal As LongInt = 0 To Clause.AlternativeCount - 1
        If CaseChargeWork() = 0 Then Exit Sub
        With Alternatives(AlternativeOrder(Offset + Ordinal))
            If .Kind <> 0 AndAlso .Kind <> 1 Then Exit Sub
            HasRange Or= (.Kind = 1)
            Dim As CaseInterval Bounds(0 To 15), HighBounds(0 To 3)
            Dim As Integer BoundCount, HighCount, NanMatches, HighNanMatches
            If Group.IsConstant Then
                If CaseTableBounds(Frame, .ConstantRow, Bounds(), BoundCount) = 0 Then Exit Sub
            Else
                If CaseRangePredicate(Frame, .FirstComparisonRow, .FirstRow, Bounds(), BoundCount) = 0 Then Exit Sub
                If .Kind = 1 Then
                    If CaseRangePredicate(Frame, .LastComparisonRow, .LastRow, HighBounds(), HighCount) = 0 Then Exit Sub
                    CaseIntersect Bounds(), BoundCount, HighBounds(), HighCount
                End If
            End If
            For BoundSlot As Integer = 0 To BoundCount - 1
                If CaseChargeWork() = 0 Then Exit Sub
                If SpanCount >= CASE_RANGE_SPAN_LIMIT Then CaseCoverageComplete = 0: Exit Sub
                If SpanCount > UBound(Spans) Then ReDim Preserve Spans(0 To (UBound(Spans) + 1) * 2 - 1)
                If Group.IsConstant Then
                    Spans(SpanCount).Lower = CaseRangeKey64(Bounds(BoundSlot).LowKey, Frame)
                    Spans(SpanCount).Upper = CaseRangeKey64(Bounds(BoundSlot).HighKey, Frame)
                Else
                    Spans(SpanCount).Lower = Bounds(BoundSlot).LowKey
                    Spans(SpanCount).Upper = Bounds(BoundSlot).HighKey
                End If
                SpanCount += 1
            Next BoundSlot
        End With
    Next Ordinal
    If (Clause.AlternativeCount < 3 AndAlso HasRange = 0) OrElse SpanCount = 0 Then Exit Sub
    If CaseRangeSort(Spans(), SpanCount) = 0 Then Exit Sub
    Dim As String UpperKey = Spans(0).Upper
    For Slot As LongInt = 1 To SpanCount - 1
        If CaseChargeWork() = 0 Then Exit Sub
        If Spans(Slot).Lower > UpperKey Then
            Dim As String NextKey = CaseRangeAdjacent(UpperKey, 1)
            If Len(NextKey) = 0 OrElse Spans(Slot).Lower <> NextKey Then Exit Sub
        End If
        If Spans(Slot).Upper > UpperKey Then UpperKey = Spans(Slot).Upper
    Next Slot
    Dim As String SitePath
    Dim As Integer SiteLine, SiteColumn
    If CaseRangeReportSite(Clause.StatementRow, SitePath, SiteLine, SiteColumn) = 0 Then CaseCoverageComplete = 0: Exit Sub
    CaseStage Pending(), PendingCount, Clause.StatementRow, 0, "FBL-CASE-011", _
        "constant Case alternatives cover one contiguous integer interval; consider one inclusive To range in the selector's type."
End Sub

#EndIf
' end of fb_linter_case_ranges.bi
