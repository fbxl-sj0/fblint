' Project: fb-linter
' File: fb_linter_binary_length_rules.bi
' Purpose: Review character counts supplied to native byte-count parameters.
' Responsibilities: Selected memory APIs, original LEN units and explicit scaling.
' This file intentionally does NOT infer units from names or evaluate user calls.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BINARY_LENGTH_RULES_BI
#Define FB_LINTER_BINARY_LENGTH_RULES_BI

' -------------------------------------------------------------------------
' Parsed length expressions and target character widths
' -------------------------------------------------------------------------

Function BinaryLengthReview(ByVal ExpressionRow As LongInt, ByVal Scale As ULongInt, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If Scale = 0 Then Return 0
    ExpressionRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    If ExpressionRow = 0 Then Return 0
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    Dim As LongInt QueryRow = Schema27Find("K", "expression", IdentityText, "size-query-kind")
    If QueryRow > 0 Then
        If Schema27Value(QueryRow, 4) <> "len" Then Return 0
        Dim As LongInt DataTypeId = Schema27Number(Schema27Find("K", "expression", IdentityText, "size-query-dtype"), 4) And &H1FF
        ' UString stores UTF-8 bytes but LEN counts Unicode scalars. No fixed
        ' multiplier converts a scalar count to its variable-width byte size.
        If DataTypeId = 26 Then Return 2
        If DataTypeId <> 7 Then Return 0
        Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(Schema27Rows(ExpressionRow).ModuleOrdinal)), "7")
        Dim As LongInt CharacterBytes = Schema27Number(TypeRow, 4)
        If CharacterBytes < 1 Then Return 0
        If Scale Mod CULngInt(CharacterBytes) <> 0 Then Return 1
        Return 0
    End If
    Dim As LongInt Operands = Schema27Find("EX", IdentityText)
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(Operands, 4))
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(Operands, 5))
    Select Case Schema27Value(Operands, 2)
    Case "group"
        Return BinaryLengthReview(LeftRow, Scale, OriginHeads(), NextOrigins(), WorkLeft, Depth + 1)
    Case "binary"
        Select Case Schema27Value(Operands, 3)
        Case "multiply"
            Dim As ULongInt Factor
            Dim As Integer NegativeValue
            If NumericSemanticInteger(RightRow, Factor, NegativeValue) AndAlso NegativeValue = 0 Then
                If Factor > 0 AndAlso Scale > &HFFFFFFFFFFFFFFFFull \ Factor Then Return 0
                Return BinaryLengthReview(LeftRow, Scale * Factor, OriginHeads(), NextOrigins(), WorkLeft, Depth + 1)
            End If
            If NumericSemanticInteger(LeftRow, Factor, NegativeValue) AndAlso NegativeValue = 0 Then
                If Factor > 0 AndAlso Scale > &HFFFFFFFFFFFFFFFFull \ Factor Then Return 0
                Return BinaryLengthReview(RightRow, Scale * Factor, OriginHeads(), NextOrigins(), WorkLeft, Depth + 1)
            End If
        End Select
        Dim As Integer Findings = BinaryLengthReview(LeftRow, Scale, OriginHeads(), NextOrigins(), WorkLeft, Depth + 1)
        Return Findings Or BinaryLengthReview(RightRow, Scale, OriginHeads(), NextOrigins(), WorkLeft, Depth + 1)
    End Select
    Return 0
End Function

' -------------------------------------------------------------------------
' Complete analysis before publishing diagnostics
' -------------------------------------------------------------------------

Sub RunBinaryLengthChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL429", "binary-layout") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "size-query-inputs"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: character-count inputs are unavailable for " + RootPath
            Exit Sub
        End If
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-call-argument-inputs"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: selected byte-count arguments are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    Dim As LongInt OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated(), Findings()
    Dim As LongInt MaxExpressionId
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    Erase Unevaluated
    ReDim Findings(0 To UBound(ContractNodes))
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If MemoryRawOperation(NodeId) = 0 Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As LongInt SizeId = MemorySemanticUnwrap(MemorySizeArgument(NodeId, 2, WorkLeft), WorkLeft)
        If SizeId < 1 Then Continue For
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        If MemorySizeInteger(SizeId, Magnitude, NegativeValue) AndAlso Magnitude = 0 Then Continue For
        ' The latest parsed result owns a complete operation tree. Query
        ' provenance alone is insufficient: a correctly scaled LEN remains
        ' a contributor to the multiplication's byte count.
        Dim As LongInt ParameterIndex = ContractParameterAt(ContractNodes(NodeId).SymbolId, 2)
        Dim As LongInt ArgumentId = ContractNodes(NodeId).RightId
        Do While ArgumentId > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            If ParameterIndex >= 0 AndAlso ContractNodes(ArgumentId).SymbolId = ContractParameters(ParameterIndex).SymbolId Then
                Dim As LongInt InputRow = Schema27Find("K", "node", LTrim(Str(ArgumentId)), "call-argument-expression")
                Findings(NodeId) = BinaryLengthReview(Schema27Find("E", Schema27Value(InputRow, 4)), 1, OriginHeads(), NextOrigins(), WorkLeft)
                Exit Do
            End If
            ArgumentId = ContractNodes(ArgumentId).RightId
        Loop
    Next NodeId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: character-count work budget exceeded for " + RootPath
        Exit Sub
    End If
    For NodeId As LongInt = 1 To UBound(Findings)
        If Findings(NodeId) And 2 Then
            MemorySemanticReport RootPath, NodeId, "FBL429", _
                "native memory byte count uses UString Len, which counts Unicode scalars rather than UTF-8 bytes.", "binary-layout"
        ElseIf Findings(NodeId) And 1 Then
            MemorySemanticReport RootPath, NodeId, "FBL429", _
                "native memory byte count uses a wide-character Len without its target character width.", "binary-layout"
        End If
    Next NodeId
End Sub

#EndIf
' end of fb_linter_binary_length_rules.bi
