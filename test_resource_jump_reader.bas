' Project: fb-linter regression tests
' File: test_resource_jump_reader.bas
' Purpose: Exercise resource-jump failure gates using the production consumer.
' Responsibilities: Native models, ownership domains and atomic publication.
' This file intentionally does NOT provide rule adapters. The build helper
' appends this entry to fb_linter.bas before its command-line entry point.

Dim As String ResourceModelPath = Command(1), ResourceMode = Command(2), ResourceRoot = Command(3)
Dim As String ResourceLatestTypes()
Dim As LongInt ResourceCanonicalIds(), ResourceRow, ResourceTarget
Dim As Integer ResourceExpected = 2, ResourceFailure
InitializeOptions
Options.SemanticAnalysis = -1: Options.RequireSemantic = -1
SelectedRules(0) = "FBL-CF-003": SelectedRuleCount = 1
FblintSemanticAuthoritative = -1
FblintSemanticCompilerVersion = FBLINT_SEMANTIC_AST_CODES_VERSION
FblintSemanticSchemaVersion = FBLINT_SEMANTIC_SCHEMA_V27
If FblintValidateSchema27Metadata(ResourceModelPath, ResourceLatestTypes(), ResourceCanonicalIds()) = 0 Then End 2
If CaptureSemanticContracts(ResourceModelPath, ResourceLatestTypes(), ResourceCanonicalIds(), "27") = 0 Then End 2

Select Case ResourceMode
Case "disabled": Options.SemanticAnalysis = 0: ResourceExpected = 0
Case "unavailable": Schema27FactsComplete = 0: ResourceFailure = -1
Case "contract-unavailable": ContractFactsComplete = 0: ResourceFailure = -1
Case "source-revision": ResourceFailure = -1
Case "statement-budget"
    Schema27TagCounts(Schema27Tag("ST")) = CONTROL_SYMBOL_STATEMENT_LIMIT + 1
    ResourceFailure = -1
Case "operation-budget"
    Schema27TagCounts(Schema27Tag("SOP")) = CONTROL_SYMBOL_STATEMENT_LIMIT + 1
    ResourceFailure = -1
Case "node-budget"
    Schema27TagCounts(Schema27Tag("N")) = CONTROL_FLOW_NODE_LIMIT + 1
    ResourceFailure = -1
Case "edge-budget"
    Schema27TagCounts(Schema27Tag("CE")) = CONTROL_FLOW_NODE_LIMIT * 4 + 1
    ResourceFailure = -1
Case "state-budget"
    Schema27TagCounts(Schema27Tag("CE")) = FILE_OWNERSHIP_STATE_LIMIT \ 4 + 1
    ResourceFailure = -1
Case "missing-control", "missing-ast", "missing-arguments", "missing-exits"
    Dim As String ResourceFeature
    Select Case ResourceMode
    Case "missing-control": ResourceFeature = "statement-control-operations"
    Case "missing-ast": ResourceFeature = "lowered-ast"
    Case "missing-arguments": ResourceFeature = "selected-call-argument-inputs"
    Case "missing-exits": ResourceFeature = "procedure-exit-labels"
    End Select
    ResourceTarget = Schema27Find("CAP", "1", ResourceFeature)
    If ResourceTarget = 0 Then End 1
    Schema27Rows(ResourceTarget).KeyText = "fixture-missing-capability"
    ResourceFailure = -1
Case "missing-operation"
    ResourceTarget = Schema27First("SOP")
    ResourceRow = 0
    Do While ResourceTarget > 0 AndAlso Schema27Value(ResourceTarget, 2) <> "goto"
        ResourceRow = ResourceTarget
        ResourceTarget = Schema27Rows(ResourceTarget).NextTag
    Loop
    If ResourceTarget = 0 Then Print "Resource-jump fixture has no GOTO operation": End 1
    If ResourceRow = 0 Then
        Schema27TagHeads(Schema27Tag("SOP")) = Schema27Rows(ResourceTarget).NextTag
    Else
        Schema27Rows(ResourceRow).NextTag = Schema27Rows(ResourceTarget).NextTag
    End If
    ResourceFailure = -1
Case "missing-jump-owner", "missing-jump-target"
    ResourceRow = Schema27First("N")
    Do While ResourceRow > 0
        If Schema27Property(Schema27Value(ResourceRow, 1), "kind") = "branch" Then
            If ResourceMode = "missing-jump-owner" Then
                ResourceTarget = Schema27Find("OWN", "node", Schema27Value(ResourceRow, 1))
                If ResourceTarget = 0 Then End 1
                Schema27Rows(ResourceTarget).KeyText = "fixture-missing-owner"
            Else
                Dim As String ResourcePhase = Schema27Value(Schema27Find("NP", Schema27Value(ResourceRow, 1)), 2)
                ResourceTarget = Schema27First("CE")
                Do While ResourceTarget > 0
                    If Schema27Value(ResourceTarget, 1) = ResourcePhase AndAlso Schema27Value(ResourceTarget, 4) = "label" Then Exit Do
                    ResourceTarget = Schema27Rows(ResourceTarget).NextTag
                Loop
                If ResourceTarget = 0 Then End 1
                ResourceTarget = Schema27Find("T", Schema27Value(ResourceTarget, 5))
                If ResourceTarget = 0 Then End 1
                Schema27Rows(ResourceTarget).KeyText = "fixture-missing-target"
            End If
            Exit Do
        End If
        ResourceRow = Schema27Rows(ResourceRow).NextTag
    Loop
    If ResourceRow = 0 Then End 1
    ResourceFailure = -1
Case "raw-depth-budget"
    ' File ownership has already collected its potential finding when the
    ' raw domain reaches this intentionally incomplete parent relationship.
    For ResourceRow = 1 To UBound(ContractNodes)
        If ContractNodes(ResourceRow).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
            Dim As LongInt ResourceOwner = ContractNodes(ResourceRow).SymbolId
            If ResourceOwner > 0 AndAlso ContractSymbols(ResourceOwner).NameText = "BUFFERVALUE" Then
                ContractNodes(ResourceRow).ParentId = ResourceRow
                Exit For
            End If
        End If
    Next ResourceRow
    If ResourceRow > UBound(ContractNodes) Then End 1
    ResourceFailure = -1
End Select

RunResourceJumpChecks ResourceRoot
If ResourceFailure Then
    If OperationalErrorCount = 0 OrElse FindingCount <> 0 Then
        Print "Resource-jump unexpected publication: "; ResourceMode; " failures="; OperationalErrorCount; " findings="; FindingCount
        End 1
    End If
Else
    If OperationalErrorCount <> 0 OrElse FindingCount <> ResourceExpected Then
        Print "Resource-jump unexpected result: "; ResourceMode; " failures="; OperationalErrorCount; " findings="; FindingCount
        End 1
    End If
    If ResourceMode = "repeat" Then
        ' The production finding sink deduplicates a repeated accepted pass.
        RunResourceJumpChecks ResourceRoot
        If OperationalErrorCount <> 0 OrElse FindingCount <> ResourceExpected Then End 1
    End If
End If
Print "Resource-jump "; ResourceMode; " passed; findings="; FindingCount
End 0
' end of test_resource_jump_reader.bas
