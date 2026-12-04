' Project: fb-linter Core Foundation error policy
' File: fb_linter_cferror.bi
' Purpose: Check FreeBASIC procedures that expose CFErrorRef output values.
' Responsibilities:
'   - Identify the actual compiler-selected CFErrorRef typedef.
'   - Require an ordinary procedure with an error output to return a status.
'   - Follow nullable pointer flow to writes through CFErrorRef Ptr formals.
'   - Publish physical findings only after all model checks succeed.
' This file intentionally does NOT contain:
'   - Objective-C NSError behavior or general Core Foundation ownership rules.
'   - Guesses based on parameter names or unverified source spelling.
'   - Interprocedural pointer summaries or automatic signature changes.
' Targets: Native linter host; lint subjects require Darwin compiler facts.
' Module API: RunCFErrorChecks is the internal rule-dispatch entry point.

#Ifndef FB_LINTER_CFERROR_BI
#Define FB_LINTER_CFERROR_BI

#Include Once "fb_linter_pointer_flow_rules.bi"
#Include Once "fb_linter_variadic_policy.bi"

Const CFERROR_RULE_ID As String = "FBL-API-047"
Const CFERROR_CATEGORY As String = "api"
Const CFERROR_FINDING_LIMIT As LongInt = 4096
Const CFERROR_WORK_LIMIT As LongInt = 48 * FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES

Type CFErrorReturnFinding
    Site As FormalSpanFinding
End Type

' -------------------------------------------------------------------------
' Target, typedef and formal contracts
' -------------------------------------------------------------------------

Private Function CFErrorDarwinModel() As Integer
    If Schema27Count("M") < 1 Then Return 0
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(ModuleOrdinal)))
        Dim As String TargetText = LCase(Schema27Value(TargetRow, 2))
        If TargetRow = 0 OrElse Left(TargetText, 6) <> "darwin" Then Return 0
    Next ModuleOrdinal
    Return -1
End Function

Private Function CFErrorTypeShape(ByVal SymbolId As LongInt, _
    ByRef SubtypeId As LongInt, ByRef PointerDepth As LongInt) As Integer

    SubtypeId = 0: PointerDepth = 0
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", _
        LTrim(Str(SymbolId)), "value")
    If TypeRow = 0 OrElse Schema27Value(TypeRow, 4) <> "type" Then Return 0
    SubtypeId = Schema27Number(TypeRow, 5)
    PointerDepth = Schema27Number(TypeRow, 6)
    Return (SubtypeId > 0 AndAlso PointerDepth >= 0 AndAlso _
        PointerDepth <= SCHEMA27_NATIVE_POINTER_DEPTH_LIMIT)
End Function

Private Function CFErrorAlias(ByVal AliasId As LongInt, _
    ByRef AliasSubtype As LongInt, ByRef AliasDepth As LongInt) As Integer

    If AliasId < 1 OrElse AliasId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt SymbolRow = Schema27Find("T", LTrim(Str(AliasId)))
    If SymbolRow = 0 OrElse Schema27Value(SymbolRow, 3) <> "typedef" OrElse _
       UCase(Schema27Value(SymbolRow, 2)) <> "CFERRORREF" Then Return 0
    If CFErrorTypeShape(AliasId, AliasSubtype, AliasDepth) = 0 Then Return 0
    Return (AliasDepth = 1)
End Function

Private Function CFErrorFormalKind(ByVal ParameterId As LongInt, _
    ByVal AliasId As LongInt, ByVal AliasInputCount As Integer, _
    ByRef ModeText As String, ByRef FailureText As String) As Integer

    If AliasInputCount <> 1 Then Return 0
    Dim As LongInt AliasSubtype, AliasDepth
    If CFErrorAlias(AliasId, AliasSubtype, AliasDepth) = 0 Then Return 0
    Dim As LongInt ParameterSubtype, ParameterDepth
    If CFErrorTypeShape(ParameterId, ParameterSubtype, ParameterDepth) = 0 Then
        FailureText = "CFError formal type shape is unavailable": Return 0
    End If
    If ParameterSubtype <> AliasSubtype Then Return 0
    If ModeText = "byval" AndAlso ParameterDepth = AliasDepth + 1 Then Return 1
    If ModeText = "byref" AndAlso ParameterDepth = AliasDepth AndAlso _
       (ContractSymbols(ParameterId).DataTypeId And &H200) = 0 Then Return 2
    Return 0
End Function

' -------------------------------------------------------------------------
' Definitions, physical sites and nullable write sites
' -------------------------------------------------------------------------

Private Function CFErrorWriteDereference(ByVal NodeId As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_DEREF Then _
        Return 0
    Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
    Dim As Integer Depth
    Do While ParentId > 0 AndAlso ParentId <= UBound(ContractNodes) AndAlso _
        ContractNodes(ParentId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV
        Depth += 1
        If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then Return 0
        NodeId = ParentId
        ParentId = ContractNodes(ParentId).ParentId
    Loop
    If ParentId < 1 OrElse ParentId > UBound(ContractNodes) Then Return 0
    Return (ContractNodes(ParentId).ClassId = _
        FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso _
        ContractNodes(ParentId).LeftId = NodeId)
End Function

Private Function CFErrorIndexDefinitions(Definitions() As LongInt, _
    Origins() As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As LongInt RowIndex = Schema27First("DCL")
    Do While RowIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        If Schema27Value(RowIndex, 3) = "procedure-definition" Then
            Dim As LongInt ProcedureId = EnumCanonicalSymbolId( _
                Schema27Number(RowIndex, 2))
            If ProcedureId < 1 OrElse ProcedureId > UBound(Definitions) Then
                FailureText = "CFError definition identity is invalid": Return 0
            End If
            If Definitions(ProcedureId) <> 0 Then
                FailureText = "CFError procedure definition is repeated": Return 0
            End If
            Definitions(ProcedureId) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso _
           Left(Schema27Value(RowIndex, 4), 12) = "declaration-" Then
            Dim As LongInt ProcedureId = EnumCanonicalSymbolId( _
                Schema27Number(RowIndex, 2))
            If ProcedureId > 0 AndAlso ProcedureId <= UBound(Origins) AndAlso _
               ContractSymbols(ProcedureId).ClassId = _
                   FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then _
                Origins(ProcedureId) = Schema27Number(RowIndex, 3)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function CFErrorIndexAliases(AliasIds() As LongInt, _
    AliasCounts() As UByte, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso _
           Schema27Value(RowIndex, 3) = "symbol" AndAlso _
           Schema27Value(RowIndex, 5) = "type-alias-input" Then
            Dim As LongInt ParameterId = Schema27Number(RowIndex, 2)
            Dim As LongInt AliasId = Schema27Number(RowIndex, 4)
            If ParameterId < 1 OrElse ParameterId > UBound(AliasIds) OrElse _
               AliasId < 1 OrElse AliasId > UBound(ContractSymbols) Then
                FailureText = "CFError type-alias identity is invalid": Return 0
            End If
            If AliasCounts(ParameterId) = 255 Then
                FailureText = "CFError type-alias input count overflow": Return 0
            End If
            AliasCounts(ParameterId) += 1
            AliasIds(ParameterId) = AliasId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Complete analysis followed by atomic publication
' -------------------------------------------------------------------------

Sub RunCFErrorChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(CFERROR_RULE_ID, CFERROR_CATEGORY) = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse _
       CompilerConstructMetricsAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: CFError policy requires complete compiler facts for " + RootPath
        Exit Sub
    End If
    If CFErrorDarwinModel() = 0 Then Exit Sub

    Dim As String Capabilities(0 To 6) = {"formal-passing-modes", _
        "lowered-ast", "direct-source-writes", "parsed-pointer-dereferences", _
        "selected-type-alias-inputs", "type-alias-declaration-sites", _
        "type-declaration-spellings"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Capabilities)
            If ExpressionReceiptCapability(ModuleOrdinal, _
               Capabilities(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: CFError inputs are unavailable for " + RootPath
                Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal

    Dim As LongInt WorkLeft = CFERROR_WORK_LIMIT
    Dim As LongInt Bound = UBound(ContractSymbols)
    Dim As String FailureText
    Dim As LongInt AliasIds(), Definitions(), Origins(), CFVariables()
    Dim As UByte AliasCounts(), Procedures(), Candidate(), Observed(), Unstable()
    Dim As LongInt SymbolPhases()
    ReDim AliasIds(0 To Bound): ReDim AliasCounts(0 To Bound)
    ReDim Definitions(0 To Bound): ReDim Origins(0 To Bound)
    ReDim CFVariables(0 To Bound): ReDim Procedures(0 To Bound)
    ReDim Candidate(0 To Bound): ReDim Observed(0 To Bound): ReDim Unstable(0 To Bound)
    ReDim SymbolPhases(0 To Bound)
    If CFErrorIndexDefinitions(Definitions(), Origins(), WorkLeft, _
       FailureText) = 0 OrElse CFErrorIndexAliases(AliasIds(), AliasCounts(), _
       WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "CFError indexing budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    For ProcedureId As LongInt = 1 To Bound
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Exit For
        If ContractSymbols(ProcedureId).ClassId <> _
           FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           ContractSymbols(ProcedureId).OriginText <> "source" OrElse _
           ContractSymbols(ProcedureId).BodyStartLine < 1 Then Continue For
        Dim As LongInt ParameterIndex = ContractSymbols(ProcedureId).FirstParameter - 1
        Dim As LongInt Visits
        Do While ParameterIndex >= 0
            If SemanticFlowChargeWork(WorkLeft) = 0 Then Exit Do
            Visits += 1
            If ParameterIndex >= ContractParameterCount OrElse _
               Visits > ContractParameterCount Then
                FailureText = "CFError parameter ownership is missing or cyclic": Exit Do
            End If
            With ContractParameters(ParameterIndex)
                Dim As LongInt ParameterId = EnumCanonicalSymbolId(.SymbolId)
                If ParameterId < 1 OrElse ParameterId > Bound OrElse _
                   EnumCanonicalSymbolId(ContractSymbols(ParameterId).OwnerId) <> _
                       ProcedureId Then
                    FailureText = "CFError formal ownership is invalid": Exit Do
                End If
                Dim As Integer FormalKind = CFErrorFormalKind(ParameterId, _
                    AliasIds(ParameterId), AliasCounts(ParameterId), _
                    .ModeText, FailureText)
                If Len(FailureText) Then Exit Do
                If FormalKind > 0 Then
                    Procedures(ProcedureId) = 1
                    If FormalKind = 1 Then
                        Dim As LongInt VariableId = EnumCanonicalSymbolId(.VariableId)
                        If VariableId < 1 OrElse VariableId > Bound OrElse _
                           CFVariables(VariableId) <> 0 Then
                            FailureText = "CFError body pointer identity is invalid": Exit Do
                        End If
                        CFVariables(VariableId) = ProcedureId
                    End If
                End If
                ParameterIndex = .NextParameter - 1
            End With
        Loop
        If Len(FailureText) OrElse WorkLeft < 0 Then Exit For
    Next ProcedureId
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "CFError formal analysis budget exceeded"

    Dim As CompilerControlBlock Blocks()
    Dim As LongInt BlockCount
    Dim As LongInt Reachable()
    Dim As UByte UnknownPhases(), NoReturnProcedures()
    If Len(FailureText) = 0 Then
        If IndexCompilerControlFlow(Blocks(), BlockCount, WorkLeft, _
           FailureText) = 0 Then
            If Len(FailureText) = 0 Then FailureText = "CFError control flow is unavailable"
        Else
            PointerFlowConditionalBlocks Blocks(), BlockCount, WorkLeft
            If ApplyCompilerNoReturnCalls(Blocks(), BlockCount, Reachable(), _
               UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then _
                FailureText = "CFError no-return flow budget exceeded"
        End If
    End If

    Dim As LongInt Heads(), Tails(), NextEdges(), Queue()
    Dim As LongInt FirstBlocks(), NextBlocks()
    Dim As UByte Findings(), Incoming(), Queued()
    Dim As PointerFlowArithmeticContext Arithmetic
    If Len(FailureText) = 0 Then
        ReDim Heads(0 To UBound(ContractNodes))
        ReDim Tails(0 To UBound(ContractNodes))
        ReDim NextEdges(0 To Schema27RowCount)
        ReDim Findings(0 To UBound(ContractNodes))
        ReDim FirstBlocks(0 To Schema27RowCount)
        ReDim NextBlocks(0 To BlockCount)
        ReDim Incoming(0 To BlockCount)
        ReDim Queued(0 To BlockCount)
        ReDim Queue(0 To BlockCount)
        PointerFlowIndexExecution Blocks(), BlockCount, Heads(), Tails(), _
            NextEdges(), FirstBlocks(), NextBlocks(), WorkLeft
        PointerFlowIndexCandidates Candidate(), Unstable(), SymbolPhases(), _
            WorkLeft
        PointerFlowIndexObserved Observed(), Arithmetic, WorkLeft
        For SymbolId As LongInt = 1 To Bound
            If CFVariables(SymbolId) = 0 Then
                Candidate(SymbolId) = 0
                Observed(SymbolId) = 0
            End If
        Next SymbolId
        PointerFlowAnalyzeCandidates Candidate(), Observed(), Unstable(), SymbolPhases(), _
            UnknownPhases(), Blocks(), BlockCount, Heads(), NextEdges(), _
            Findings(), FirstBlocks(), NextBlocks(), Incoming(), Queued(), _
            Queue(), Arithmetic, WorkLeft
        If WorkLeft < 0 Then FailureText = "CFError pointer-flow budget exceeded"
    End If

    Dim As FormalSpanFinding ReturnSites(0 To CFERROR_FINDING_LIMIT - 1)
    Dim As LongInt ReturnCount, DereferenceCount
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then _
        DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, _
            ByteCount, WorkLeft, FailureText
    If Len(FailureText) = 0 Then
        For ProcedureId As LongInt = 1 To Bound
            If SemanticFlowChargeWork(WorkLeft) = 0 Then Exit For
            If Procedures(ProcedureId) = 0 OrElse _
               ContractSymbols(ProcedureId).ProcedureKind <> "sub" Then Continue For
            If Definitions(ProcedureId) = 0 AndAlso Origins(ProcedureId) = 0 Then
                FailureText = "CFError procedure definition site is unavailable": Exit For
            End If
            If ReturnCount >= CFERROR_FINDING_LIMIT Then
                FailureText = "CFError return finding limit exceeded": Exit For
            End If
            If VariadicDefinitionSite(Definitions(ProcedureId), _
               Origins(ProcedureId), ReturnCount, ReturnSites(), SourceBytes(), _
               VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
            ReturnCount += 1
        Next ProcedureId
    End If
    If Len(FailureText) = 0 Then
        For NodeId As LongInt = 1 To UBound(Findings)
            If SemanticFlowChargeWork(WorkLeft) = 0 Then Exit For
            If (Findings(NodeId) And 1) AndAlso _
               CFErrorWriteDereference(NodeId) Then
                DereferenceCount += 1
                If DereferenceCount > CFERROR_FINDING_LIMIT Then
                    FailureText = "CFError dereference finding limit exceeded": Exit For
                End If
            End If
        Next NodeId
    End If
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "CFError publication budget exceeded"
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    For FindingIndex As LongInt = 0 To ReturnCount - 1
        With ReturnSites(FindingIndex)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, _
                CFERROR_RULE_ID, _
                "Sub accepting a CFErrorRef output should return a status value indicating whether an error occurred.", _
                CFERROR_CATEGORY
        End With
    Next FindingIndex
    For NodeId As LongInt = 1 To UBound(Findings)
        If (Findings(NodeId) And 1) AndAlso _
           CFErrorWriteDereference(NodeId) Then _
            MemorySemanticReport RootPath, NodeId, CFERROR_RULE_ID, _
                "CFErrorRef output pointer may be null on this path; guard it before writing through it.", _
                CFERROR_CATEGORY
    Next NodeId
End Sub

#EndIf
' end of fb_linter_cferror.bi
