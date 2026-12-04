' Project: fb-linter libdispatch storage policy
' File: fb_linter_dispatch_once.bi
' Purpose: Review transient declarations of the selected dispatch_once_t alias.
' Responsibilities: Exact typedef identity, native storage and atomic source sites.
' This file intentionally does NOT infer library calls, expand aliases or change storage.
#Ifndef FB_LINTER_DISPATCH_ONCE_BI
#Define FB_LINTER_DISPATCH_ONCE_BI
#Include Once "fb_linter_semantic_assignment_inputs.bi"
#Include Once "fb_linter_type_alias_inputs.bi"

Const DISPATCH_ONCE_WORK_LIMIT As LongInt = 64000000
Const DISPATCH_ONCE_SITE_LIMIT As LongInt = 100000

' The original matcher selects this exact written typedef, rather than every
' integer with its resolved representation. An alias to it is a distinct type
' spelling. FreeBASIC resolves identifier case; namespace ownership is retained.
Private Function DispatchOnceSelected(ByRef AliasInput As SelectedTypeAliasInput, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If AliasInput.IsValueDeclaration = 0 OrElse AliasInput.Rank <> 0 Then Return 0
    Dim As LongInt ClassId = Schema27Number(AliasInput.SubjectRow, 3)
    If ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM Then Return 0
    Dim As String QualifiedName
    If DeniedTypeQualifiedName(Schema27Number(AliasInput.AliasRow, 1), QualifiedName, WorkLeft) = 0 Then
        FailureText = "dispatch_once typedef identity is unavailable": Return 0
    End If
    If QualifiedName <> "DISPATCH_ONCE_T" Then Return 0
    ' Added pointers or qualifiers are different declared types. This also
    ' permits an actual typedef whose underlying representation is qualified.
    If Schema27Value(AliasInput.SubjectRow, 4) <> Schema27Value(AliasInput.AliasRow, 4) OrElse _
       Schema27Value(AliasInput.SubjectRow, 5) <> Schema27Value(AliasInput.AliasRow, 5) Then Return 0
    Dim As LongInt SymbolId = Schema27Number(AliasInput.SubjectRow, 1)
    Dim As LongInt TypeRow = Schema27Find("T", LTrim(Str(SymbolId)))
    If TypeRow = 0 Then FailureText = "dispatch_once declared storage is unavailable": Return 0
    If ContractSymbols(SymbolId).OriginText <> "source" Then Return 0
    If ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM Then
        Dim As LongInt ModeRow = Schema27Find("K", "symbol", LTrim(Str(SymbolId)), "formal-accepted-mode")
        If ModeRow = 0 OrElse Schema20Choice(Schema27Value(ModeRow, 4), "|1|2|3|4|") = 0 Then
            FailureText = "dispatch_once parameter mode is unavailable": Return 0
        End If
        ' BYREF retains the caller's object, just as a C++ reference does.
        ' BYVAL creates the transient copy caught by the original parameter rule.
        Return Schema27Value(ModeRow, 4) = "1"
    End If
    With ContractSymbols(SymbolId)
        If .StorageText <> "local" Then Return 0
        Dim As LongInt Excluded = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If (.Attributes And Excluded) <> 0 Then Return 0
        If (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 Then
            FailureText = "dispatch_once automatic storage disagrees with its attributes": Return 0
        End If
        Dim As LongInt OwnerId = .OwnerId
        For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
            WorkLeft -= 1
            If WorkLeft < 0 OrElse OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Exit For
            If ContractSymbols(OwnerId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Return -1
            If ContractSymbols(OwnerId).ClassId <> 15 Then Exit For ' Native lexical scope.
            OwnerId = ContractSymbols(OwnerId).OwnerId
        Next Depth
    End With
    FailureText = "dispatch_once automatic storage owner is unavailable": Return 0
End Function

Sub RunDispatchOnceChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-THREAD-008"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "thread") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: dispatch_once storage requires complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "selected-type-alias-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "type-alias-declaration-sites") = 0 Then
            RecordAnalysisFailure "fb-linter: dispatch_once typedef declarations are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = DISPATCH_ONCE_WORK_LIMIT, InputCount
    Dim As String FailureText
    Dim As SelectedTypeAliasInput Inputs()
    If IndexSelectedTypeAliasInputs(Inputs(), InputCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    Dim As String Messages()
    ReDim Pending(0 To 31): ReDim Messages(0 To 31)
    Dim As LongInt PendingCount
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "dispatch_once predicate budget exceeded": Exit For
        If DispatchOnceSelected(Inputs(Slot), WorkLeft, FailureText) = 0 Then
            If Len(FailureText) Then Exit For
            Continue For
        End If
        If PendingCount >= DISPATCH_ONCE_SITE_LIMIT Then FailureText = "dispatch_once finding limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
            ReDim Preserve Messages(0 To UBound(Pending))
        End If
        If SelfAssignmentSite(Inputs(Slot).Origin, Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit For
        If Schema27Number(Inputs(Slot).SubjectRow, 3) = FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM Then
            Messages(PendingCount) = "dispatch_once_t value parameter has transient storage; pass the persistent predicate by reference or pointer. No automatic rewrite."
        Else
            Messages(PendingCount) = "dispatch_once_t variable has automatic storage; the libdispatch predicate requires static or global storage duration. Review its lifetime. No automatic rewrite."
        End If
        PendingCount += 1
    Next Slot
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "dispatch_once analysis budget exceeded"
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, Messages(Slot)) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: dispatch_once publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, Messages(Slot), "thread"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_dispatch_once.bi
