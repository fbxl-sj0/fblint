' Project: fb-linter procedure-use policies
' File: fb_linter_single_use.bi
' Purpose: Review internal procedures with one compiler-bound source use.
' Responsibilities: Canonical identities, complete references and original bodies.
' This file intentionally does NOT infer runtime call frequency, purity, reachability
' or whether moving a helper into its caller would improve the program.
#Ifndef FB_LINTER_SINGLE_USE_BI
#Define FB_LINTER_SINGLE_USE_BI
#Include Once "fb_linter_default_call_rules.bi"
#Include Once "fb_linter_semantic_abi_policy.bi"
#Include Once "fb_linter_semantic_native_calls.bi"

Const SINGLE_USE_WORK_LIMIT As LongInt = 32000000
Const SINGLE_USE_SITE_LIMIT As LongInt = 100000

Private Function SingleUseIdentity(ByVal SymbolId As LongInt, ByRef FailureText As String) As LongInt
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then
        FailureText = "single-use symbol identity is unavailable": Return 0
    End If
    Dim As LongInt CanonicalId = ContractSymbols(SymbolId).CanonicalId
    If CanonicalId < 1 OrElse CanonicalId > UBound(ContractSymbols) Then
        FailureText = "single-use canonical identity is unavailable": Return 0
    End If
    Return CanonicalId
End Function

Private Sub SingleUseCount(ByVal SymbolId As LongInt, Counts() As UByte, ByRef FailureText As String)
    SymbolId = SingleUseIdentity(SymbolId, FailureText)
    If SymbolId = 0 Then Exit Sub
    If ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Exit Sub
    ' Only zero, one and multiple are significant. Saturation bounds storage
    ' and avoids a counter overflow without discarding any use distinction.
    If Counts(SymbolId) < 2 Then Counts(SymbolId) += 1
End Sub

Private Function SingleUseInternal(ByVal SymbolId As LongInt) As Integer
    With ContractSymbols(SymbolId)
        If .OriginText <> "source" OrElse .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           (.ProcedureKind <> "sub" AndAlso .ProcedureKind <> "function") Then Return 0
        ' PRIVATE (0x40) is real internal linkage, not UDT VIS_PRIVATE
        ' (0x200000). The latter still permits separately compiled method
        ' definitions/callers and cannot establish a closed module use count.
        If (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PRIVATE) = 0 OrElse _
           (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXPORT Or &H20)) <> 0 Then Return 0
        If Len(.BodySourcePath) = 0 Then Return 0
    End With
    Return -1
End Function

Private Function SingleUseDefinitionSite(ByRef Header As ProcedureAbiInput, ByVal SymbolId As LongInt, _
    ByRef Site As FormalSpanFinding, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt DeclarationSlot = ContractSymbols(SymbolId).FirstDeclaration, Visits
    Do While DeclarationSlot > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse DeclarationSlot > ContractDeclarationCount OrElse Visits > ContractDeclarationCount Then
            FailureText = "single-use definition lookup exceeded its bound": Return 0
        End If
        With ContractDeclarations(DeclarationSlot - 1)
            If .StatementId = Schema27Number(Header.StatementRow, 1) Then
                Dim As LongInt LocationRow = Schema27Find("LOC", "binding", LTrim(Str(.BindingOrdinal)), "range")
                If LocationRow > 0 AndAlso Schema27Value(LocationRow, 4) = "1" Then
                    Dim As AssignmentStorage Origin
                    Origin.LocationRow = LocationRow
                    Return SelfAssignmentSite(Origin, Site, WorkLeft, FailureText)
                End If
            End If
            DeclarationSlot = .NextDeclaration
        End With
    Loop
    ' A generated definition can have a native macro origin instead of a
    ' physical declaration B. Retain that invocation, not its expanded text.
    Dim As AssignmentStorage Origin
    Origin.LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(Header.SourceId)), Schema27Value(Header.PropertyRow, 3))
    Origin.MacroOriginRow = Schema27Find("MR", "symbol", Schema27Value(Header.PropertyRow, 2), Schema27Value(Header.PropertyRow, 3))
    Return SelfAssignmentSite(Origin, Site, WorkLeft, FailureText)
End Function

Private Function SingleUseVerifyReferences(Counts() As UByte, Unknown() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then Return 0
    Dim As UByte Observed(), SeenExpressions()
    ReDim Observed(0 To UBound(Counts))
    ReDim SeenExpressions(0 To Schema27RowCount)
    For Slot As LongInt = 1 To Calls.NodeCount
        If SemanticValueSpendWork(WorkLeft, "single-use call verification budget exceeded", FailureText) = 0 Then Return 0
        Dim As LongInt NodeRow = Calls.Nodes(Slot).RowIndex
        If Schema27Number(NodeRow, 4) <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
        Dim As LongInt SymbolId = SingleUseIdentity(Schema27Number(NodeRow, 9), FailureText)
        If SymbolId = 0 Then Return 0
        If SingleUseInternal(SymbolId) = 0 Then Continue For
        If Calls.Nodes(Slot).SourceAmbiguous Then
            Unknown(SymbolId) = 1: Continue For
        End If
        ' Some lowered observations, including recursive calls, have no
        ' original expression mapping. They do not contradict the complete
        ' binding inventory, but cannot add to its independent lower bound.
        If Calls.Nodes(Slot).ExpressionId = 0 Then Continue For
        Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(Calls.Nodes(Slot).ExpressionId)))
        If ExpressionRow = 0 Then FailureText = "single-use call expression is missing": Return 0
        If SeenExpressions(ExpressionRow) = 0 Then
            SeenExpressions(ExpressionRow) = 1
            If Observed(SymbolId) < 2 Then Observed(SymbolId) += 1
        End If
    Next Slot
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "single-use address verification budget exceeded", FailureText) = 0 Then Return 0
        ' OFFSET class 23 retains an original procedure-address expression
        ' even when a comparison folds away both lowered OFFSET nodes.
        ' Grouping and conversion observations have EX operands and must not
        ' be counted as additional written occurrences of their child.
        If Schema27Number(RowIndex, 8) = 23 AndAlso SeenExpressions(RowIndex) = 0 Then
            Dim As SemanticExpressionFact Fact
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 Then
                FailureText = "single-use address expression is missing": Return 0
            End If
            If Fact.OperatorRow = 0 Then
                Dim As LongInt SymbolId = SingleUseIdentity(Fact.SymbolId, FailureText)
                If SymbolId = 0 Then Return 0
                If SingleUseInternal(SymbolId) Then
                    SeenExpressions(RowIndex) = 1
                    If Observed(SymbolId) < 2 Then Observed(SymbolId) += 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For SymbolId As LongInt = 1 To UBound(Counts)
        If Observed(SymbolId) > Counts(SymbolId) Then
            FailureText = "single-use reference inventory omits an original call or address": Return 0
        End If
    Next SymbolId
    Return -1
End Function

Sub RunSingleUseChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-DATA-010"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "data-flow") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: single-use policy requires complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "macro-reference-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "procedure-abi-policy-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "typed-source-expressions") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "lowered-ast") = 0 Then
            RecordAnalysisFailure "fb-linter: single-use reference/header coverage is unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        ' Inline assembly/backend text can name an internal symbol without a
        ' source B/MR occurrence. Such a module has no closed use inventory.
        If ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
           ContractSymbols(SymbolId).BodyHasOpaqueCode Then Exit Sub
    Next SymbolId
    Dim As String FailureText
    Dim As LongInt WorkLeft = SINGLE_USE_WORK_LIMIT, RowIndex = Schema27First("B")
    Dim As UByte Counts(), DefinitionSeen(), Unknown()
    ReDim Counts(0 To UBound(ContractSymbols)), DefinitionSeen(0 To UBound(ContractSymbols)), Unknown(0 To UBound(ContractSymbols))
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 2) = "reference" Then SingleUseCount Schema27Number(RowIndex, 1), Counts(), FailureText
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 10) = "reference-" Then _
            SingleUseCount Schema27Number(RowIndex, 2), Counts(), FailureText
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft >= 0 AndAlso Len(FailureText) = 0 Then
        If SingleUseVerifyReferences(Counts(), Unknown(), WorkLeft, FailureText) = 0 AndAlso Len(FailureText) = 0 Then _
            FailureText = "single-use reference observations disagree"
    End If
    Dim As AbiPolicyInput Policies()
    Dim As LongInt PolicyCount
    If WorkLeft >= 0 AndAlso Len(FailureText) = 0 Then
        If IndexAbiPolicyInputs(Policies(), PolicyCount) = 0 Then FailureText = "single-use definition coverage is incomplete"
    End If
    Dim As FormalSpanFinding Pending()
    Dim As LongInt Count
    ReDim Pending(0 To 31)
    For Slot As LongInt = 1 To PolicyCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        With Policies(Slot).Header
            If .RoleText <> "definition" Then Continue For
            Dim As LongInt SymbolId = SingleUseIdentity(Schema27Number(.SymbolRow, 1), FailureText)
            If SymbolId = 0 Then Exit For
            If DefinitionSeen(SymbolId) Then FailureText = "single-use definition identity is ambiguous": Exit For
            DefinitionSeen(SymbolId) = 1
            If Counts(SymbolId) <> 1 OrElse Unknown(SymbolId) OrElse SingleUseInternal(SymbolId) = 0 OrElse .HasLibrary OrElse .HasAlias Then Continue For
            If Count >= SINGLE_USE_SITE_LIMIT Then FailureText = "single-use site limit exceeded": Exit For
            If Count > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
            If SingleUseDefinitionSite(Policies(Slot).Header, SymbolId, Pending(Count), WorkLeft, FailureText) = 0 Then Exit For
            Count += 1
        End With
    Next Slot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "single-use traversal work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As String MessageText = "This internal procedure has one compiler-resolved source use in the analyzed translation unit. Keeping a named helper or callback boundary may be intentional. This is not a runtime invocation count; no automatic inlining."
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To Count - 1
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: single-use publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As Integer = 0 To Count - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText, "data-flow", SEVERITY_INFO
    Next Slot
End Sub

#EndIf
' end of fb_linter_single_use.bi
