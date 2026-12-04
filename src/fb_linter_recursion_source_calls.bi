' Project: fb-linter semantic policy
' File: fb_linter_recursion_source_calls.bi
' Purpose: Collect explicit direct and static-virtual source calls for recursion analysis.
' Responsibilities: Validate procedure definitions, call shapes, binding sites and atomic publication.
' This file intentionally does NOT contain macro-only, implicit-construction or cross-root edges.

' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_RECURSION_SOURCE_CALLS_BI
#Define FB_LINTER_RECURSION_SOURCE_CALLS_BI

#Include Once "fb_linter_recursion_graph.bi"

Const FBLINT_RECURSION_RULE As String = "FBL-CF-013"
Const FBLINT_RECURSION_EXAMPLE_LIMIT As LongInt = 16

' -------------------------------------------------------------------------
' Model identities and reporting sites
' -------------------------------------------------------------------------

Private Function FblintRecursionModuleRow(ByVal ModuleOrdinal As LongInt) As LongInt
    Dim As LongInt RowIndex = Schema27First("M")
    Do While RowIndex > 0
        If Schema27Rows(RowIndex).ModuleOrdinal = ModuleOrdinal Then Return RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return 0
End Function

Private Function FblintRecursionModuleKey(ByVal ModuleOrdinal As LongInt) As String
    Dim As LongInt ModuleRow = FblintRecursionModuleRow(ModuleOrdinal)
    If ModuleRow = 0 Then Return ""
    Return ComparablePath(Schema27Value(ModuleRow, 1))
End Function

Private Function FblintRecursionProcedureColumn(ByVal ProcedureId As LongInt, _
    ByRef SourcePath As String, ByVal StartLine As LongInt, ByRef FailureText As String) As LongInt
    Dim As LongInt DeclarationSlot = ContractSymbols(ProcedureId).FirstDeclaration
    Dim As LongInt ResultColumn = -1, MatchingCount = 0, VisitedCount = 0
    Do While DeclarationSlot > 0
        VisitedCount += 1
        If VisitedCount > ContractDeclarationCount OrElse DeclarationSlot - 1 >= ContractDeclarationCount Then
            FailureText = "recursion procedure declaration chain is invalid"
            Return -1
        End If
        With ContractDeclarations(DeclarationSlot - 1)
            If .LineNumber = StartLine AndAlso ComparablePath(.SourcePath) = ComparablePath(SourcePath) Then
                MatchingCount += 1
                ResultColumn = .StartColumn
            End If
            DeclarationSlot = .NextDeclaration
        End With
    Loop
    If MatchingCount > 1 Then FailureText = "recursion procedure definition has ambiguous declaration ranges": Return -1
    If ResultColumn < 0 Then ResultColumn = 0
    Return ResultColumn
End Function

Private Function FblintRecursionCallSite(ByVal BindingId As LongInt, ByVal ModuleOrdinal As LongInt, _
    ByRef SitePath As String, ByRef SiteLine As LongInt, ByRef SiteColumn As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As String BindingText = LTrim(Str(BindingId))
    Dim As LongInt LocationRow = Schema27Find("LOC", "binding", BindingText, "range")
    If LocationRow = 0 OrElse Schema27Rows(LocationRow).ModuleOrdinal <> ModuleOrdinal Then
        FailureText = "recursion source-call range is unavailable"
        Return 0
    End If
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    If SourceRow = 0 OrElse FileRow = 0 OrElse _
       Schema27Rows(SourceRow).ModuleOrdinal <> ModuleOrdinal Then
        FailureText = "recursion source-call file identity is unavailable"
        Return 0
    End If
    SitePath = Schema27Value(FileRow, 2)
    If Len(SitePath) = 0 Then FailureText = "recursion source-call path is empty": Return 0
    If Schema27Value(LocationRow, 11) <> "mapped" Then
        SiteLine = 0
        SiteColumn = 0
        Return -1
    End If
    SiteLine = Schema27Number(LocationRow, 5)
    SiteColumn = Schema27Number(LocationRow, 6)
    If SiteLine < 1 OrElse SiteLine > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       SiteColumn < 0 OrElse SiteColumn >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "recursion source-call reporting range is invalid"
        Return 0
    End If
    Return -1
End Function

Private Function FblintRecursionRangeContains(ByVal OuterStartLine As LongInt, _
    ByVal OuterStartColumn As LongInt, ByVal OuterEndLine As LongInt, _
    ByVal OuterEndColumn As LongInt, ByVal InnerStartLine As LongInt, _
    ByVal InnerStartColumn As LongInt, ByVal InnerEndLine As LongInt, _
    ByVal InnerEndColumn As LongInt) As Integer
    If OuterStartLine < 1 OrElse OuterEndLine < OuterStartLine OrElse _
       InnerStartLine < 1 OrElse InnerEndLine < InnerStartLine OrElse _
       OuterStartColumn < 0 OrElse OuterEndColumn < 0 OrElse _
       InnerStartColumn < 0 OrElse InnerEndColumn < 0 Then Return 0
    If InnerStartLine < OuterStartLine OrElse InnerEndLine > OuterEndLine Then Return 0
    If InnerStartLine = OuterStartLine AndAlso InnerStartColumn < OuterStartColumn Then Return 0
    If InnerEndLine = OuterEndLine AndAlso InnerEndColumn > OuterEndColumn Then Return 0
    Return -1
End Function

' A procedure name can be a value, for example the operand of @ or ProcPtr.
' Such a reference deliberately has no source-call relation. Require an
' original non-call expression for the same symbol, statement and source span
' before exempting it from the call-binding closure check.
Private Function FblintRecursionProcedureValueReference(ByVal BindingOrdinal As LongInt, _
    ByVal BindingRow As LongInt, ByVal TargetId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As String BindingText = LTrim(Str(BindingOrdinal))
    Dim As LongInt OwnerRow = Schema27Find("OWN", "binding", BindingText)
    Dim As LongInt StatementId = Schema27Number(OwnerRow, 3)
    If OwnerRow = 0 OrElse StatementId < 1 Then
        FailureText = "recursion procedure reference ownership is unavailable"
        Return 0
    End If
    Dim As String BindingPath = Schema27Value(BindingRow, 4)
    If Len(BindingPath) = 0 Then
        FailureText = "recursion procedure reference path is unavailable"
        Return 0
    End If

    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then
            FailureText = "recursion procedure-value traversal budget exceeded"
            Return 0
        End If
        If Schema27Rows(RowIndex).ModuleOrdinal = Schema27Rows(BindingRow).ModuleOrdinal AndAlso _
           Schema27Number(RowIndex, 8) <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then
            Dim As LongInt ExpressionTarget = Schema27Number(RowIndex, 13)
            If ExpressionTarget > 0 AndAlso ExpressionTarget <= UBound(ContractSymbols) Then _
                ExpressionTarget = ContractSymbols(ExpressionTarget).CanonicalId
            If ExpressionTarget = TargetId AndAlso _
               Schema27Number(Schema27Find("OWN", "expression", Schema27Value(RowIndex, 1)), 3) = StatementId AndAlso _
               ComparablePath(Schema27Value(RowIndex, 3)) = ComparablePath(BindingPath) AndAlso _
               FblintRecursionRangeContains(Schema27Number(RowIndex, 4), Schema27Number(RowIndex, 5), _
                   Schema27Number(RowIndex, 6), Schema27Number(RowIndex, 7), _
                   Schema27Number(BindingRow, 5), Schema27Number(BindingRow, 6), _
                   Schema27Number(BindingRow, 7), Schema27Number(BindingRow, 8)) Then Return -1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return 0
End Function

' -------------------------------------------------------------------------
' Explicit source-call collection
' -------------------------------------------------------------------------

Private Sub FblintResetRecursionInputs(Nodes() As FblintRecursionGraphNode, _
    ByRef NodeCount As LongInt, Edges() As FblintRecursionGraphEdge, ByRef EdgeCount As LongInt)
    Erase Nodes
    Erase Edges
    NodeCount = 0
    EdgeCount = 0
End Sub

Function FblintCollectExplicitRecursionCalls(ByRef RootPath As String, _
    Nodes() As FblintRecursionGraphNode, ByRef NodeCount As LongInt, _
    Edges() As FblintRecursionGraphEdge, ByRef EdgeCount As LongInt, _
    ByRef FailureText As String) As Integer
    FblintResetRecursionInputs Nodes(), NodeCount, Edges(), EdgeCount
    FailureText = ""
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "recursion analysis requires a complete current compiler model"
        Return 0
    End If

    Dim As LongInt ModuleRow = Schema27First("M")
    Do While ModuleRow > 0
        Dim As String ModuleText = LTrim(Str(Schema27Rows(ModuleRow).ModuleOrdinal))
        If Schema27Value(Schema27Find("CAP", ModuleText, "symbol-identities"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "lowered-ast"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "source-call-bindings"), 3) <> "available" OrElse _
           ExpressionReceiptCapability(Schema27Rows(ModuleRow).ModuleOrdinal, "procedure-linkage") = 0 Then
            FailureText = "recursion source-call capabilities are unavailable"
            Return 0
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop

    Dim As LongInt ProcedureSlots(Any), BindingIds(Any), BindingUseCounts(Any)
    ReDim ProcedureSlots(0 To UBound(ContractSymbols))
    ReDim BindingIds(0 To UBound(ContractNodes))
    ReDim BindingUseCounts(0 To Schema27Count("B"))
    If Schema27Count("P") > 0 Then ReDim Nodes(1 To Schema27Count("P"))
    Dim As LongInt WorkLeft = CLngInt(Schema27RowCount) * 12 + 4096

    Dim As LongInt RowIndex = Schema27First("P")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "recursion procedure traversal budget exceeded": Exit Do
        Dim As LongInt ProcedureId = Schema27Number(RowIndex, 1)
        If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then
            FailureText = "recursion procedure identity is unavailable": Exit Do
        End If
        ProcedureId = ContractSymbols(ProcedureId).CanonicalId
        If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then
            FailureText = "recursion canonical procedure identity is unavailable": Exit Do
        End If
        If ContractSymbols(ProcedureId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
            FailureText = "recursion procedure definition does not name a procedure": Exit Do
        End If
        If ContractSymbols(ProcedureId).OriginText <> "source" Then
            RowIndex = Schema27Rows(RowIndex).NextTag
            Continue Do
        End If
        With ContractSymbols(ProcedureId)
            If Len(.BodySourcePath) = 0 OrElse .BodyStartLine < 1 Then
                FailureText = "recursion procedure definition disagrees with canonical symbol facts": Exit Do
            End If
            If ComparablePath(Schema27Value(RowIndex, 8)) <> ComparablePath(.BodySourcePath) OrElse _
               Schema27Number(RowIndex, 6) <> .BodyStartLine Then
                FailureText = "recursion procedure definition range is inconsistent": Exit Do
            End If
            If ProcedureSlots(ProcedureId) <> 0 Then
                FailureText = "recursion model repeats a canonical procedure definition": Exit Do
            End If
            Dim As String ModuleKey = FblintRecursionModuleKey(Schema27Rows(RowIndex).ModuleOrdinal)
            If Len(ModuleKey) = 0 Then FailureText = "recursion procedure module identity is unavailable": Exit Do
            NodeCount += 1
            ProcedureSlots(ProcedureId) = NodeCount
            Nodes(NodeCount).ProcedureId = ProcedureId
            Nodes(NodeCount).LinkageKey = ModuleKey + Chr(30) + LTrim(Str(ProcedureId))
            Nodes(NodeCount).RootKey = ModuleKey
            Nodes(NodeCount).DisplayName = .NameText
            If Len(Nodes(NodeCount).DisplayName) = 0 AndAlso .ProcedureKind = "operator" Then _
                Nodes(NodeCount).DisplayName = "Operator " + .OperatorText
            If Len(Nodes(NodeCount).DisplayName) = 0 Then _
                Nodes(NodeCount).DisplayName = "procedure " + LTrim(Str(ProcedureId))
            Nodes(NodeCount).DefinitionPath = .BodySourcePath
            Nodes(NodeCount).DefinitionLine = .BodyStartLine
            Nodes(NodeCount).DefinitionColumn = FblintRecursionProcedureColumn( _
                ProcedureId, .BodySourcePath, .BodyStartLine, FailureText)
            If Len(FailureText) Then Exit Do
        End With
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then FblintResetRecursionInputs Nodes(), NodeCount, Edges(), EdgeCount: Return 0
    If NodeCount = 0 Then Return -1
    ReDim Preserve Nodes(1 To NodeCount)

    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "recursion call-binding traversal budget exceeded": Exit Do
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "binding" AndAlso _
           Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt NodeRow = Schema27Subject("node", Schema27Value(RowIndex, 2))
            If NodeRow = 0 Then FailureText = "recursion source-call node is unavailable": Exit Do
            Dim As LongInt BindingOrdinal
            If FblintParseSemanticInteger(Schema27Value(RowIndex, 4), BindingOrdinal) = 0 OrElse _
               BindingOrdinal < 1 OrElse BindingOrdinal > UBound(BindingUseCounts) Then
                FailureText = "recursion source-binding ordinal is invalid": Exit Do
            End If
            BindingUseCounts(BindingOrdinal) += 1
            If Schema27Number(NodeRow, 4) = 9 Then
                Dim As LongInt NodeId = Schema27Number(NodeRow, 1)
                Dim As String CallKind = Schema27Value(Schema27Find( _
                    "K", "node", Schema27Value(NodeRow, 1), "call-kind"), 4)
                If CallKind = "direct" OrElse CallKind = "virtual" Then
                    Dim As LongInt BindingRow = Schema27Subject("binding", Schema27Value(RowIndex, 4))
                    If NodeId < 1 OrElse NodeId > UBound(BindingIds) OrElse BindingRow = 0 OrElse _
                       BindingIds(NodeId) <> 0 Then
                        FailureText = "recursion source-call binding is repeated or invalid": Exit Do
                    End If
                    BindingIds(NodeId) = BindingOrdinal
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then FblintResetRecursionInputs Nodes(), NodeCount, Edges(), EdgeCount: Return 0

    Dim As LongInt BindingOrdinal = 0
    RowIndex = Schema27First("B")
    Do While RowIndex > 0
        BindingOrdinal += 1
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "recursion binding-closure budget exceeded": Exit Do
        If Schema27Value(RowIndex, 2) = "reference" Then
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 1)
            If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then
                FailureText = "recursion binding target is unavailable": Exit Do
            End If
            SymbolId = ContractSymbols(SymbolId).CanonicalId
            If SymbolId > 0 AndAlso SymbolId <= UBound(ContractSymbols) AndAlso _
               ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
               BindingUseCounts(BindingOrdinal) <> 1 Then
                If BindingUseCounts(BindingOrdinal) > 1 OrElse _
                   FblintRecursionProcedureValueReference(BindingOrdinal, RowIndex, SymbolId, _
                       WorkLeft, FailureText) = 0 Then
                    If Len(FailureText) = 0 Then _
                        FailureText = "recursion procedure reference lacks one complete source-binding relation"
                    Exit Do
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If BindingOrdinal <> Schema27Count("B") AndAlso Len(FailureText) = 0 Then _
        FailureText = "recursion binding closure is incomplete"
    If Len(FailureText) Then FblintResetRecursionInputs Nodes(), NodeCount, Edges(), EdgeCount: Return 0

    If Schema27Count("N") > 0 Then ReDim Edges(1 To Schema27Count("N"))
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "recursion call traversal budget exceeded": Exit Do
        If Schema27Number(RowIndex, 4) <> 9 Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        Dim As LongInt NodeId = Schema27Number(RowIndex, 1)
        If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then _
            FailureText = "recursion call identity is unavailable": Exit Do
        Dim As String CallKind = ContractNodes(NodeId).CallKind
        If CallKind <> "direct" AndAlso CallKind <> "virtual" Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        If BindingIds(NodeId) = 0 Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do

        Dim As LongInt TargetId
        If CallKind = "direct" Then
            If ContractNodes(NodeId).LeftId <> 0 OrElse ContractNodes(NodeId).StaticTargetId <> 0 Then
                FailureText = "recursion direct call has a target expression or static target": Exit Do
            End If
            TargetId = ContractNodes(NodeId).SymbolId
        Else
            If ContractNodes(NodeId).LeftId = 0 OrElse ContractNodes(NodeId).StaticTargetId = 0 Then
                FailureText = "recursion virtual call lacks its target expression or static target": Exit Do
            End If
            TargetId = ContractNodes(NodeId).StaticTargetId
        End If
        Dim As LongInt CallerId = ContractNodes(NodeId).OwnerId
        If CallerId > 0 AndAlso CallerId <= UBound(ContractSymbols) Then CallerId = ContractSymbols(CallerId).CanonicalId
        If TargetId > 0 AndAlso TargetId <= UBound(ContractSymbols) Then TargetId = ContractSymbols(TargetId).CanonicalId
        If CallerId < 1 OrElse CallerId > UBound(ProcedureSlots) OrElse _
           TargetId < 1 OrElse TargetId > UBound(ProcedureSlots) Then
            FailureText = "recursion source call has an invalid canonical endpoint": Exit Do
        End If
        If ProcedureSlots(CallerId) = 0 OrElse ProcedureSlots(TargetId) = 0 Then
            RowIndex = Schema27Rows(RowIndex).NextTag
            Continue Do
        End If

        EdgeCount += 1
        With Edges(EdgeCount)
            .Caller = ProcedureSlots(CallerId)
            .Callee = ProcedureSlots(TargetId)
            If FblintRecursionCallSite(BindingIds(NodeId), Schema27Rows(RowIndex).ModuleOrdinal, _
               .SitePath, .SiteLine, .SiteColumn, FailureText) = 0 Then Exit Do
            .RootKey = FblintRecursionModuleKey(Schema27Rows(RowIndex).ModuleOrdinal)
            .Occurrence = NodeId
            If Len(.RootKey) = 0 Then FailureText = "recursion call module identity is unavailable": Exit Do
        End With
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then FblintResetRecursionInputs Nodes(), NodeCount, Edges(), EdgeCount: Return 0
    If EdgeCount > 0 Then ReDim Preserve Edges(1 To EdgeCount) Else Erase Edges
    Return -1
End Function

' -------------------------------------------------------------------------
' Diagnostic publication
' -------------------------------------------------------------------------

Private Function FblintRecursionExample(ByRef Analysis As FblintRecursionAnalysis, _
    ByVal ComponentIndex As LongInt) As String
    Dim As String ResultText
    Dim As LongInt Count = Analysis.Components(ComponentIndex).WitnessCount
    If Count > FBLINT_RECURSION_EXAMPLE_LIMIT Then Count = FBLINT_RECURSION_EXAMPLE_LIMIT
    For Offset As LongInt = 0 To Count - 1
        Dim As LongInt EdgeIndex = Analysis.WitnessEdges( _
            Analysis.Components(ComponentIndex).FirstWitness + Offset)
        If Offset = 0 Then ResultText = Analysis.Nodes(Analysis.Edges(EdgeIndex).Caller).DisplayName
        ResultText += " -> " + Analysis.Nodes(Analysis.Edges(EdgeIndex).Callee).DisplayName
    Next Offset
    If Analysis.Components(ComponentIndex).WitnessCount > Count Then ResultText += " -> ..."
    Return ResultText
End Function

Sub RunRecursionSourceCallChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(FBLINT_RECURSION_RULE, "control-flow") = 0 Then Exit Sub
    Dim As FblintRecursionGraphNode Nodes()
    Dim As FblintRecursionGraphEdge Edges()
    Dim As LongInt NodeCount, EdgeCount
    Dim As String FailureText
    If FblintCollectExplicitRecursionCalls(RootPath, Nodes(), NodeCount, Edges(), EdgeCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As FblintRecursionAnalysis Analysis
    Dim As LongInt WorkBudget = (NodeCount + EdgeCount + 1) * 64 + 4096
    If FblintAnalyzeRecursionGraph(Nodes(), NodeCount, Edges(), EdgeCount, _
       WorkBudget, Analysis, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    For ComponentIndex As LongInt = 1 To Analysis.ComponentCount
        If Analysis.Components(ComponentIndex).Cyclic = 0 Then Continue For
        Dim As String ExampleText = FblintRecursionExample(Analysis, ComponentIndex)
        For MemberOffset As LongInt = 0 To Analysis.Components(ComponentIndex).MemberCount - 1
            Dim As LongInt NodeIndex = Analysis.Members( _
                Analysis.Components(ComponentIndex).FirstMember + MemberOffset)
            With Analysis.Nodes(NodeIndex)
                ' #Line can give a definition a logical diagnostic path which differs from
                ' the physical module selected as the semantic root. Module ownership is
                ' therefore the stable publication boundary; DefinitionPath remains the
                ' user-facing location reported by the compiler.
                If .RootKey <> ComparablePath(RootPath) Then Continue For
                Dim As String MessageText = "Procedure '" + .DisplayName + _
                    "' is within a recursive call chain. Example: " + ExampleText
                AddFinding .DefinitionPath, CInt(.DefinitionLine), CInt(.DefinitionColumn + 1), _
                    FBLINT_RECURSION_RULE, SEVERITY_WARNING, "control-flow", MessageText
            End With
        Next MemberOffset
    Next ComponentIndex
End Sub

#Endif

' end of fb_linter_recursion_source_calls.bi
