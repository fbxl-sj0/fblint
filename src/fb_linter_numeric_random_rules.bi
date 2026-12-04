' Project: fb-linter
' File: fb_linter_numeric_random_rules.bi
' Purpose: Review compiler-selected random generation and seed arguments.
' Responsibilities: Runtime identities, literal seed origins and test policies.
' This file intentionally does NOT infer seeding from names or prove call order.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NUMERIC_RANDOM_RULES_BI
#Define FB_LINTER_NUMERIC_RANDOM_RULES_BI

Function NumericRandomCall(ByVal NodeId As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse .CallKind <> "runtime" Then Return 0
        Dim As LongInt ProcedureId = .SymbolId
        If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
        With ContractSymbols(ProcedureId)
            If .OriginText <> "runtime" Then Return 0
            Select Case .AliasText
            Case "fb_Rnd": Return 1
            Case "fb_Randomize": Return 2
            Case "fb_Timer": Return 3
            End Select
        End With
    End With
    Return 0
End Function

Function NumericRandomTimer(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If NumericRandomCall(NodeId) = 3 Then Return -1
    If NumericRandomTimer(ContractNodes(NodeId).LeftId, WorkLeft, Depth + 1) Then Return -1
    Return NumericRandomTimer(ContractNodes(NodeId).RightId, WorkLeft, Depth + 1)
End Function

Function NumericRandomSensitiveTarget(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As Integer Depth
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            Dim As LongInt TargetId = MemorySemanticUnwrap(ContractNodes(NodeId).LeftId, WorkLeft)
            Dim As LongInt SymbolId = ContractNodes(TargetId).SymbolId
            If SymbolId > 0 AndAlso SymbolId <= UBound(ContractSymbols) Then
                ' This is an explicit naming policy on a compiler-bound
                ' destination, not a proof of the value's security role.
                Dim As String NameText = ContractSymbols(SymbolId).NameText
                ' FB-LINTER: DISABLE-NEXT-LINE FBL-SEC-004 REASON: these are matcher labels, not user input
                Return (InStr(NameText, "PASSWORD") OrElse InStr(NameText, "SECRET") OrElse _
                    InStr(NameText, "TOKEN") OrElse InStr(NameText, "KEY"))
            End If
            Return 0
        End If
        NodeId = ContractNodes(NodeId).ParentId
    Loop
    Return 0
End Function

Sub NumericRandomExpressionIndex(NodeHeads() As LongInt, NextLinks() As LongInt, ByRef WorkLeft As LongInt)
    ReDim NodeHeads(0 To UBound(ContractNodes))
    ReDim NextLinks(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            If NodeId > 0 AndAlso NodeId <= UBound(NodeHeads) Then
                NextLinks(RowIndex) = NodeHeads(NodeId): NodeHeads(NodeId) = RowIndex
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

Function NumericRandomLiteralSeed(ByVal SeedId As LongInt, NodeHeads() As LongInt, NextLinks() As LongInt, _
    OriginHeads() As LongInt, ByRef WorkLeft As LongInt) As Integer
    If SeedId < 1 OrElse SeedId > UBound(NodeHeads) Then Return 0
    Dim As LongInt LinkRow = NodeHeads(SeedId)
    Do While LinkRow > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt LiteralRow = NumericLiteralOrigin(Schema27Find("E", Schema27Value(LinkRow, 4)), OriginHeads(), WorkLeft)
        If LiteralRow > 0 Then Return -1
        LinkRow = NextLinks(LinkRow)
    Loop
    Return 0
End Function

Function NumericRandomUnseededReport(ByRef RootPath As String, ByVal NodeId As LongInt, _
    ByRef RuleId As String, ByRef CategoryText As String) As Integer
    If RuleIsEnabled(RuleId, CategoryText) = 0 Then Return 0
    Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
    Dim As String SitePath
    Dim As Integer SiteLine, SiteColumn
    EmptyBodyReportSite RootPath, StatementRow, SitePath, SiteLine, SiteColumn
    If SiteLine < 1 OrElse FindingIsSuppressed(SitePath, SiteLine, RuleId) Then Return 0
    ConstantReportAt SitePath, SiteLine, SiteColumn, RuleId, _
        "compiler-selected Rnd has no observed Randomize call in this module; verify whether another module supplies seeding.", CategoryText
    Return -1
End Function

#Include Once "fb_linter_constant_seeds.bi"

Sub RunNumericRandomChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    If RuleIsEnabled("FBL403", "numeric") = 0 AndAlso RuleIsEnabled("FBL-NUM-011", "num") = 0 AndAlso _
       RuleIsEnabled("FBL-NUM-012", "num") = 0 AndAlso RuleIsEnabled("FBL-NUM-034", "num") = 0 AndAlso _
       RuleIsEnabled("FBL432", "numeric") = 0 Then Exit Sub
    If RuleIsEnabled("FBL-NUM-034", "num") Then RunConstantSeedChecks RootPath
    If RuleIsEnabled("FBL403", "numeric") = 0 AndAlso RuleIsEnabled("FBL-NUM-011", "num") = 0 AndAlso _
       RuleIsEnabled("FBL-NUM-012", "num") = 0 AndAlso RuleIsEnabled("FBL432", "numeric") = 0 Then Exit Sub
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins(), NodeHeads(), NextLinks()
    Dim As UByte Unevaluated(), Findings(), SeedCallObserved(), UnseededReported()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    NumericRandomExpressionIndex NodeHeads(), NextLinks(), WorkLeft
    ReDim Findings(0 To UBound(ContractNodes))
    ReDim SeedCallObserved(0 To Schema27Count("M"))
    ReDim UnseededReported(0 To Schema27Count("M"))
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As Integer CallKind = NumericRandomCall(NodeId)
        If CallKind <> 1 AndAlso CallKind <> 2 Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As LongInt ModuleOrdinal = Schema27Rows(PhaseRow).ModuleOrdinal
        If CallKind = 1 Then
            Findings(NodeId) Or= 8
            If NumericRandomSensitiveTarget(NodeId, WorkLeft) Then Findings(NodeId) Or= 4
            Continue For
        End If
        SeedCallObserved(ModuleOrdinal) = 1
        Dim As LongInt SeedId = MemorySizeArgument(NodeId, 0, WorkLeft)
        Dim As LongInt SeedValueId = MemorySemanticUnwrap(SeedId, WorkLeft)
        If SeedValueId = 0 Then Continue For
        ' fb_Randomize's -1.0 sentinel asks the runtime for Timer-based seeding.
        ' Its actual value matters: named -1 and the default are time based too.
        Dim As Integer TimeSeed = (ContractNodes(SeedValueId).ConstantKey = "float64-bits:0xBFF0000000000000")
        If TimeSeed = 0 Then TimeSeed = NumericRandomTimer(SeedId, WorkLeft)
        If TimeSeed AndAlso CompPathIsTestSource(RootPath) Then Findings(NodeId) Or= 1
    Next NodeId
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: random operation work budget exceeded for " + RootPath: Exit Sub
    For NodeId As LongInt = 1 To UBound(Findings)
        If Findings(NodeId) And 8 Then
            Dim As LongInt ModuleOrdinal = Schema27Rows(MemorySemanticPhase(NodeId)).ModuleOrdinal
            If SeedCallObserved(ModuleOrdinal) = 0 Then
                If (UnseededReported(ModuleOrdinal) And 1) = 0 Then
                    If NumericRandomUnseededReport(RootPath, NodeId, "FBL-NUM-011", "num") Then UnseededReported(ModuleOrdinal) Or= 1
                End If
                If (UnseededReported(ModuleOrdinal) And 2) = 0 Then
                    If NumericRandomUnseededReport(RootPath, NodeId, "FBL403", "numeric") Then UnseededReported(ModuleOrdinal) Or= 2
                End If
            End If
        End If
        If Findings(NodeId) And 1 Then MemorySemanticReport RootPath, NodeId, "FBL-NUM-012", "compiler-selected Randomize evaluates a time-based seed in test code; use an explicit stable seed for reproducibility.", "num"
        If Findings(NodeId) And 4 Then MemorySemanticReport RootPath, NodeId, "FBL432", "compiler-selected Rnd supplies a destination named for security data; review whether a cryptographic generator is required.", "numeric"
    Next NodeId
End Sub

#EndIf
' end of fb_linter_numeric_random_rules.bi
