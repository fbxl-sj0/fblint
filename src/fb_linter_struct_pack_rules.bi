' Project: fb-linter aggregate layout policy
' File: fb_linter_struct_pack_rules.bi
' Purpose: Report proved padding in simple source-defined FreeBASIC records.
' Responsibilities: Validate native layout facts and publish ABI-safe reviews.
' This file intentionally does NOT reorder fields, add FIELD clauses, inspect
' unions, or claim that compiler-required alignment is inefficient.
'
' FreeBASIC FIELD can only reduce field alignment. This differs from the
' upstream Altera check, which can also increase a C structure's alignment.
' The transferable policy is therefore limited to measured padding. A finding
' describes the compiler layout and leaves any ABI-changing decision to the
' programmer.
#Ifndef FB_LINTER_STRUCT_PACK_RULES_BI
#Define FB_LINTER_STRUCT_PACK_RULES_BI

Const STRUCT_PACK_RULE_ID As String = "FBL-DESIGN-017"
Const STRUCT_PACK_WORK_LIMIT As LongInt = 32000000
Const STRUCT_PACK_ANONYMOUS_AGGREGATE As LongInt = &H2
Const STRUCT_PACK_MAX_LAYOUT_BYTES As LongInt = &H7FFFFFFF

Type StructPackFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    MessageText As String
End Type

Private Function StructPackNumber(ByVal RowIndex As LongInt, ByVal FieldIndex As Integer, _
    ByVal Minimum As LongInt, ByVal Maximum As LongInt, ByRef Result As LongInt) As Integer
    If RowIndex <= 0 Then Return 0
    Dim As String Text = Schema27Value(RowIndex, FieldIndex)
    If FblintParseSemanticInteger(Text, Result) = 0 OrElse Text <> LTrim(Str(Result)) Then Return 0
    Return (Result >= Minimum AndAlso Result <= Maximum)
End Function

Private Function StructPackScalarLayout(ByVal SymbolId As LongInt, ByRef PayloadBytes As LongInt, _
    ByRef TotalBytes As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String SymbolText = LTrim(Str(SymbolId))
    Dim As LongInt TypeRow = Schema27Find("T", SymbolText)
    Dim As LongInt LayoutRow = Schema27Find("U", SymbolText)
    Dim As LongInt NaturalRow = Schema27Find("K", "symbol", SymbolText, "natural-alignment")
    Dim As LongInt PackingRow = Schema27Find("K", "symbol", SymbolText, "packing-alignment")
    Dim As LongInt FinalRow = Schema27Find("K", "symbol", SymbolText, "layout-finalized")
    Dim As LongInt CountRow = Schema27Find("K", "symbol", SymbolText, "declared-field-count")
    Dim As LongInt BaseId, EffectiveAlignment, NaturalAlignment, PackingAlignment
    Dim As LongInt UnpaddedBytes, Options, FieldCount

    If TypeRow = 0 OrElse LayoutRow = 0 OrElse NaturalRow = 0 OrElse PackingRow = 0 OrElse _
       FinalRow = 0 OrElse CountRow = 0 Then FailureText = "aggregate layout facts are incomplete": Return 0
    If Schema27Value(TypeRow, 18) <> "source" OrElse Schema27Value(TypeRow, 3) <> "type" Then Return 0
    If Schema27Value(LayoutRow, 2) <> "type" OrElse Schema27Value(FinalRow, 4) <> "1" Then Return 0
    If StructPackNumber(LayoutRow, 3, 0, UBound(ContractSymbols), BaseId) = 0 OrElse _
       StructPackNumber(LayoutRow, 4, 1, 8, EffectiveAlignment) = 0 OrElse _
       StructPackNumber(LayoutRow, 5, 0, STRUCT_PACK_MAX_LAYOUT_BYTES, UnpaddedBytes) = 0 OrElse _
       StructPackNumber(LayoutRow, 6, 0, STRUCT_PACK_MAX_LAYOUT_BYTES, Options) = 0 OrElse _
       StructPackNumber(NaturalRow, 4, 1, 8, NaturalAlignment) = 0 OrElse _
       StructPackNumber(PackingRow, 4, 0, 8, PackingAlignment) = 0 OrElse _
       StructPackNumber(CountRow, 4, 0, Schema27Count("T"), FieldCount) = 0 OrElse _
       StructPackNumber(TypeRow, 13, 0, STRUCT_PACK_MAX_LAYOUT_BYTES, TotalBytes) = 0 Then
        FailureText = "aggregate layout numbers are invalid": Return 0
    End If

    ' Derived, anonymous and explicitly packed layouts carry contracts that a
    ' size-only suggestion cannot safely characterize. FIELD cannot increase
    ' alignment, so the effective value must be the natural value here.
    If BaseId <> 0 OrElse (Options And STRUCT_PACK_ANONYMOUS_AGGREGATE) <> 0 OrElse _
       PackingAlignment <> 0 OrElse EffectiveAlignment <> NaturalAlignment OrElse FieldCount = 0 Then Return 0
    If TotalBytes < UnpaddedBytes Then FailureText = "aggregate padded size precedes its unpadded size": Return 0

    Dim As LongInt PreviousEnd, FieldId, FieldRow, FieldBytes, FieldOffset
    Dim As LongInt ArrayRank, BitPosition, BitWidth, FieldAlignment
    For Ordinal As LongInt = 1 To FieldCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "aggregate layout work budget exceeded": Return 0
        Dim As String KeyText = "declared-field:" + LTrim(Str(Ordinal))
        Dim As LongInt OrderRow = Schema27Find("K", "symbol", SymbolText, KeyText)
        If StructPackNumber(OrderRow, 4, 1, UBound(ContractSymbols), FieldId) = 0 Then _
            FailureText = "declared aggregate field order is incomplete": Return 0
        FieldRow = Schema27Find("T", LTrim(Str(FieldId)))
        If FieldRow = 0 OrElse Schema27Value(FieldRow, 3) <> "field" OrElse _
           Schema27Value(FieldRow, 8) <> SymbolText OrElse Schema27Value(FieldRow, 18) <> "source" Then _
            FailureText = "declared aggregate field ownership is invalid": Return 0
        If StructPackNumber(FieldRow, 13, 1, STRUCT_PACK_MAX_LAYOUT_BYTES, FieldBytes) = 0 OrElse _
           StructPackNumber(FieldRow, 14, 0, STRUCT_PACK_MAX_LAYOUT_BYTES, FieldOffset) = 0 OrElse _
           StructPackNumber(Schema27Find("K", "symbol", LTrim(Str(FieldId)), "field-array-rank"), _
               4, 0, 8, ArrayRank) = 0 OrElse _
           StructPackNumber(Schema27Find("K", "symbol", LTrim(Str(FieldId)), "bit-position"), _
               4, 0, 255, BitPosition) = 0 OrElse _
           StructPackNumber(Schema27Find("K", "symbol", LTrim(Str(FieldId)), "bit-width"), _
               4, 0, 255, BitWidth) = 0 OrElse _
           StructPackNumber(Schema27Find("K", "symbol", LTrim(Str(FieldId)), "alignment"), _
               4, 0, 8, FieldAlignment) = 0 Then
            FailureText = "declared aggregate field layout is invalid": Return 0
        End If
        ' Arrays, bitfields and field-specific alignment need their own storage
        ' models. Refusing them avoids mistaking descriptors or containers for
        ' ordinary scalar payload.
        If ArrayRank <> 0 OrElse BitPosition <> 0 OrElse BitWidth <> 0 OrElse FieldAlignment <> 0 Then Return 0
        If FieldOffset < PreviousEnd OrElse FieldOffset > UnpaddedBytes OrElse _
           FieldBytes > UnpaddedBytes - FieldOffset Then Return 0
        If PayloadBytes > STRUCT_PACK_MAX_LAYOUT_BYTES - FieldBytes Then _
            FailureText = "aggregate payload size overflow": Return 0
        PayloadBytes += FieldBytes
        PreviousEnd = FieldOffset + FieldBytes
    Next Ordinal
    ' Exact closure proves that no hidden base, descriptor or trailing storage
    ' escaped the selected source-field sequence.
    If PreviousEnd <> UnpaddedBytes OrElse PayloadBytes > TotalBytes Then Return 0
    Return -1
End Function

Sub RunStructPackChecks(ByRef RootPath As String)
    Dim As String RuleId = STRUCT_PACK_RULE_ID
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

    Dim As StructPackFinding Pending()
    ReDim Pending(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As LongInt PendingCount, WorkLeft = STRUCT_PACK_WORK_LIMIT
    Dim As String FailureText
    Dim As LongInt RowIndex = Schema27First("T")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "aggregate layout work budget exceeded": Exit Do
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 1)
        If SymbolId > 0 AndAlso Schema27Find("T", LTrim(Str(SymbolId))) = RowIndex AndAlso _
           Schema27Number(Schema27Find("S", LTrim(Str(SymbolId))), 3) = FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then
            Dim As LongInt PayloadBytes, TotalBytes
            If StructPackScalarLayout(SymbolId, PayloadBytes, TotalBytes, WorkLeft, FailureText) Then
                Dim As LongInt PaddingBytes = TotalBytes - PayloadBytes
                If PaddingBytes > 0 Then
                    Dim As LongInt DeclarationIndex = ContractSymbols(SymbolId).FirstDeclaration - 1
                    If DeclarationIndex < 0 OrElse DeclarationIndex >= ContractDeclarationCount Then
                        FailureText = "aggregate declaration location is unavailable": Exit Do
                    End If
                    If PendingCount > UBound(Pending) Then _
                        ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                    With ContractDeclarations(DeclarationIndex)
                        Pending(PendingCount).Path = .SourcePath
                        Pending(PendingCount).LineNumber = .LineNumber
                        Pending(PendingCount).ColumnNumber = .StartColumn + 1
                    End With
                    Pending(PendingCount).MessageText = "Compiler layout for Type " + _
                        ContractSymbols(SymbolId).NameText + " uses " + LTrim(Str(TotalBytes)) + _
                        " bytes for " + LTrim(Str(PayloadBytes)) + " bytes of declared scalar fields (" + _
                        LTrim(Str(PaddingBytes)) + " padding bytes). Review whether the padding is intentional; " + _
                        "do not change FIELD or the binary layout without checking every ABI and storage contract."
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
        RecordAnalysisFailure "fb-linter: aggregate layout publication budget exceeded for " + RootPath
        Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ' ConstantReportAt accepts a mutable rule string so suppression
            ' accounting uses the same selected ID as publication planning.
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, _
                .MessageText, "design", SEVERITY_INFO
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_struct_pack_rules.bi
