' Project: fb-linter
' File: fb_linter_string_allocation_rules.bi
' Purpose: Review narrow string allocations that reserve only a character count.
' Responsibilities: Selected CALLOCATE calls, destination types and original LEN.
' This file intentionally does NOT infer capacities from names or earlier writes.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_STRING_ALLOCATION_RULES_BI
#Define FB_LINTER_STRING_ALLOCATION_RULES_BI

' -------------------------------------------------------------------------
' Original count expressions
' -------------------------------------------------------------------------

' Only grouping and exact arithmetic identities preserve the count. Finding
' a LEN contributor inside LEN(text) + 1 would incorrectly reject capacity
' reserved for the terminator. Arrays and pointer-size LEN queries are also
' different units, even when their spelling looks like a string length.
Private Function StringAllocationLengthCount(ByVal ExpressionRow As LongInt, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    ExpressionRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    If ExpressionRow = 0 Then Return 0
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    If Schema27Value(Schema27Find("K", "expression", IdentityText, "size-query-kind"), 4) = "len" Then
        Dim As LongInt DataTypeId = Schema27Number(Schema27Find("K", "expression", IdentityText, "size-query-dtype"), 4)
        If Schema27Value(Schema27Find("K", "expression", IdentityText, "size-query-input"), 4) <> "expression" Then Return 0
        If (DataTypeId And &H1E0) <> 0 Then Return 0
        Select Case DataTypeId And &H1F
        Case 4, 7, 17, 18, 26: Return -1
        End Select
        Return 0
    End If
    Dim As LongInt OperandRow = Schema27Find("EX", IdentityText)
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
    If Schema27Value(OperandRow, 2) = "group" Then _
        Return StringAllocationLengthCount(LeftRow, OriginHeads(), NextOrigins(), WorkLeft, Depth + 1)
    If Schema27Value(OperandRow, 2) <> "binary" Then Return 0
    Select Case Schema27Value(OperandRow, 3)
    Case "add"
        If NumericPolicyZero(LeftRow) Then Return StringAllocationLengthCount(RightRow, OriginHeads(), NextOrigins(), WorkLeft, Depth + 1)
        If NumericPolicyZero(RightRow) Then Return StringAllocationLengthCount(LeftRow, OriginHeads(), NextOrigins(), WorkLeft, Depth + 1)
    Case "subtract"
        If NumericPolicyZero(RightRow) Then Return StringAllocationLengthCount(LeftRow, OriginHeads(), NextOrigins(), WorkLeft, Depth + 1)
    End Select
    Return 0
End Function

' -------------------------------------------------------------------------
' Complete executable allocation observations
' -------------------------------------------------------------------------

Sub RunStringAllocationChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-STR-002", "str") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "size-query-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-call-argument-inputs"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: original allocation count inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    Dim As LongInt MaxExpressionId
    Dim As LongInt OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated(), Pending()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    Erase Unevaluated
    ReDim Pending(0 To UBound(ContractNodes))
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then Continue For
        Dim As LongInt TargetId = ContractNodes(NodeId).LeftId
        Dim As LongInt CallId = MemorySemanticUnwrap(ContractNodes(NodeId).RightId, WorkLeft)
        If TargetId < 1 OrElse CallId < 1 Then Continue For
        ' &H20 is one pointer level; 4 is the compiler's narrow character type.
        ' Const qualification does not change a destination's storage width.
        If (ContractNodes(TargetId).DataTypeId And &H1FF) <> &H24 Then Continue For
        If MemorySemanticCall(CallId) <> 1 Then Continue For
        If ContractSymbols(ContractNodes(CallId).SymbolId).NameText <> "CALLOCATE" Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As LongInt ItemId = MemorySemanticUnwrap(MemorySizeArgument(CallId, 1, WorkLeft), WorkLeft)
        Dim As ULongInt ItemBytes
        Dim As Integer ItemNegative
        If MemorySizeInteger(ItemId, ItemBytes, ItemNegative) = 0 OrElse ItemNegative OrElse ItemBytes <> 1 Then Continue For
        Dim As LongInt ExpressionRow = MemorySemanticArgumentExpression(CallId, 0, WorkLeft)
        If StringAllocationLengthCount(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft) Then Pending(NodeId) = 1
    Next NodeId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: string allocation traversal budget exhausted for " + RootPath
        Exit Sub
    End If
    For NodeId As LongInt = 1 To UBound(Pending)
        If Pending(NodeId) Then MemorySemanticReport RootPath, NodeId, "FBL-STR-002", _
            "native ZString Ptr allocation reserves a string Len count without extra terminator space.", "str"
    Next NodeId
End Sub

#EndIf
' end of fb_linter_string_allocation_rules.bi
