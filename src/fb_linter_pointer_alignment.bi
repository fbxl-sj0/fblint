' Project: fb-linter pointer alignment policy
' File: fb_linter_pointer_alignment.bi
' Purpose: Review explicit casts that increase the pointee alignment contract.
' Responsibilities: Original pointer types, target layout and atomic source sites.
' This file intentionally does NOT prove the alignment of a runtime address.
#Ifndef FB_LINTER_POINTER_ALIGNMENT_BI
#Define FB_LINTER_POINTER_ALIGNMENT_BI

Const POINTER_ALIGNMENT_WORK_LIMIT As LongInt = 32000000
Const POINTER_ALIGNMENT_SITE_LIMIT As Integer = 100000

' -------------------------------------------------------------------------
' Target layout of the immediate pointee
' -------------------------------------------------------------------------

Private Function PointerAlignmentValid(ByVal AlignmentBytes As LongInt) As Integer
    ' These are the alignments accepted by FBC's typeCalcNaturalAlign, not
    ' host sizeof values. Target Y rows already include ABI reductions.
    Return AlignmentBytes = 1 OrElse AlignmentBytes = 2 OrElse _
        AlignmentBytes = 4 OrElse AlignmentBytes = 8
End Function

Private Function PointerAlignmentLayout(ByRef Fact As SemanticExpressionFact, _
    ByRef AlignmentBytes As LongInt, ByRef FailureText As String) As Integer
    AlignmentBytes = 0
    If Fact.PointerDepth < 1 Then Return -1
    Dim As LongInt BaseType = Fact.Dtype And 31
    ' Removing one pointer level can leave another pointer. The pointee is
    ' then a pointer value, regardless of its ultimate base type or Const bits.
    If Fact.PointerDepth > 1 Then BaseType = 24 ' FB_DATATYPE_POINTER.
    Select Case BaseType
    Case 0, 22, 23 ' Any, function and unresolved forward types have no layout.
        Return -1
    Case 20 ' FB_DATATYPE_STRUCT.
        Dim As LongInt TypeId = EnumCanonicalSymbolId(Fact.SubtypeId)
        If TypeId < 1 OrElse TypeId > UBound(ContractSymbols) OrElse _
           ContractSymbols(TypeId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then
            FailureText = "pointer alignment nominal type is unavailable": Return 0
        End If
        Dim As String TypeKey = LTrim(Str(TypeId))
        Dim As LongInt FinalRow = Schema27Find("K", "symbol", TypeKey, "layout-finalized")
        Dim As LongInt NaturalRow = Schema27Find("K", "symbol", TypeKey, "natural-alignment")
        Dim As LongInt PackingRow = Schema27Find("K", "symbol", TypeKey, "packing-alignment")
        Dim As LongInt LayoutRow = Schema27Find("U", TypeKey)
        If FinalRow = 0 OrElse NaturalRow = 0 OrElse PackingRow = 0 OrElse LayoutRow = 0 Then
            FailureText = "pointer alignment aggregate layout is incomplete": Return 0
        End If
        If Schema27Number(FinalRow, 4) = 0 Then Return -1
        If Schema27Number(FinalRow, 4) <> 1 OrElse ContractSymbols(TypeId).ElementBytes < 1 Then
            FailureText = "pointer alignment aggregate size is invalid": Return 0
        End If
        Dim As LongInt NaturalBytes = Schema27Number(NaturalRow, 4)
        Dim As LongInt PackingBytes = Schema27Number(PackingRow, 4)
        If PointerAlignmentValid(NaturalBytes) = 0 OrElse PackingBytes < 0 OrElse _
           (PackingBytes > 0 AndAlso (PackingBytes And (PackingBytes - 1)) <> 0) OrElse _
           Schema27Number(LayoutRow, 4) <> IIf(PackingBytes > 0, PackingBytes, NaturalBytes) Then
            FailureText = "pointer alignment aggregate receipts disagree": Return 0
        End If
        ' FIELD=N caps field alignment; it cannot increase natural alignment.
        AlignmentBytes = NaturalBytes
        If PackingBytes > 0 AndAlso PackingBytes < AlignmentBytes Then AlignmentBytes = PackingBytes
    Case Else
        Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(Fact.ModuleOrdinal)), LTrim(Str(BaseType)))
        If TypeRow = 0 OrElse Schema27Number(TypeRow, 4) < 1 OrElse _
           PointerAlignmentValid(Schema27Number(TypeRow, 5)) = 0 Then
            FailureText = "pointer alignment target scalar layout is incomplete": Return 0
        End If
        AlignmentBytes = Schema27Number(TypeRow, 5)
    End Select
    Return -1
End Function

' -------------------------------------------------------------------------
' Original explicit casts and bounded publication
' -------------------------------------------------------------------------

Sub RunPointerAlignmentChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled("FBL-PTR-051", "ptr") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: pointer alignment requires complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "explicit-cast-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-macro-expressions") = 0 Then
            RecordAnalysisFailure "fb-linter: pointer alignment requires original cast inputs for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = POINTER_ALIGNMENT_WORK_LIMIT, ByteCount
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending()
    Dim As String Messages()
    ReDim Pending(0 To 31): ReDim Messages(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "pointer alignment expression budget exceeded": Exit Do
        If Schema27Value(RowIndex, 2) = "cast" AndAlso Schema27Value(RowIndex, 3) = "cast" Then
            Dim As SemanticExpressionFact ResultFact, InputFact
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), ResultFact) = 0 OrElse _
               SemanticExpressionRead(Schema27Number(RowIndex, 4), InputFact) = 0 OrElse _
               ResultFact.ModuleOrdinal <> InputFact.ModuleOrdinal Then
                FailureText = "pointer alignment original typed inputs are unavailable": Exit Do
            End If
            If ResultFact.PointerDepth > 0 AndAlso InputFact.PointerDepth > 0 Then
                Dim As LongInt FromAlignment, ToAlignment
                If PointerAlignmentLayout(InputFact, FromAlignment, FailureText) = 0 OrElse _
                   PointerAlignmentLayout(ResultFact, ToAlignment, FailureText) = 0 Then Exit Do
                If FromAlignment > 0 AndAlso ToAlignment > FromAlignment Then
                    If PendingCount >= POINTER_ALIGNMENT_SITE_LIMIT Then FailureText = "pointer alignment site limit exceeded": Exit Do
                    If PendingCount > UBound(Pending) Then
                        ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                        ReDim Preserve Messages(0 To UBound(Pending))
                    End If
                    If ExplicitCastStage(RowIndex, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), _
                        FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    Messages(PendingCount) = "Explicit pointer cast increases the immediate pointee alignment contract from " + _
                        LTrim(Str(FromAlignment)) + " to " + LTrim(Str(ToAlignment)) + _
                        " bytes. Verify the address alignment before typed access; the cast does not establish it. No automatic rewrite."
                    PendingCount += 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: pointer alignment publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-PTR-051", Messages(Slot), "ptr"
    Next Slot
End Sub

#EndIf
' end of fb_linter_pointer_alignment.bi
