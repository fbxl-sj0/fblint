''
'' Project: fb-linter global-initialization analysis
'' File: fb_linter_global_init_rules.bi
'' Purpose: Find global initializers that read storage with unordered initialization.
'' Responsibilities: Exact reads, definition order and original physical sites.
'' This file intentionally does NOT parse source expressions, infer hidden call
'' effects, guess aliases, or propose an automatic rewrite.
''

#Ifndef FB_LINTER_GLOBAL_INIT_RULES_BI
#Define FB_LINTER_GLOBAL_INIT_RULES_BI

Const GLOBAL_INIT_RULE_ID As String = "FBL-INIT-005"
Const GLOBAL_INIT_FINDING_LIMIT As LongInt = 4096
#Include Once "fb_linter_construction_inputs.bi"

Type GlobalInitFinding
    Site As FormalSpanFinding
    DependencyId As LongInt
End Type

Private Function GlobalInitCandidate(ByRef Observation As NativeConstructionObservation) As Integer
    With ContractSymbols(Observation.OwnerId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "source" OrElse .OwnerId < 1 Then Return 0
        Select Case .StorageText
        Case "static", "shared", "global"
        Case Else: Return 0
        End Select
        Select Case ContractSymbols(.OwnerId).ClassId
        Case 8, 10: Return -1
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_PROC
            Return (ContractSymbols(.OwnerId).OriginText = "compiler" AndAlso _
                (ContractSymbols(.OwnerId).StatusFlags And &H11000) <> 0 AndAlso _
                Schema27Number(Observation.StatementRow, 2) = 0 AndAlso _
                Schema27Number(Observation.StatementRow, 3) = 0)
        End Select
    End With
    Return 0
End Function

'' -------------------------------------------------------------------------
'' Compiler-owned declaration and binding indexes
'' -------------------------------------------------------------------------

Private Function GlobalInitVariable(ByVal RawId As LongInt) As LongInt
    Dim As LongInt SymbolId = NativeConstructionSymbol(RawId)
    If SymbolId < 1 OrElse ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
       ContractSymbols(SymbolId).OriginText <> "source" Then Return 0
    Dim As LongInt OwnerId = ContractSymbols(SymbolId).OwnerId
    If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Return 0
    Select Case ContractSymbols(OwnerId).ClassId
    Case 8, 10
    Case Else: Return 0
    End Select
    Select Case ContractSymbols(SymbolId).StorageText
    Case "external", "static", "shared", "global", "common"
        Return SymbolId
    End Select
    Return 0
End Function

Private Function GlobalInitMutable(ByVal SymbolId As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", LTrim(Str(SymbolId)), "value")
    If TypeRow < 1 Then
        FailureText = "global-initialization dependency lacks its native type"
        Return 0
    End If
    Return IIf(Schema27Number(TypeRow, 8) = 0, -1, 0)
End Function

Private Function GlobalInitIndexes(GroupKinds() As String, BindingRows() As LongInt, _
    BindingRoles() As String, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        Dim As String AccessText = Schema27Value( _
            Schema27Find("CAP", ModuleText, "source-access-roles"), 3)
        If Schema27Value(Schema27Find("CAP", ModuleText, _
           "declaration-typing-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, _
           "macro-reference-origins"), 3) <> "available" OrElse _
           Schema20Choice(AccessText, "|partial|available|") = 0 Then
            FailureText = "global-initialization declaration or read facts are unavailable"
            Return 0
        End If
    Next ModuleOrdinal

    ReDim GroupKinds(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "global-initialization group budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso _
           Left(KeyText, Len("declaration-type-group:")) = "declaration-type-group:" Then
            Dim As String Payload = Schema27Value(RowIndex, 4)
            If FblintTsvFieldCount(Payload) <> 2 Then _
                FailureText = "global-initialization declaration group is malformed": Return 0
            Dim As LongInt StatementId
            If AssignmentInputDecimal(FblintTsvField(Payload, 0), 1, StatementId) = 0 Then _
                FailureText = "global-initialization declaration statement is invalid": Return 0
            Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
            Dim As String KindText = LCase(FblintTsvField(Payload, 1))
            If StatementRow < 1 OrElse Schema27Rows(StatementRow).ModuleOrdinal <> _
               Schema27Rows(RowIndex).ModuleOrdinal OrElse Len(KindText) = 0 Then
                FailureText = "global-initialization declaration group has no statement"
                Return 0
            End If
            If Len(GroupKinds(StatementRow)) Then
                FailureText = "global-initialization declaration group is repeated"
                Return 0
            End If
            GroupKinds(StatementRow) = KindText
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    Dim As LongInt BindingCount = Schema27Count("B"), BindingId
    If BindingCount < 0 OrElse BindingCount > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES Then _
        FailureText = "global-initialization binding count is invalid": Return 0
    ReDim BindingRows(0 To BindingCount), BindingRoles(0 To BindingCount)
    RowIndex = Schema27First("B")
    Do While RowIndex > 0
        WorkLeft -= 1: BindingId += 1
        If WorkLeft < 0 OrElse BindingId > BindingCount Then _
            FailureText = "global-initialization binding index exceeded its bound": Return 0
        BindingRows(BindingId) = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If BindingId <> BindingCount Then _
        FailureText = "global-initialization binding inventory is incomplete": Return 0

    RowIndex = Schema27First("ACC")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "global-initialization access budget exceeded": Return 0
        BindingId = Schema27Number(RowIndex, 1)
        If BindingId < 1 OrElse BindingId > BindingCount OrElse _
           Len(Schema27Value(RowIndex, 2)) = 0 Then
            FailureText = "global-initialization access role is invalid"
            Return 0
        End If
        If Len(BindingRoles(BindingId)) = 0 Then
            BindingRoles(BindingId) = Schema27Value(RowIndex, 2)
        ElseIf BindingRoles(BindingId) <> Schema27Value(RowIndex, 2) Then
            FailureText = "global-initialization access role conflicts"
            Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function GlobalInitEarlierDefinition(ByVal SymbolId As LongInt, _
    ByRef Observation As NativeConstructionObservation, GroupKinds() As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt DeclarationLink = ContractSymbols(SymbolId).FirstDeclaration, Visits
    Dim As LongInt InitializerOrdinal = Schema27Number(Observation.StatementRow, 8)
    Do While DeclarationLink > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse Visits > ContractDeclarationCount Then _
            FailureText = "global-initialization declaration chain is invalid": Return 0
        Dim As LongInt DeclarationIndex = DeclarationLink - 1
        If DeclarationIndex < 0 OrElse DeclarationIndex >= ContractDeclarationCount OrElse _
           ContractDeclarations(DeclarationIndex).SymbolId <> SymbolId Then
            FailureText = "global-initialization declaration identity is invalid"
            Return 0
        End If
        Dim As LongInt StatementRow = Schema27Find("ST", _
            LTrim(Str(ContractDeclarations(DeclarationIndex).StatementId)))
        If StatementRow < 1 OrElse StatementRow > UBound(GroupKinds) OrElse _
           Len(GroupKinds(StatementRow)) = 0 Then
            FailureText = "global-initialization declaration kind is unavailable"
            Return 0
        End If
        If GroupKinds(StatementRow) <> "extern" AndAlso _
           Schema27Rows(StatementRow).ModuleOrdinal = Observation.ModuleOrdinal AndAlso _
           Schema27Number(StatementRow, 8) < InitializerOrdinal Then Return -1
        DeclarationLink = ContractDeclarations(DeclarationIndex).NextDeclaration
    Loop
    Return 0
End Function

'' -------------------------------------------------------------------------
'' Atomic cross-module initialization-order check
'' -------------------------------------------------------------------------

Sub RunGlobalInitializationChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(GLOBAL_INIT_RULE_ID, "init") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then _
        RecordAnalysisFailure "fb-linter: global-initialization native facts are unavailable for " + RootPath: Exit Sub

    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ObservationCount
    Dim As String FailureText, GroupKinds(), BindingRoles()
    Dim As NativeConstructionObservation Observations()
    Dim As LongInt BindingRows()
    ReDim Observations(0 To 31)
    If NativeConstructionRead(Observations(), ObservationCount, _
       WorkLeft, FailureText) = 0 OrElse _
       GlobalInitIndexes(GroupKinds(), BindingRows(), BindingRoles(), _
       WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, _
       ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As GlobalInitFinding Pending()
    Dim As UByte Selected(0 To UBound(ContractSymbols))
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For Slot As LongInt = 0 To ObservationCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "global-initialization site budget exceeded": Exit For
        With Observations(Slot)
            If GlobalInitCandidate(Observations(Slot)) = 0 OrElse _
               Selected(.OwnerId) Then Continue For
            If .StatementRow < 1 OrElse .StatementRow > UBound(GroupKinds) OrElse _
               Len(GroupKinds(.StatementRow)) = 0 Then
                FailureText = "global initializer lacks its declaration kind": Exit For
            End If
            If GroupKinds(.StatementRow) = "extern" Then _
                FailureText = "global initializer is attached to an external declaration": Exit For
            If .MacroId > 0 OrElse Schema27Number(.StatementRow, 10) <> 1 OrElse _
               Schema27Find("MR", "statement", Schema27Value(.StatementRow, 1), "start") > 0 Then Continue For

            Dim As LongInt DependencyId
            For BindingId As LongInt = 1 To UBound(BindingRows)
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "global-initialization read budget exceeded": Exit For
                Dim As LongInt BindingRow = BindingRows(BindingId)
                If Schema27Value(BindingRow, 2) <> "reference" OrElse _
                   Schema27Value(BindingRow, 3) <> "1" OrElse _
                   Schema27Value(Schema27Find("OWN", "binding", _
                   LTrim(Str(BindingId))), 3) <> Schema27Value(.StatementRow, 1) Then Continue For
                Dim As LongInt SymbolId = GlobalInitVariable(Schema27Number(BindingRow, 1))
                If SymbolId = 0 Then Continue For
                If Len(BindingRoles(BindingId)) = 0 Then _
                    FailureText = "global-initialization read role is incomplete": Exit For
                If BindingRoles(BindingId) <> "read" OrElse _
                   Schema27Find("MR", "binding", LTrim(Str(BindingId)), "name") > 0 Then Continue For
                If GlobalInitMutable(SymbolId, FailureText) = 0 Then
                    If Len(FailureText) Then Exit For
                    Continue For
                End If
                If GlobalInitEarlierDefinition(SymbolId, Observations(Slot), _
                   GroupKinds(), WorkLeft, FailureText) = 0 Then
                    If Len(FailureText) Then Exit For
                    DependencyId = SymbolId
                    Exit For
                End If
            Next BindingId
            If Len(FailureText) Then Exit For
            If DependencyId = 0 Then Continue For

            Dim As LongInt LocationRow = Schema27Find("LOC", "statement", _
                Schema27Value(.StatementRow, 1), "opening-token")
            Dim As String AnchorText
            If PendingCount >= GLOBAL_INIT_FINDING_LIMIT Then _
                FailureText = "global-initialization finding limit exceeded": Exit For
            If PendingCount > UBound(Pending) Then _
                ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
            If UnusedRoundingLocation(LocationRow, Pending(PendingCount).Site, _
               AnchorText, SourceBytes(), VerifiedFiles(), FileCount, _
               WorkLeft, FailureText) = 0 Then Exit For
            Pending(PendingCount).DependencyId = DependencyId
            PendingCount += 1: Selected(.OwnerId) = 1
        End With
    Next Slot
    If Len(FailureText) Then _
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub

    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            Dim As String MessageText = "Global initializer reads '" + _
                ContractSymbols(.DependencyId).NameText + _
                "' before this compilation unit establishes its initialization order."
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, _
               GLOBAL_INIT_RULE_ID, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then _
        RecordAnalysisFailure "fb-linter: global-initialization publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            Dim As String MessageText = "Global initializer reads '" + _
                ContractSymbols(.DependencyId).NameText + _
                "' before this compilation unit establishes its initialization order."
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, _
                GLOBAL_INIT_RULE_ID, MessageText, "init"
        End With
    Next Slot
End Sub

#EndIf
'' end of fb_linter_global_init_rules.bi
