' Project: fb-linter aggregate layout performance policy
' File: fb_linter_padding_performance.bi
' Purpose: Find source-defined Types with excessive avoidable layout padding.
' Responsibilities: Reproduce Clang's padding estimate from target layout facts.
' This file intentionally does NOT reorder fields, alter FIELD clauses, inspect
' unions or inheritance, or claim that an ABI-changing rewrite is always safe.
'
' The upstream checker estimates the padding after an alignment-aware field
' order and reports only when the avoidable bytes exceed AllowedPad. FreeBASIC
' can expose the same target-specific sizes, offsets and alignments, but field
' order can be an ABI and storage contract. This rule therefore reports the
' measured opportunity without producing a fix.
#Ifndef FB_LINTER_PADDING_PERFORMANCE_BI
#Define FB_LINTER_PADDING_PERFORMANCE_BI

Const PADDING_PERFORMANCE_RULE_ID As String = "FBL-DESIGN-018"
Const PADDING_PERFORMANCE_ALLOWED_PAD As LongInt = 24
Const PADDING_PERFORMANCE_WORK_LIMIT As LongInt = 32000000
Const PADDING_PERFORMANCE_ANONYMOUS_AGGREGATE As LongInt = &H2
Const PADDING_PERFORMANCE_POINTER_MASK As LongInt = &H1E0
Const PADDING_PERFORMANCE_TYPE_MASK As LongInt = 31
Const PADDING_PERFORMANCE_TYPE_UDT As LongInt = 20
Const PADDING_PERFORMANCE_TYPE_POINTER As LongInt = 24
Const PADDING_PERFORMANCE_MAX_VALUE As LongInt = &H7FFFFFFF
Const PADDING_PERFORMANCE_ORDER_LIMIT As LongInt = 1024

Type PaddingPerformanceField
    SymbolId As LongInt
    Ordinal As LongInt
    OffsetBytes As LongInt
    SizeBytes As LongInt
    AlignmentBytes As LongInt
End Type

Type PaddingPerformanceFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    MessageText As String
End Type

Type PaddingPerformanceArrayInfo
    RankValue As LongInt
    RowCount As LongInt
    DimensionMask As LongInt
    ElementCount As LongInt
    Supported As Integer
End Type

Private Function PaddingPerformanceNumber(ByVal RowIndex As LongInt, ByVal FieldIndex As Integer, _
    ByVal Minimum As LongInt, ByVal Maximum As LongInt, ByRef Result As LongInt) As Integer
    If RowIndex <= 0 Then Return 0
    Dim As String Text = Schema27Value(RowIndex, FieldIndex)
    If FblintParseSemanticInteger(Text, Result) = 0 OrElse Text <> LTrim(Str(Result)) Then Return 0
    Return (Result >= Minimum AndAlso Result <= Maximum)
End Function

Private Function PaddingPerformanceAlignUp(ByVal Value As LongInt, ByVal Alignment As LongInt, _
    ByRef Result As LongInt) As Integer
    If Value < 0 OrElse Alignment < 1 OrElse (Alignment And (Alignment - 1)) <> 0 Then Return 0
    If Value > PADDING_PERFORMANCE_MAX_VALUE - (Alignment - 1) Then Return 0
    Result = (Value + Alignment - 1) And -Alignment
    Return -1
End Function

Private Function PaddingPerformanceIndexArrays(Arrays() As PaddingPerformanceArrayInfo, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ' Retained T snapshots do not form a dense symbol table. References keep
    ' compiler symbol IDs even when unrelated snapshots have been discarded.
    ReDim Arrays(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("A")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "aggregate padding work budget exceeded": Return 0
        Dim As LongInt SymbolId, RankValue, DimensionValue
        If PaddingPerformanceNumber(RowIndex, 1, 1, UBound(ContractSymbols), SymbolId) = 0 OrElse _
           PaddingPerformanceNumber(RowIndex, 2, -1, 8, RankValue) = 0 OrElse _
           PaddingPerformanceNumber(RowIndex, 3, -1, 7, DimensionValue) = 0 Then _
            FailureText = "array identity is invalid": Return 0
        With Arrays(SymbolId)
            If RankValue < 1 OrElse DimensionValue < 0 OrElse Schema27Value(RowIndex, 4) <> "fixed" Then
                .Supported = 0
                .RankValue = RankValue
                .RowCount += 1
            Else
                Dim As LongInt LowerBound, UpperBound
                If PaddingPerformanceNumber(RowIndex, 5, -PADDING_PERFORMANCE_MAX_VALUE, _
                    PADDING_PERFORMANCE_MAX_VALUE, LowerBound) = 0 OrElse _
                   PaddingPerformanceNumber(RowIndex, 6, -PADDING_PERFORMANCE_MAX_VALUE, _
                    PADDING_PERFORMANCE_MAX_VALUE, UpperBound) = 0 Then _
                    FailureText = "fixed array bounds are invalid": Return 0
                If UpperBound < LowerBound OrElse DimensionValue >= RankValue OrElse _
                   (.RankValue <> 0 AndAlso .RankValue <> RankValue) OrElse _
                   (.DimensionMask And (1 Shl DimensionValue)) <> 0 Then _
                    FailureText = "fixed array dimensions are inconsistent": Return 0
                Dim As LongInt Extent = UpperBound - LowerBound + 1
                If Extent < 1 Then FailureText = "fixed array extent is invalid": Return 0
                If .RowCount = 0 Then .ElementCount = 1: .Supported = -1
                If .Supported AndAlso .ElementCount > PADDING_PERFORMANCE_MAX_VALUE \ Extent Then _
                    FailureText = "fixed array element count overflow": Return 0
                .RankValue = RankValue
                .RowCount += 1
                .DimensionMask Or= 1 Shl DimensionValue
                If .Supported Then .ElementCount *= Extent
            End If
        End With
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For SymbolId As LongInt = 1 To UBound(Arrays)
        With Arrays(SymbolId)
            If .Supported AndAlso (.RowCount <> .RankValue OrElse _
               .DimensionMask <> (1 Shl .RankValue) - 1) Then _
                FailureText = "fixed array dimensions are incomplete": Return 0
        End With
    Next SymbolId
    Return -1
End Function

Private Function PaddingPerformanceFieldAlignment(ByVal FieldRow As LongInt, _
    ByRef AlignmentBytes As LongInt) As Integer
    Dim As LongInt DataType, SubTypeId
    If PaddingPerformanceNumber(FieldRow, 6, 0, PADDING_PERFORMANCE_MAX_VALUE, DataType) = 0 OrElse _
       PaddingPerformanceNumber(FieldRow, 7, 0, UBound(ContractSymbols), SubTypeId) = 0 Then Return 0
    If (DataType And PADDING_PERFORMANCE_POINTER_MASK) <> 0 Then
        DataType = PADDING_PERFORMANCE_TYPE_POINTER
    Else
        DataType And= PADDING_PERFORMANCE_TYPE_MASK
    End If
    If DataType = PADDING_PERFORMANCE_TYPE_UDT Then
        If SubTypeId = 0 Then Return 0
        Return PaddingPerformanceNumber(Schema27Find("K", "symbol", LTrim(Str(SubTypeId)), _
            "natural-alignment"), 4, 1, 8, AlignmentBytes)
    End If
    Dim As String ModuleText = LTrim(Str(Schema27Rows(FieldRow).ModuleOrdinal))
    Return PaddingPerformanceNumber(Schema27Find("Y", ModuleText, LTrim(Str(DataType))), _
        5, 1, 8, AlignmentBytes)
End Function

Private Function PaddingPerformanceCollectFields(ByVal SymbolId As LongInt, _
    Arrays() As PaddingPerformanceArrayInfo, Fields() As PaddingPerformanceField, ByRef FieldCount As LongInt, _
    ByRef TotalBytes As LongInt, ByRef RecordAlignment As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String SymbolText = LTrim(Str(SymbolId))
    Dim As LongInt TypeRow = Schema27Find("T", SymbolText)
    Dim As LongInt LayoutRow = Schema27Find("U", SymbolText)
    Dim As LongInt FinalRow = Schema27Find("K", "symbol", SymbolText, "layout-finalized")
    Dim As LongInt PackingRow = Schema27Find("K", "symbol", SymbolText, "packing-alignment")
    Dim As LongInt CountRow = Schema27Find("K", "symbol", SymbolText, "declared-field-count")
    Dim As LongInt BaseId, OptionsValue, PackingAlignment
    If TypeRow = 0 OrElse LayoutRow = 0 OrElse FinalRow = 0 OrElse _
       PackingRow = 0 OrElse CountRow = 0 Then FailureText = "aggregate layout facts are incomplete": Return 0
    If Schema27Value(TypeRow, 18) <> "source" OrElse Schema27Value(TypeRow, 3) <> "type" OrElse _
       Schema27Value(LayoutRow, 2) <> "type" OrElse Schema27Value(FinalRow, 4) <> "1" Then Return 0
    If PaddingPerformanceNumber(LayoutRow, 3, 0, UBound(ContractSymbols), BaseId) = 0 OrElse _
       PaddingPerformanceNumber(LayoutRow, 4, 1, 8, RecordAlignment) = 0 OrElse _
       PaddingPerformanceNumber(LayoutRow, 6, 0, PADDING_PERFORMANCE_MAX_VALUE, OptionsValue) = 0 OrElse _
       PaddingPerformanceNumber(PackingRow, 4, 0, 8, PackingAlignment) = 0 OrElse _
       PaddingPerformanceNumber(CountRow, 4, 0, Schema27Count("T"), FieldCount) = 0 OrElse _
       PaddingPerformanceNumber(TypeRow, 13, 0, PADDING_PERFORMANCE_MAX_VALUE, TotalBytes) = 0 Then
        FailureText = "aggregate layout numbers are invalid": Return 0
    End If
    If BaseId <> 0 OrElse (OptionsValue And PADDING_PERFORMANCE_ANONYMOUS_AGGREGATE) <> 0 OrElse _
       PackingAlignment <> 0 OrElse FieldCount = 0 Then Return 0
    ReDim Fields(0 To FieldCount - 1)
    Dim As LongInt PreviousEnd
    For Ordinal As LongInt = 1 To FieldCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "aggregate padding work budget exceeded": Return 0
        Dim As LongInt FieldId, FieldRow, ElementBytes, FieldOffset
        Dim As LongInt ArrayRank, BitPosition, BitWidth, ExplicitAlignment, ElementCount
        If PaddingPerformanceNumber(Schema27Find("K", "symbol", SymbolText, _
            "declared-field:" + LTrim(Str(Ordinal))), 4, 1, UBound(ContractSymbols), FieldId) = 0 Then _
            FailureText = "declared aggregate field order is incomplete": Return 0
        Dim As String FieldText = LTrim(Str(FieldId))
        FieldRow = Schema27Find("T", FieldText)
        If FieldRow = 0 OrElse Schema27Value(FieldRow, 3) <> "field" OrElse _
           Schema27Value(FieldRow, 8) <> SymbolText OrElse Schema27Value(FieldRow, 18) <> "source" Then _
            FailureText = "declared aggregate field ownership is invalid": Return 0
        If PaddingPerformanceNumber(FieldRow, 13, 1, PADDING_PERFORMANCE_MAX_VALUE, ElementBytes) = 0 OrElse _
           PaddingPerformanceNumber(FieldRow, 14, 0, PADDING_PERFORMANCE_MAX_VALUE, FieldOffset) = 0 OrElse _
           PaddingPerformanceNumber(Schema27Find("K", "symbol", FieldText, "field-array-rank"), _
               4, 0, 8, ArrayRank) = 0 OrElse _
           PaddingPerformanceNumber(Schema27Find("K", "symbol", FieldText, "bit-position"), _
               4, 0, 255, BitPosition) = 0 OrElse _
           PaddingPerformanceNumber(Schema27Find("K", "symbol", FieldText, "bit-width"), _
               4, 0, 255, BitWidth) = 0 OrElse _
           PaddingPerformanceNumber(Schema27Find("K", "symbol", FieldText, "alignment"), _
               4, 0, 8, ExplicitAlignment) = 0 Then
            FailureText = "declared aggregate field layout is invalid": Return 0
        End If
        If BitPosition <> 0 OrElse BitWidth <> 0 OrElse ExplicitAlignment <> 0 Then Return 0
        If ArrayRank = 0 Then
            If Arrays(FieldId).RowCount <> 0 Then FailureText = "scalar field has array bounds": Return 0
            ElementCount = 1
        Else
            If Arrays(FieldId).Supported = 0 OrElse Arrays(FieldId).RankValue <> ArrayRank Then Return 0
            ElementCount = Arrays(FieldId).ElementCount
        End If
        If ElementBytes > PADDING_PERFORMANCE_MAX_VALUE \ ElementCount Then _
            FailureText = "aggregate field size overflow": Return 0
        With Fields(Ordinal - 1)
            .SymbolId = FieldId
            .Ordinal = Ordinal
            .OffsetBytes = FieldOffset
            .SizeBytes = ElementBytes * ElementCount
            If PaddingPerformanceFieldAlignment(FieldRow, .AlignmentBytes) = 0 Then _
                FailureText = "aggregate field alignment is invalid": Return 0
            If .OffsetBytes < PreviousEnd OrElse .OffsetBytes > TotalBytes OrElse _
               .SizeBytes > TotalBytes - .OffsetBytes Then Return 0
            PreviousEnd = .OffsetBytes + .SizeBytes
        End With
    Next Ordinal
    If Fields(0).OffsetBytes <> 0 OrElse PreviousEnd > TotalBytes Then Return 0
    Return -1
End Function

Private Function PaddingPerformanceBaseline(Fields() As PaddingPerformanceField, _
    ByVal FieldCount As LongInt, ByVal TotalBytes As LongInt, ByRef Result As LongInt) As Integer
    If FieldCount < 1 Then Return 0
    Dim As LongInt PreviousEnd = Fields(0).OffsetBytes
    Result = 0
    For Slot As LongInt = 0 To FieldCount - 1
        If Fields(Slot).OffsetBytes < PreviousEnd Then Return 0
        If Result > PADDING_PERFORMANCE_MAX_VALUE - (Fields(Slot).OffsetBytes - PreviousEnd) Then Return 0
        Result += Fields(Slot).OffsetBytes - PreviousEnd
        PreviousEnd = Fields(Slot).OffsetBytes + Fields(Slot).SizeBytes
    Next Slot
    If PreviousEnd > TotalBytes OrElse Result > PADDING_PERFORMANCE_MAX_VALUE - (TotalBytes - PreviousEnd) Then Return 0
    Result += TotalBytes - PreviousEnd
    Return -1
End Function

Private Function PaddingPerformanceOptimal(Fields() As PaddingPerformanceField, _
    ByVal FieldCount As LongInt, ByVal RecordAlignment As LongInt, _
    ByRef Result As LongInt, ByRef OrderText As String) As Integer
    If FieldCount < 1 Then Return 0
    Dim As UByte Used(0 To FieldCount - 1)
    Dim As LongInt OffsetBytes = Fields(0).OffsetBytes
    Result = 0
    For Placement As LongInt = 1 To FieldCount
        Dim As LongInt BestSlot = -1
        For Slot As LongInt = 0 To FieldCount - 1
            If Used(Slot) = 0 AndAlso (OffsetBytes And (Fields(Slot).AlignmentBytes - 1)) = 0 Then
                If BestSlot < 0 OrElse Fields(Slot).AlignmentBytes > Fields(BestSlot).AlignmentBytes OrElse _
                   (Fields(Slot).AlignmentBytes = Fields(BestSlot).AlignmentBytes AndAlso _
                    Fields(Slot).SizeBytes < Fields(BestSlot).SizeBytes) OrElse _
                   (Fields(Slot).AlignmentBytes = Fields(BestSlot).AlignmentBytes AndAlso _
                    Fields(Slot).SizeBytes = Fields(BestSlot).SizeBytes AndAlso _
                    Fields(Slot).Ordinal < Fields(BestSlot).Ordinal) Then BestSlot = Slot
            End If
        Next Slot
        If BestSlot < 0 Then
            Dim As LongInt SmallestAlignment = PADDING_PERFORMANCE_MAX_VALUE
            For Slot As LongInt = 0 To FieldCount - 1
                If Used(Slot) = 0 AndAlso Fields(Slot).AlignmentBytes < SmallestAlignment Then _
                    SmallestAlignment = Fields(Slot).AlignmentBytes
            Next Slot
            Dim As LongInt NextOffset
            If SmallestAlignment = PADDING_PERFORMANCE_MAX_VALUE OrElse _
               PaddingPerformanceAlignUp(OffsetBytes, SmallestAlignment, NextOffset) = 0 OrElse _
               Result > PADDING_PERFORMANCE_MAX_VALUE - (NextOffset - OffsetBytes) Then Return 0
            Result += NextOffset - OffsetBytes
            OffsetBytes = NextOffset
            Placement -= 1
        Else
            If OffsetBytes > PADDING_PERFORMANCE_MAX_VALUE - Fields(BestSlot).SizeBytes Then Return 0
            OffsetBytes += Fields(BestSlot).SizeBytes
            Used(BestSlot) = 1
            If Len(OrderText) < PADDING_PERFORMANCE_ORDER_LIMIT Then
                Dim As String FieldName
                If Fields(BestSlot).SymbolId > 0 AndAlso _
                   Fields(BestSlot).SymbolId <= UBound(ContractSymbols) Then _
                    FieldName = ContractSymbols(Fields(BestSlot).SymbolId).NameText
                If Len(FieldName) = 0 Then FieldName = "field " + LTrim(Str(Fields(BestSlot).Ordinal))
                If Len(OrderText) Then OrderText += ", "
                Dim As LongInt RemainingBytes = PADDING_PERFORMANCE_ORDER_LIMIT - Len(OrderText)
                If Len(FieldName) <= RemainingBytes Then
                    OrderText += FieldName
                ElseIf RemainingBytes >= 3 Then
                    OrderText += Left(FieldName, RemainingBytes - 3) + "..."
                End If
            End If
        End If
    Next Placement
    Dim As LongInt FinalSize
    If PaddingPerformanceAlignUp(OffsetBytes, RecordAlignment, FinalSize) = 0 OrElse _
       Result > PADDING_PERFORMANCE_MAX_VALUE - (FinalSize - OffsetBytes) Then Return 0
    Result += FinalSize - OffsetBytes
    Return -1
End Function

Private Function PaddingPerformanceIndexMultipliers(Arrays() As PaddingPerformanceArrayInfo, _
    Multipliers() As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Multipliers(0 To UBound(ContractSymbols))
    For TypeId As LongInt = 0 To UBound(Multipliers)
        Multipliers(TypeId) = 1
    Next TypeId
    Dim As LongInt RowIndex = Schema27First("T")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "aggregate padding work budget exceeded": Return 0
        If Schema27Value(RowIndex, 3) = "variable" AndAlso Schema27Value(RowIndex, 18) = "source" Then
            Dim As LongInt DataType, SubTypeId, SymbolId
            If PaddingPerformanceNumber(RowIndex, 1, 1, UBound(ContractSymbols), SymbolId) = 0 Then _
                FailureText = "array symbol identity is invalid": Return 0
            If Arrays(SymbolId).Supported Then
                If PaddingPerformanceNumber(RowIndex, 6, 0, PADDING_PERFORMANCE_MAX_VALUE, DataType) = 0 OrElse _
                   PaddingPerformanceNumber(RowIndex, 7, 0, UBound(ContractSymbols), SubTypeId) = 0 Then _
                    FailureText = "array type identity is invalid": Return 0
                If (DataType And PADDING_PERFORMANCE_POINTER_MASK) = 0 AndAlso _
                   (DataType And PADDING_PERFORMANCE_TYPE_MASK) = PADDING_PERFORMANCE_TYPE_UDT AndAlso SubTypeId > 0 Then
                    If Arrays(SymbolId).ElementCount > Multipliers(SubTypeId) Then _
                        Multipliers(SubTypeId) = Arrays(SymbolId).ElementCount
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Sub RunPaddingPerformanceChecks(ByRef RootPath As String)
    Dim As String RuleId = PADDING_PERFORMANCE_RULE_ID
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(RuleId, "design") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If AggregateFieldOrderAvailable(ModuleOrdinal) = 0 Then
            RecordAnalysisFailure "fb-linter: aggregate field order is unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    If Schema27ValidateAggregateFields() = 0 Then
        RecordAnalysisFailure "fb-linter: aggregate field order is incomplete for " + RootPath
        Exit Sub
    End If

    Dim As PaddingPerformanceFinding Pending()
    ReDim Pending(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As LongInt PendingCount, WorkLeft = PADDING_PERFORMANCE_WORK_LIMIT
    Dim As String FailureText
    Dim As PaddingPerformanceArrayInfo Arrays()
    Dim As LongInt TypeMultipliers()
    If PaddingPerformanceIndexArrays(Arrays(), WorkLeft, FailureText) = 0 OrElse _
       PaddingPerformanceIndexMultipliers(Arrays(), TypeMultipliers(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("T")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "aggregate padding work budget exceeded": Exit Do
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 1)
        If SymbolId > 0 AndAlso Schema27Find("T", LTrim(Str(SymbolId))) = RowIndex AndAlso _
           Schema27Number(Schema27Find("S", LTrim(Str(SymbolId))), 3) = FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then
            Dim As PaddingPerformanceField Fields()
            Dim As LongInt FieldCount, TotalBytes, RecordAlignment
            If PaddingPerformanceCollectFields(SymbolId, Arrays(), Fields(), FieldCount, TotalBytes, _
               RecordAlignment, WorkLeft, FailureText) Then
                Dim As LongInt BaselinePad, OptimalPad, Multiplier = TypeMultipliers(SymbolId)
                Dim As String OptimalOrder
                If PaddingPerformanceBaseline(Fields(), FieldCount, TotalBytes, BaselinePad) = 0 OrElse _
                   PaddingPerformanceOptimal(Fields(), FieldCount, RecordAlignment, OptimalPad, OptimalOrder) = 0 Then
                    FailureText = "aggregate padding calculation overflow": Exit Do
                End If
                If OptimalPad > BaselinePad Then FailureText = "aggregate padding estimate exceeds baseline": Exit Do
                If BaselinePad - OptimalPad > PADDING_PERFORMANCE_MAX_VALUE \ Multiplier Then _
                    FailureText = "aggregate avoidable padding overflow": Exit Do
                Dim As LongInt AvoidableBytes = (BaselinePad - OptimalPad) * Multiplier
                If AvoidableBytes > PADDING_PERFORMANCE_ALLOWED_PAD Then
                    Dim As LongInt DeclarationIndex = ContractSymbols(SymbolId).FirstDeclaration - 1
                    If DeclarationIndex < 0 OrElse DeclarationIndex >= ContractDeclarationCount Then _
                        FailureText = "aggregate declaration location is unavailable": Exit Do
                    If PendingCount > UBound(Pending) Then _
                        ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                    With ContractDeclarations(DeclarationIndex)
                        Pending(PendingCount).Path = .SourcePath
                        Pending(PendingCount).LineNumber = .LineNumber
                        Pending(PendingCount).ColumnNumber = .StartColumn + 1
                    End With
                    Pending(PendingCount).MessageText = "Compiler layout for Type " + _
                        ContractSymbols(SymbolId).NameText + " has " + LTrim(Str(BaselinePad)) + _
                        " padding bytes; an alignment-aware field order is estimated at " + _
                        LTrim(Str(OptimalPad)) + ". Estimated field order: " + OptimalOrder + "."
                    If Multiplier > 1 Then Pending(PendingCount).MessageText += " A fixed array of " + _
                        LTrim(Str(Multiplier)) + " elements raises the estimated avoidable storage to " + _
                        LTrim(Str(AvoidableBytes)) + " bytes."
                    Pending(PendingCount).MessageText += " Consider reordering only after checking ABI, " + _
                        "serialized-data and positional-initialization contracts."
                    PendingCount += 1
                End If
            End If
            If Len(FailureText) Then Exit Do
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, _
               RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: aggregate padding publication budget exceeded for " + RootPath
        Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, _
                .MessageText, "design", SEVERITY_INFO
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_padding_performance.bi
