' Project: fb-linter constructor analysis
' File: fb_linter_redundant_member_initialization.bi
' Purpose: Find explicit base initialization that FreeBASIC performs implicitly.
' Responsibilities: Exact constructor selection, base-subobject proof and source sites.
' This file intentionally does NOT approximate C++ member initializer lists,
' remove source text or infer constructor identity from names.
'
' FreeBASIC has no C++ member initializer list. Its source-faithful analogue
' for clang-tidy readability-redundant-member-init is a zero-argument Base()
' statement in a derived constructor. The compiler already inserts the same
' base default-constructor call when that statement is absent. Calls with
' written arguments can select different behavior and are never diagnosed.
#Ifndef FB_LINTER_REDUNDANT_MEMBER_INITIALIZATION_BI
#Define FB_LINTER_REDUNDANT_MEMBER_INITIALIZATION_BI

#Include Once "fb_linter_contract_paths.bi"
#Include Once "fb_linter_semantic_keywords.bi"

Const REDUNDANT_MEMBER_INITIALIZATION_RULE_ID As String = "FBL-CTOR-005"
Const REDUNDANT_MEMBER_INITIALIZATION_CATEGORY As String = "ctor"
Const REDUNDANT_MEMBER_INITIALIZATION_WORK_LIMIT As LongInt = 64000000
Const REDUNDANT_MEMBER_INITIALIZATION_FINDING_LIMIT As LongInt = 100000

Type RedundantMemberInitializationFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    BaseTypeId As LongInt
End Type

' -------------------------------------------------------------------------
' Accepted compiler contract
' -------------------------------------------------------------------------

Private Function RedundantMemberInitializationCapabilities( _
    ByRef RootPath As String) As Integer

    Dim As String Required(0 To 3) = { _
        "lowered-ast", _
        "statement-opening-tokens", _
        "macro-reference-origins", _
        "procedure-typing-inputs" _
    }
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For CapabilitySlot As LongInt = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, _
               Required(CapabilitySlot)) = 0 Then
                RecordAnalysisFailure "fb-linter: redundant-member-initialization requires " + _
                    Required(CapabilitySlot) + " for " + RootPath
                Return 0
            End If
        Next CapabilitySlot
    Next ModuleOrdinal
    Return -1
End Function

Private Function RedundantMemberInitializationConstructor( _
    ByVal ProcedureId As LongInt, ByRef DerivedTypeId As LongInt, _
    ByRef BaseTypeId As LongInt, ByRef DefaultConstructorId As LongInt) As Integer

    DerivedTypeId = 0: BaseTypeId = 0: DefaultConstructorId = 0
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(ProcedureId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           .ProcedureKind <> "constructor" OrElse .OriginText <> "source" OrElse _
           .BodyStartLine < 1 OrElse Len(.BodySourcePath) = 0 Then Return 0
        DerivedTypeId = .OwnerId
    End With
    If DerivedTypeId < 1 OrElse DerivedTypeId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(DerivedTypeId)
        If .OriginText <> "source" OrElse .IsUnion OrElse .BaseTypeId < 1 OrElse _
           ProcedureId = .CopyConstructorId OrElse _
           ProcedureId = .ConstCopyConstructorId Then Return 0
        BaseTypeId = .BaseTypeId
    End With
    If BaseTypeId < 1 OrElse BaseTypeId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(BaseTypeId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT AndAlso _
           .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS Then Return 0
        DefaultConstructorId = .DefaultConstructorId
    End With
    If DefaultConstructorId < 1 OrElse _
       DefaultConstructorId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(DefaultConstructorId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           .ProcedureKind <> "constructor" OrElse .OwnerId <> BaseTypeId OrElse _
           .ReceiverParameterId < 1 Then Return 0
    End With
    Return -1
End Function

Private Function RedundantMemberInitializationDefaults( _
    ByVal ConstructorId As LongInt) As Integer

    With ContractSymbols(ConstructorId)
        For Ordinal As LongInt = 0 To .ExplicitCount - 1
            Dim As LongInt ParameterSlot = ContractParameterAt(ConstructorId, Ordinal)
            If ParameterSlot < 0 OrElse _
               ContractParameters(ParameterSlot).OptionalFlag = 0 Then Return 0
        Next Ordinal
    End With
    Return -1
End Function

' -------------------------------------------------------------------------
' Exact source Base() and selected receiver
' -------------------------------------------------------------------------

Private Function RedundantMemberInitializationMacroStatement( _
    ByVal StatementRow As LongInt, MacroStatements() As LongInt, _
    ByVal MacroStatementCount As LongInt) As Integer

    Dim As LongInt LowerBound = 0, UpperBound = MacroStatementCount - 1
    Do While LowerBound <= UpperBound
        Dim As LongInt Middle = LowerBound + (UpperBound - LowerBound) \ 2
        If MacroStatements(Middle) = StatementRow Then Return -1
        If MacroStatements(Middle) < StatementRow Then
            LowerBound = Middle + 1
        Else
            UpperBound = Middle - 1
        End If
    Loop
    Return 0
End Function

Private Function RedundantMemberInitializationMacroStatements( _
    Keywords() As String, MacroStatements() As LongInt, _
    ByRef MacroStatementCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    ' Allocate the complete bounded table once. Besides avoiding repeated
    ' copies, this keeps a saved statement cursor out of a conditional
    ' ReDim Preserve path that native optimizers cannot prove initialized.
    ReDim MacroStatements(0 To REDUNDANT_MEMBER_INITIALIZATION_FINDING_LIMIT - 1)
    Dim As LongInt MacroRow = Schema27First("MI")
    Dim As LongInt StatementRow = Schema27First("ST")
    Do While StatementRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(StatementRow, 11) = "1" AndAlso _
           EmptyBodyKeyword(StatementRow, Keywords()) = "BASE" Then
            Dim As LongInt EndingRow = Schema27Find("STE", _
                Schema27Value(StatementRow, 1))
            If EndingRow <= StatementRow Then
                FailureText = "redundant-member-initialization Base statement range is incomplete"
                Return 0
            End If
            Do While MacroRow > 0 AndAlso MacroRow <= StatementRow
                WorkLeft -= 1
                If WorkLeft < 0 Then Return 0
                MacroRow = Schema27Rows(MacroRow).NextTag
            Loop
            ' MI records evaluated while a parser statement is open are
            ' serialized inside its ST/STE interval. This excludes an empty
            ' macro argument without inspecting or reconstructing source text.
            If MacroRow > StatementRow AndAlso MacroRow < EndingRow AndAlso _
               Schema27Rows(MacroRow).ModuleOrdinal = _
                   Schema27Rows(StatementRow).ModuleOrdinal Then
                If MacroStatementCount >= REDUNDANT_MEMBER_INITIALIZATION_FINDING_LIMIT Then
                    FailureText = "redundant-member-initialization macro statement limit exceeded"
                    Return 0
                End If
                MacroStatements(MacroStatementCount) = StatementRow
                MacroStatementCount += 1
            End If
        End If
        StatementRow = Schema27Rows(StatementRow).NextTag
    Loop
    Return -1
End Function

Private Function RedundantMemberInitializationSite(ByVal StatementRow As LongInt, _
    ByVal ProcedureId As LongInt, Keywords() As String, _
    MacroStatements() As LongInt, ByVal MacroStatementCount As LongInt, _
    ByRef Finding As RedundantMemberInitializationFinding, _
    ByRef FailureText As String) As Integer

    If StatementRow = 0 OrElse EmptyBodyKeyword(StatementRow, Keywords()) <> "BASE" Then Return 0
    Dim As String StatementId = Schema27Value(StatementRow, 1)
    ' Macro statements have explicit MR ownership and a nonphysical opening.
    ' They stay quiet even if the expansion text itself begins with Base().
    If Schema27Find("MR", "statement", StatementId) <> 0 OrElse _
       RedundantMemberInitializationMacroStatement(StatementRow, _
           MacroStatements(), MacroStatementCount) OrElse _
       Schema27Value(StatementRow, 11) <> "1" Then Return 0
    Dim As LongInt EndRow = Schema27Find("STE", StatementId)
    Dim As LongInt LocationRow = Schema27Find("LOC", "statement", _
        StatementId, "opening-token")
    Dim As LongInt OperandRow = Schema27Find("K", "symbol", _
        LTrim(Str(ProcedureId)), "parsed-operand-count:" + StatementId)
    If EndRow = 0 OrElse LocationRow = 0 OrElse OperandRow = 0 Then
        FailureText = "redundant-member-initialization source statement facts are incomplete"
        Return 0
    End If
    If Schema27Value(EndRow, 2) <> "call-or-assignment" OrElse _
       Schema27Value(EndRow, 3) <> "parsed" OrElse _
       Schema27Value(LocationRow, 11) <> "mapped" Then Return 0
    If Schema27Number(OperandRow, 4) <> 0 Then Return 0
    If Schema27Number(LocationRow, 5) <> Schema27Number(StatementRow, 13) OrElse _
       Schema27Number(LocationRow, 6) <> Schema27Number(StatementRow, 14) OrElse _
       Schema27Number(LocationRow, 7) <> Schema27Number(StatementRow, 15) OrElse _
       Schema27Number(LocationRow, 8) <> Schema27Number(StatementRow, 16) Then
        FailureText = "redundant-member-initialization opening token disagrees with its statement"
        Return 0
    End If
    Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
    If Schema27Number(StatementRow, 2) <> 0 OrElse BlockRow = 0 OrElse _
       Schema27Value(BlockRow, 5) <> "procedure" OrElse _
       Schema27Number(BlockRow, 4) <> ProcedureId Then Return 0
    Finding.Path = Schema27Value(StatementRow, 12)
    Finding.LineNumber = Schema27Number(StatementRow, 13)
    Finding.ColumnNumber = Schema27Number(StatementRow, 14) + 1
    If Len(Finding.Path) = 0 OrElse Finding.LineNumber < 1 OrElse _
       Finding.ColumnNumber < 1 Then
        FailureText = "redundant-member-initialization source location is invalid"
        Return 0
    End If
    Return -1
End Function

Private Function RedundantMemberInitializationReceiver(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, ByVal DerivedTypeId As LongInt, _
    ByVal BaseTypeId As LongInt, ByVal ConstructorId As LongInt, _
    Paths() As ContractStoragePath, ByRef WorkLeft As LongInt) As Integer

    Dim As LongInt ReceiverParameterId = _
        ContractSymbols(ConstructorId).ReceiverParameterId
    Dim As LongInt DestinationId = ContractCallArgument( _
        NodeId, ReceiverParameterId, WorkLeft)
    Dim As LongInt RootId = ContractStorageRoot(DestinationId, Paths(), WorkLeft)
    If RootId = 0 OrElse _
       RootId <> ContractSymbols(ProcedureId).ReceiverVariableId Then Return 0
    If DestinationId < 1 OrElse DestinationId > UBound(Paths) Then Return 0
    Dim As LongInt BaseFieldId = Paths(DestinationId).BaseFieldId
    If BaseFieldId < 1 OrElse BaseFieldId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(BaseFieldId)
        Return (.ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD AndAlso _
            .OriginText = "compiler" AndAlso .NameText = "BASE$" AndAlso _
            .OwnerId = DerivedTypeId AndAlso .SubTypeId = BaseTypeId)
    End With
End Function

' -------------------------------------------------------------------------
' Rule entry point
' -------------------------------------------------------------------------

Sub RunRedundantMemberInitializationChecks(ByRef RootPath As String)
    If SelectedRuleCount = 0 OrElse Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled(REDUNDANT_MEMBER_INITIALIZATION_RULE_ID, _
           REDUNDANT_MEMBER_INITIALIZATION_CATEGORY) = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub
    If RedundantMemberInitializationCapabilities(RootPath) = 0 Then Exit Sub

    Dim As LongInt WorkLeft = REDUNDANT_MEMBER_INITIALIZATION_WORK_LIMIT
    Dim As String Keywords(), FailureText
    If EmptyBodyKeywordNames(Keywords()) = 0 Then
        RecordAnalysisFailure "fb-linter: redundant-member-initialization statement keywords are unavailable for " + RootPath
        Exit Sub
    End If
    If UBound(ContractNodes) > REDUNDANT_MEMBER_INITIALIZATION_WORK_LIMIT \ 4 Then
        RecordAnalysisFailure "fb-linter: redundant-member-initialization node index exceeds its storage limit for " + RootPath
        Exit Sub
    End If
    Dim As ContractStoragePath Paths(0 To UBound(ContractNodes))
    Dim As LongInt MacroStatements(Any), MacroStatementCount
    If RedundantMemberInitializationMacroStatements(Keywords(), _
       MacroStatements(), MacroStatementCount, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then _
            FailureText = "redundant-member-initialization analysis budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As RedundantMemberInitializationFinding Pending(Any)
    ' This explicit-only analyzer runs for one selected rule. Its bounded
    ' finding table is heap-backed so large projects do not consume the stack.
    ReDim Pending(0 To REDUNDANT_MEMBER_INITIALIZATION_FINDING_LIMIT - 1)
    Dim As LongInt PendingCount

    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        With ContractNodes(NodeId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse _
               .CallKind <> "direct" OrElse .RootId <> NodeId OrElse _
               .ParentId <> 0 OrElse .LeftId <> 0 Then Continue For
            Dim As LongInt ProcedureId = .OwnerId
            Dim As LongInt DerivedTypeId, BaseTypeId, ConstructorId
            If RedundantMemberInitializationConstructor(ProcedureId, _
               DerivedTypeId, BaseTypeId, ConstructorId) = 0 OrElse _
               .SymbolId <> ConstructorId Then Continue For
            If RedundantMemberInitializationDefaults(ConstructorId) = 0 Then Continue For
            Dim As String NodeText = LTrim(Str(NodeId))
            Dim As LongInt CountRow = Schema27Find("K", "node", NodeText, "argument-count")
            Dim As LongInt CopybackRow = Schema27Find("K", "node", NodeText, "copyback-count")
            If CountRow = 0 OrElse CopybackRow = 0 Then
                FailureText = "redundant-member-initialization call shape is incomplete"
                Exit For
            End If
            If Schema27Number(CountRow, 4) <> _
               ContractSymbols(ConstructorId).ExplicitCount + 1 OrElse _
               Schema27Number(CopybackRow, 4) <> 0 Then Continue For
            If RedundantMemberInitializationReceiver(NodeId, ProcedureId, _
               DerivedTypeId, BaseTypeId, ConstructorId, Paths(), WorkLeft) = 0 Then Continue For
            Dim As LongInt OwnerRow = Schema27Find("OWN", "node", NodeText)
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
            If Schema27Number(StatementRow, 4) <> ProcedureId Then Continue For
            If PendingCount >= REDUNDANT_MEMBER_INITIALIZATION_FINDING_LIMIT Then
                FailureText = "redundant-member-initialization finding limit exceeded"
                Exit For
            End If
            If RedundantMemberInitializationSite(StatementRow, ProcedureId, _
               Keywords(), MacroStatements(), MacroStatementCount, _
               Pending(PendingCount), FailureText) Then
                Pending(PendingCount).BaseTypeId = BaseTypeId
                PendingCount += 1
            ElseIf Len(FailureText) > 0 Then
                Exit For
            End If
        End With
    Next NodeId
    If WorkLeft < 0 Then FailureText = "redundant-member-initialization analysis budget exceeded"
    If Len(FailureText) > 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As String RuleId = REDUNDANT_MEMBER_INITIALIZATION_RULE_ID
    Dim As String MessageText = "explicit zero-argument Base() selects the same default constructor FreeBASIC invokes implicitly; consider removing the redundant statement. No automatic rewrite."
    ' Semantic findings can name an included source or the compiled root. Use
    ' the decoded source cache for both so analyze-only runs honor the same
    ' physical line directives as the ordinary source traversal.
    ContractSourceSuppressionCount = 0
    ReDim ContractSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1) As Integer
    ReDim ContractSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1) As ContractSourceSuppression
    Dim As LongInt PublishCount
    For PendingIndex As LongInt = 0 To PendingCount - 1
        With Pending(PendingIndex)
            Dim As LongInt SuppressionCache = SourceCacheLoad(.Path)
            If SuppressionCache < 1 Then
                FailureText = "redundant-member-initialization suppression source is unavailable"
                Exit For
            End If
            Dim As Integer IsSuppressed = ContractIncludedSuppressed( _
                .Path, .LineNumber, RuleId)
            If IsSuppressed = 0 Then
                Pending(PublishCount) = Pending(PendingIndex)
                PublishCount += 1
            End If
        End With
    Next PendingIndex
    If Len(FailureText) > 0 Then
        ContractSourceSuppressionCount = 0
        Erase ContractSuppressionSources: Erase ContractSourceSuppressions
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    PendingCount = PublishCount
    BeginFindingPublicationPlan WorkLeft
    For PendingIndex As LongInt = 0 To PendingCount - 1
        With Pending(PendingIndex)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, _
               RuleId, MessageText) = 0 Then Exit For
        End With
    Next PendingIndex
    If FinishFindingPublicationPlan() = 0 Then
        ContractSourceSuppressionCount = 0
        Erase ContractSuppressionSources: Erase ContractSourceSuppressions
        RecordAnalysisFailure "fb-linter: redundant-member-initialization publication limit exceeded for " + RootPath
        Exit Sub
    End If
    For PendingIndex As LongInt = 0 To PendingCount - 1
        With Pending(PendingIndex)
            ContractReportAt RootPath, .Path, .LineNumber, .ColumnNumber - 1, _
                RuleId, REDUNDANT_MEMBER_INITIALIZATION_CATEGORY, MessageText
        End With
    Next PendingIndex
    ContractSourceSuppressionCount = 0
    Erase ContractSuppressionSources: Erase ContractSourceSuppressions
End Sub

#EndIf
' end of fb_linter_redundant_member_initialization.bi
