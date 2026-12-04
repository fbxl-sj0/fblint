' Project: fb-linter container representation policy
' File: fb_linter_sizeof_container.bi
' Purpose: Distinguish native string descriptor bytes from content length.
' Responsibilities: Original size queries, ratio exclusions and atomic sites.
' This file intentionally does NOT infer custom containers or rewrite queries.
#Ifndef FB_LINTER_SIZEOF_CONTAINER_BI
#Define FB_LINTER_SIZEOF_CONTAINER_BI

Const SIZEOF_CONTAINER_WORK_LIMIT As LongInt = 64000000
Const SIZEOF_CONTAINER_SITE_LIMIT As LongInt = 100000
' Native FB_DATATYPE entries from symbols/symb.bi, including Unicode storage.
Const SIZEOF_CONTAINER_STRING As Integer = 17
Const SIZEOF_CONTAINER_USTRING As Integer = 26

' -------------------------------------------------------------------------
' Original query identity, before constant folding and implicit conversions
' -------------------------------------------------------------------------

' A size-query edge supplies the exact pre-folding query. Ordinary expression
' predecessors must preserve type and value before they can stand for it.
' Explicit casts are followed only for the upstream size-ratio exclusion.
Private Function SizeofContainerQuery(ByVal ExpressionRow As LongInt, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse ExpressionRow = 0 Then Return 0
        Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
        If Schema27Find("K", "expression", IdentityText, "size-query-kind") Then Return ExpressionRow
        Dim As LongInt OperationRow = Schema27Find("EX", IdentityText)
        If OperationRow Then
            If Schema20Choice(Schema27Value(OperationRow, 2), "|group|cast|") = 0 Then Return 0
            ExpressionRow = Schema27Find("E", Schema27Value(OperationRow, 4))
        Else
            Dim As SemanticExpressionFact Fact, Source
            If SemanticExpressionRead(Schema27Number(ExpressionRow, 1), Fact) = 0 Then Return 0
            If SemanticExpressionSizeQuerySource(Fact, Source) = 0 Then Return 0
            If Source.Identity > 0 Then
                ExpressionRow = Schema27Find("E", LTrim(Str(Source.Identity)))
            Else
                Dim As LongInt PreviousRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
                If PreviousRow = ExpressionRow Then Return 0
                ExpressionRow = PreviousRow
            End If
        End If
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function SizeofContainerExpression(ByVal ExpressionRow As LongInt) As Integer
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    Return ExpressionRow > 0 AndAlso _
        ExpressionReceiptProperty(IdentityText, "size-query-kind") = "sizeof" AndAlso _
        ExpressionReceiptProperty(IdentityText, "size-query-input") <> "type"
End Function

' -------------------------------------------------------------------------
' Validate the complete context before publishing any warning
' -------------------------------------------------------------------------

Sub RunSizeofContainerChecks(ByRef RootPath As String)
    Const RuleId As String = "FBL-STR-030"
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled(RuleId, "str") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 Then Exit Sub
    Dim As String Capabilities(0 To 3) = {"size-query-inputs", "typed-source-expressions", _
        "parsed-expression-origins", "parsed-expression-input-coverage"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Capabilities)
            If ExpressionReceiptCapability(ModuleOrdinal, Capabilities(Slot)) = 0 Then
                If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                    RecordAnalysisFailure "fb-linter: complete container size inputs are unavailable for " + RootPath
                Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = SIZEOF_CONTAINER_WORK_LIMIT, MaxExpressionId
    Dim As LongInt OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated(), Excluded()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim Excluded(0 To Schema27RowCount)
    Dim As String FailureText
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 2) = "binary" AndAlso _
           Schema20Choice(Schema27Value(RowIndex, 3), "|divide|integer-divide|modulo|") Then
            Dim As LongInt LeftRow = SizeofContainerQuery(Schema27Find("E", Schema27Value(RowIndex, 4)), _
                OriginHeads(), NextOrigins(), WorkLeft)
            Dim As LongInt RightRow = SizeofContainerQuery(Schema27Find("E", Schema27Value(RowIndex, 5)), _
                OriginHeads(), NextOrigins(), WorkLeft)
            If SizeofContainerExpression(LeftRow) AndAlso RightRow > 0 Then Excluded(RightRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "size-query-kind" Then
            Dim As String IdentityText = Schema27Value(RowIndex, 2)
            Dim As LongInt ExpressionRow = Schema27Find("E", IdentityText)
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "expression", IdentityText), 3))
            If ExpressionRow = 0 OrElse StatementRow = 0 OrElse Schema27ParsedExpressionInputs(StatementRow) = 0 OrElse _
               ExpressionReceiptSizeQuery(IdentityText, ExpressionRow) = 0 Then
                FailureText = "container size query coverage is incomplete": Exit Do
            End If
            Dim As SemanticExpressionFact Fact
            Dim As SemanticSizeQuery Query
            If SemanticExpressionRead(Schema27Number(ExpressionRow, 1), Fact) = 0 OrElse _
               SemanticExpressionGetSizeQuery(Fact, Query) = 0 Then
                FailureText = "container size query cannot be read": Exit Do
            End If
            If Query.HasOperand Then
                If Query.Operand.Dtype <> Query.InputDtype OrElse Query.Operand.SubtypeId <> Query.InputSubtype Then
                    FailureText = "container size operand type is inconsistent": Exit Do
                End If
            ElseIf Query.InputKind <> "type" Then
                FailureText = "container size expression operand is unavailable": Exit Do
            End If
            ' Native dynamic STRING is the language's length-bearing container.
            ' Fixed strings, zero-terminated buffers, pointers and custom UDTs
            ' have different representation contracts and are not guessed here.
            If Query.Kind = "sizeof" AndAlso Query.InputKind = "expression" AndAlso _
               ((Query.InputDtype And &H1FF) = SIZEOF_CONTAINER_STRING OrElse _
                (Query.InputDtype And &H1FF) = SIZEOF_CONTAINER_USTRING) AndAlso _
               Query.InputSubtype = 0 AndAlso Excluded(ExpressionRow) = 0 Then
                Dim As ULongInt ByteSize
                Dim As Integer NegativeSize
                Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(Schema27Rows(ExpressionRow).ModuleOrdinal)), LTrim(Str(Query.InputDtype And 31)))
                If NumericSemanticInteger(ExpressionRow, ByteSize, NegativeSize) = 0 OrElse NegativeSize OrElse _
                   ByteSize = 0 OrElse ByteSize <> CULngInt(Schema27Number(TypeRow, 4)) Then
                    FailureText = "container descriptor size disagrees with the target type": Exit Do
                End If
                If PendingCount >= SIZEOF_CONTAINER_SITE_LIMIT Then FailureText = "container size finding limit exceeded": Exit Do
                If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                Dim As AssignmentStorage Origin
                Origin.LocationRow = Schema27Find("LOC", "expression", IdentityText, "range")
                ' The query range is captured before SIZEOF drops its operand.
                Origin.MacroOriginRow = Schema27Find("MR", "expression", IdentityText, "range")
                If SelfAssignmentSite(Origin, Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit Do
                PendingCount += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "container size traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "SizeOf on this dynamic string returns descriptor bytes, not the content length; use Len for the length. " + _
        "Descriptor layout queries can be intentional; no automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: container size publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "str"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_sizeof_container.bi
