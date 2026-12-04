' Project: fb-linter typed pointer units
' File: fb_linter_element_count.bi
' Purpose: Review byte-size factors supplied as scaled element offsets.
' Responsibilities: Original pointer/query types, unit factors and physical sites.
' This file intentionally does NOT guess byte-count APIs or rewrite arithmetic.
#Ifndef FB_LINTER_ELEMENT_COUNT_BI
#Define FB_LINTER_ELEMENT_COUNT_BI

Const ELEMENT_COUNT_WORK_LIMIT As LongInt = 64000000
Const ELEMENT_COUNT_STORAGE_LIMIT As LongInt = 256 * 1024 * 1024
Const ELEMENT_COUNT_FINDING_LIMIT As LongInt = 100000

' -------------------------------------------------------------------------
' Original size factors, before folding and pointer stride multiplication
' -------------------------------------------------------------------------

Private Function ElementCountPointer(ByRef Fact As SemanticExpressionFact) As Integer
    If Fact.PointerDepth < 1 Then Return 0
    If Fact.PointerDepth > 1 Then Return -1
    ' A byte-addressed pointer does not scale twice. BOOLEAN, BYTE, UBYTE and
    ' ZSTRING elements all occupy one byte. ANY is untyped byte arithmetic.
    Select Case Fact.Dtype And 31
    Case 0 To 4: Return 0
    Case 20
        Dim As LongInt TypeId = EnumCanonicalSymbolId(Fact.SubtypeId)
        If TypeId < 1 OrElse TypeId > UBound(ContractSymbols) Then Return 0
        Return (ContractSymbols(TypeId).ElementBytes > 1)
    End Select
    Return -1
End Function

' An exponent describes the matching byte-size factor in the count expression.
' Multiplication adds exponents; division subtracts them. This retains nested
' denominator inversion and keeps explicit byte-to-element conversion quiet.
' Unsupported sums/calls are opaque factors, rather than invented identities.
Private Function ElementCountExponent(ByRef Fact As SemanticExpressionFact, _
    ByVal PointeeDtype As LongInt, ByVal PointeeSubtype As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal Depth As Integer = 0) As LongInt
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If Schema27Value(Fact.RowIndex, 11) = "overloaded" Then Return 0
    If Fact.OperatorRow > 0 Then
        Dim As SemanticExpressionOperation Operation
        If SemanticExpressionGetOperation(Fact, Operation) = 0 Then
            FailureText = "element-count original operation is unavailable": Return 0
        End If
        Select Case Operation.Family
        Case "group", "cast"
            If SemanticExpressionIsNumeric(Fact) = 0 Then Return 0
            Return ElementCountExponent(Operation.OriginalLeft, PointeeDtype, PointeeSubtype, WorkLeft, FailureText, Depth + 1)
        Case "unary"
            If Operation.OperatorText <> "negate" Then Return 0
            Return ElementCountExponent(Operation.OriginalLeft, PointeeDtype, PointeeSubtype, WorkLeft, FailureText, Depth + 1)
        Case "binary"
            If Schema20Choice(Operation.OperatorText, "|multiply|divide|integer-divide|") = 0 Then Return 0
            Dim As LongInt LeftExponent = ElementCountExponent(Operation.OriginalLeft, PointeeDtype, _
                PointeeSubtype, WorkLeft, FailureText, Depth + 1)
            Dim As LongInt RightExponent = ElementCountExponent(Operation.OriginalRight, PointeeDtype, _
                PointeeSubtype, WorkLeft, FailureText, Depth + 1)
            If Operation.OperatorText = "multiply" Then Return LeftExponent + RightExponent
            Return LeftExponent - RightExponent
        End Select
        Return 0
    End If
    Dim As SemanticExpressionFact QueryFact
    If SemanticExpressionSizeQuerySource(Fact, QueryFact) = 0 Then
        FailureText = "element-count size-query source is unavailable": Return 0
    End If
    Dim As SemanticSizeQuery Query
    If SemanticExpressionGetSizeQuery(QueryFact, Query) = 0 Then Return 0
    If QueryFact.StatementRow = 0 OrElse QueryFact.StatementRow <> Fact.StatementRow Then
        FailureText = "element-count query ownership is unavailable": Return 0
    End If
    If (Query.InputDtype And &H1FF) <> PointeeDtype OrElse _
       EnumCanonicalSymbolId(Query.InputSubtype) <> PointeeSubtype Then Return 0
    If Query.Kind = "len" AndAlso (Query.InputDtype And &H1E0) = 0 Then
        ' LEN of strings is a character count and may call a user-defined UDT
        ' operator. Only its compiler-folded, non-string storage-size cases
        ' are equivalent to SIZEOF for this policy.
        Select Case Query.InputDtype And 31
        Case 4, 7, 17, 18, 28: Return 0
        End Select
    End If
    If Query.Result.ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONST OrElse _
       Schema20Choice(Query.Result.ValueKind, "|signed|unsigned|") = 0 Then Return 0
    If ValLng(Query.Result.ValueText) <= 1 Then Return 0
    Return 1
End Function

Private Function ElementCountCandidate(ByRef Fact As SemanticExpressionFact, _
    ByRef CountFact As SemanticExpressionFact, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact PointerFact
    Dim As String IdentityText = LTrim(Str(Fact.Identity))
    Dim As LongInt IndexRow = Schema27Find("K", "expression", IdentityText, "pointer-index-operand")
    If IndexRow > 0 Then
        If SemanticExpressionRead(Schema27Number(IndexRow, 4), PointerFact) = 0 OrElse _
           SemanticExpressionRead(ExpressionReceiptNumber(IdentityText, "pointer-index-index"), CountFact) = 0 Then
            FailureText = "element-count original index is unavailable": Return 0
        End If
    Else
        If Fact.OperatorRow = 0 OrElse Schema27Value(Fact.OperatorRow, 2) <> "binary" OrElse _
           Schema27Value(Fact.RowIndex, 11) <> "builtin" OrElse Fact.PointerDepth = 0 Then Return 0
        Dim As SemanticExpressionOperation Operation
        If SemanticExpressionGetOperation(Fact, Operation) = 0 Then
            FailureText = "element-count original pointer operation is unavailable": Return 0
        End If
        Select Case Operation.OperatorText
        Case "add", "subtract"
        Case Else: Return 0
        End Select
        If Operation.OriginalLeft.PointerDepth > 0 AndAlso Operation.OriginalRight.PointerDepth = 0 Then
            PointerFact = Operation.OriginalLeft: CountFact = Operation.OriginalRight
        ElseIf Operation.OperatorText = "add" AndAlso Operation.OriginalRight.PointerDepth > 0 AndAlso _
            Operation.OriginalLeft.PointerDepth = 0 Then
            PointerFact = Operation.OriginalRight: CountFact = Operation.OriginalLeft
        Else
            Return 0
        End If
    End If
    If ElementCountPointer(PointerFact) = 0 OrElse SemanticExpressionIsInteger(CountFact) = 0 Then Return 0
    If Fact.StatementRow = 0 OrElse PointerFact.StatementRow <> Fact.StatementRow OrElse _
       CountFact.StatementRow <> Fact.StatementRow Then
        FailureText = "element-count operand ownership is unavailable": Return 0
    End If
    ' Qualifiers do not change stride. Keep the exact nominal base type and
    ' pointer depth; equally sized LONG and INTEGER are distinct type choices.
    Dim As LongInt PointeeDtype = (PointerFact.Dtype And &H1FF) - &H20
    Dim As LongInt PointeeSubtype = EnumCanonicalSymbolId(PointerFact.SubtypeId)
    Return (ElementCountExponent(CountFact, PointeeDtype, PointeeSubtype, WorkLeft, FailureText) > 0)
End Function

' -------------------------------------------------------------------------
' Bounded transaction and source-verified publication
' -------------------------------------------------------------------------

' Parser operations are emitted inside-out. A count written to the left of a
' nested pointer expression can therefore be discovered after the inner count.
' Iterative merging restores physical source order without recursive sorting.
Private Function ElementCountSort(Pending() As FormalSpanFinding, ByVal CountValue As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    If CountValue < 2 Then Return -1
    Dim As FormalSpanFinding Sorted()
    ReDim Sorted(0 To CountValue - 1)
    Dim As LongInt MergeWidth = 1
    Do While MergeWidth < CountValue
        Dim As LongInt StartSlot
        Do While StartSlot < CountValue
            Dim As LongInt MiddleSlot = StartSlot + MergeWidth, EndSlot = MiddleSlot + MergeWidth
            If MiddleSlot > CountValue Then MiddleSlot = CountValue
            If EndSlot > CountValue Then EndSlot = CountValue
            Dim As LongInt LeftSlot = StartSlot, RightSlot = MiddleSlot
            For OutputSlot As LongInt = StartSlot To EndSlot - 1
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                Dim As Integer TakeLeft = (RightSlot >= EndSlot)
                If LeftSlot < MiddleSlot AndAlso RightSlot < EndSlot Then
                    If Pending(LeftSlot).Path <> Pending(RightSlot).Path Then
                        TakeLeft = (Pending(LeftSlot).Path < Pending(RightSlot).Path)
                    ElseIf Pending(LeftSlot).LineNumber <> Pending(RightSlot).LineNumber Then
                        TakeLeft = (Pending(LeftSlot).LineNumber < Pending(RightSlot).LineNumber)
                    Else
                        TakeLeft = (Pending(LeftSlot).ColumnNumber <= Pending(RightSlot).ColumnNumber)
                    End If
                End If
                If TakeLeft Then
                    Sorted(OutputSlot) = Pending(LeftSlot): LeftSlot += 1
                Else
                    Sorted(OutputSlot) = Pending(RightSlot): RightSlot += 1
                End If
            Next OutputSlot
            StartSlot = EndSlot
        Loop
        For Slot As LongInt = 0 To CountValue - 1
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Pending(Slot) = Sorted(Slot)
        Next Slot
        MergeWidth *= 2
    Loop
    Return -1
End Function

Sub RunElementCountChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 Then Exit Sub
    Dim As String RuleId = "FBL-PTR-053"
    If RuleIsEnabled(RuleId, "ptr") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: element counts require complete compiler facts for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 7) = {"size-query-inputs", "parsed-pointer-indexes", "pointer-index-lvalues", _
        "parsed-expression-origins", "parsed-macro-expressions", "macro-reference-origins", _
        "parsed-expression-input-coverage", "parsed-iif-input-counts"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: element counts require " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt MaxExpressionId, RowIndex = Schema27First("E"), WorkLeft = ELEMENT_COUNT_WORK_LIMIT
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Number(RowIndex, 1) > MaxExpressionId Then MaxExpressionId = Schema27Number(RowIndex, 1)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Pending capacity is capped at the finding limit. The second equally
    ' sized allowance owns the merge buffer during final source ordering.
    Dim As LongInt StorageBytes = (MaxExpressionId + 1) * (SizeOf(UByte) + SizeOf(LongInt)) + _
        (Schema27RowCount + 1) * SizeOf(LongInt) + _
        (2 * CLngInt(ELEMENT_COUNT_FINDING_LIMIT) + 1) * SizeOf(FormalSpanFinding)
    If WorkLeft < 0 OrElse StorageBytes > ELEMENT_COUNT_STORAGE_LIMIT Then
        RecordAnalysisFailure "fb-linter: element-count scratch budget exceeded for " + RootPath: Exit Sub
    End If
    Dim As UByte Unevaluated()
    Dim As LongInt OriginHeads(), NextOrigins()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    Dim As FormalSpanFinding Pending()
    Dim As LongInt PendingCount
    Dim As String FailureText
    ReDim Pending(0 To 31)
    RowIndex = Schema27First("E")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt ExpressionId = Schema27Number(RowIndex, 1)
        If Unevaluated(ExpressionId) = 0 Then
            Dim As SemanticExpressionFact Fact, CountFact
            If SemanticExpressionRead(ExpressionId, Fact) = 0 Then
                FailureText = "element-count typed expression is unavailable": Exit Do
            End If
            If ElementCountCandidate(Fact, CountFact, WorkLeft, FailureText) Then
                ' A written indexed assignment can have partial whole-statement
                ' EX coverage while its independent pointer-index input group
                ' is complete. Positive unit evidence uses that exact group or
                ' the accepted binary EX, and does not infer absent operations.
                Dim As SemanticExpressionOrigin Origin
                If SemanticExpressionGetOrigin(CountFact, Origin, WorkLeft) = 0 Then
                    FailureText = "element-count physical origin is unavailable": Exit Do
                End If
                If Origin.Generated = 0 Then
                    If PendingCount >= ELEMENT_COUNT_FINDING_LIMIT Then FailureText = "element-count finding limit exceeded": Exit Do
                    If PendingCount > UBound(Pending) Then
                        Dim As LongInt LastSlot = (UBound(Pending) + 1) * 2 - 1
                        If LastSlot >= ELEMENT_COUNT_FINDING_LIMIT Then LastSlot = ELEMENT_COUNT_FINDING_LIMIT - 1
                        ReDim Preserve Pending(0 To LastSlot)
                    End If
                    Dim As AssignmentStorage Storage
                    Storage.LocationRow = Origin.LocationRow
                    If SelfAssignmentSite(Storage, Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit Do
                    PendingCount += 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) = 0 AndAlso ElementCountSort(Pending(), PendingCount, WorkLeft) = 0 Then _
        FailureText = "element-count source ordering budget exceeded"
    If WorkLeft < 0 Then FailureText = "element-count work budget exceeded"
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "This typed-pointer offset uses a matching byte size as an element count. Pointer arithmetic and indexing already multiply by the element size; review the units or convert bytes to elements. No automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: element-count publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "ptr"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_element_count.bi
