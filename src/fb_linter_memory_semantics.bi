' Project: fb-linter
' File: fb_linter_memory_semantics.bi
' Purpose: Provide compiler-bound heap runtime and local pointer queries.
' Responsibilities: Runtime identity, storage unwrapping, argument modes and reporting.
' This file intentionally does NOT perform path-sensitive ownership analysis.
'
' Allocate/Callocate and Deallocate are compiler runtime procedures. Their
' canonical origin and ABI alias distinguish them from same-named user calls.
' The heap-lifetime module consumes these shared queries and owns control-flow
' state, release pairing and conservative ownership barriers.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_MEMORY_SEMANTICS_BI
#Define FB_LINTER_MEMORY_SEMANTICS_BI

' The accepted node ceiling is one million. Keep the original sixteen visits
' per possible node while retaining all individual path and storage limits.
Const MEMORY_SEMANTIC_WORK_LIMIT As LongInt = 16 * FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES
Const MEMORY_SEMANTIC_DEPTH_LIMIT As Integer = 128

' Phase membership is immutable for one validated schema index. Keep the
' node-to-phase projection once so whole-model rules do not rebuild NP and PH
' keys for every node they inspect.
Dim Shared MemorySemanticPhaseRows() As Long
Dim Shared As LongInt MemorySemanticPhaseCacheNonce
Dim Shared As LongInt MemorySemanticPhaseCacheNodeCount = -1

' -------------------------------------------------------------------------
' Exact runtime and storage identities
' -------------------------------------------------------------------------

Function MemorySemanticCall(ByVal NodeId As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> 9 OrElse .CallKind <> "runtime" Then Return 0
        Dim As LongInt ProcedureId = .SymbolId
        If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
        With ContractSymbols(ProcedureId)
            If .OriginText <> "runtime" Then Return 0
            If .NameText = "ALLOCATE" AndAlso .AliasText = "malloc" Then Return 1
            If .NameText = "CALLOCATE" AndAlso .AliasText = "calloc" Then Return 1
            If .NameText = "DEALLOCATE" AndAlso .AliasText = "free" Then Return 2
        End With
    End With
    Return 0
End Function

Function MemorySemanticUnwrap(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer Depth
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
            WorkLeft = -1
            Return 0
        End If
        ' Only a built-in conversion preserves the pointer value here. An
        ' address, field, index or dereference is a different storage claim.
        If ContractNodes(NodeId).ClassId <> 5 Then Return NodeId
        NodeId = ContractNodes(NodeId).LeftId
    Loop
    Return 0
End Function

Function MemorySemanticVariable(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse .ByteOffset <> 0 Then Return 0
        Dim As LongInt SymbolId = .SymbolId
        If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
        With ContractSymbols(SymbolId)
            If .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
               (.DataTypeId And &H1E0) = 0 OrElse (.Attributes And CONTRACT_SYMBOL_ATTRIB_REF) Then Return 0
        End With
        Return SymbolId
    End With
End Function

Function MemorySemanticPhase(ByVal NodeId As LongInt) As LongInt
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    If Schema27IndexLoaded <> 0 AndAlso Schema27IndexNonce > 0 Then
        Dim As LongInt NodeCount = UBound(ContractNodes)
        If MemorySemanticPhaseCacheNonce <> Schema27IndexNonce OrElse _
           MemorySemanticPhaseCacheNodeCount <> NodeCount Then
            Erase MemorySemanticPhaseRows
            ReDim MemorySemanticPhaseRows(0 To NodeCount)
            Dim As Long NPRow = Schema27First("NP")
            Do While NPRow > 0
                Dim As LongInt PhaseNode = Schema27Number(NPRow, 1)
                If PhaseNode > 0 AndAlso PhaseNode <= NodeCount Then
                    MemorySemanticPhaseRows(PhaseNode) = _
                        Schema27Find("PH", Schema27Value(NPRow, 2))
                End If
                NPRow = Schema27Rows(NPRow).NextTag
            Loop
            MemorySemanticPhaseCacheNonce = Schema27IndexNonce
            MemorySemanticPhaseCacheNodeCount = NodeCount
        End If
        Return MemorySemanticPhaseRows(NodeId)
    End If
    Return Schema27Find("PH", Schema27Value(Schema27Find("NP", LTrim(Str(NodeId))), 2))
End Function

Function MemorySemanticByValue(ByVal ArgumentId As LongInt, ByVal CallId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    If ArgumentId < 1 OrElse CallId < 1 OrElse CallId > UBound(ContractNodes) Then Return 0
    If ContractNodes(ArgumentId).ArgumentMode = "byval" Then Return -1
    If ContractNodes(ArgumentId).ArgumentMode <> "default" Then Return 0
    Dim As LongInt ProcedureId = ContractNodes(CallId).SymbolId
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt ParameterIndex = ContractSymbols(ProcedureId).FirstParameter - 1
    Dim As LongInt VisitedCount
    Do While ParameterIndex >= 0 AndAlso ParameterIndex < ContractParameterCount
        WorkLeft -= 1: VisitedCount += 1
        If WorkLeft < 0 OrElse VisitedCount > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then
            WorkLeft = -1
            Return 0
        End If
        With ContractParameters(ParameterIndex)
            If .SymbolId = ContractNodes(ArgumentId).SymbolId Then Return (.ModeText = "byval")
            ParameterIndex = .NextParameter - 1
        End With
    Loop
    Return 0
End Function

Sub MemorySemanticReport(ByRef RootPath As String, ByVal NodeId As LongInt, _
    ByRef RuleId As String, ByRef MessageText As String, ByRef CategoryText As String = "memory")
    If RuleIsEnabled(RuleId, CategoryText) = 0 Then Exit Sub
    Dim As LongInt StatementRow = Schema27Find("ST", _
        Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
    Dim As String SitePath
    Dim As Integer SiteLine, SiteColumn
    EmptyBodyReportSite RootPath, StatementRow, SitePath, SiteLine, SiteColumn
    If SiteLine > 0 Then ConstantReportAt SitePath, SiteLine, SiteColumn, RuleId, MessageText, CategoryText
End Sub

#EndIf
' end of fb_linter_memory_semantics.bi
