' Project: fb-linter Const pointer alias policy
' File: fb_linter_const_alias.bi
' Purpose: Review read-only pointer typedef values with mutable pointees.
' Responsibilities: Exact selections, qualifier levels and declaration publication.
' This file intentionally does NOT parse type spelling or move Const qualifiers.
#Ifndef FB_LINTER_CONST_ALIAS_BI
#Define FB_LINTER_CONST_ALIAS_BI
#Include Once "fb_linter_semantic_assignment_inputs.bi"
#Include Once "fb_linter_type_alias_inputs.bi"

Const CONST_ALIAS_WORK_LIMIT As LongInt = 64000000
Const CONST_ALIAS_SITE_LIMIT As LongInt = 100000

Private Function ConstAliasEligible(ByRef AliasInput As SelectedTypeAliasInput) As Integer
    If AliasInput.IsValueDeclaration = 0 OrElse AliasInput.Rank <> 0 Then Return 0
    Dim As LongInt ValueType = Schema27Number(AliasInput.SubjectRow, 4)
    Dim As LongInt AliasType = Schema27Number(AliasInput.AliasRow, 4)
    Dim As LongInt PointerBits = AliasType And &H1E0
    If PointerBits = 0 OrElse (ValueType And &H1E0) <> PointerBits Then Return 0
    ' FBC qualifier level0 (bit512) belongs to the pointer value. Level1
    ' (bit1024) belongs to its immediate pointee, including another pointer.
    ' Named CONST values have an immutable binding through symbol class2.
    If (ValueType And &H200) = 0 AndAlso Schema27Number(AliasInput.SubjectRow, 3) <> 2 Then Return 0
    If (AliasType And &H400) Then Return 0
    ' Only an immediate function pointee is excluded. A pointer to a mutable
    ' function-pointer slot has a meaningful pointee qualification of its own.
    If (AliasType And 31) = 22 AndAlso PointerBits = &H20 Then Return 0
    Return -1
End Function

Sub RunConstAliasChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-PTR-049"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "ptr") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: Const alias checks require complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "selected-type-alias-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "type-alias-declaration-sites") = 0 Then
            RecordAnalysisFailure "fb-linter: Const alias selection/declaration sites are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = CONST_ALIAS_WORK_LIMIT, InputCount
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
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "Const alias predicate budget exceeded": Exit For
        If ConstAliasEligible(Inputs(Slot)) = 0 Then Continue For
        If PendingCount >= CONST_ALIAS_SITE_LIMIT Then FailureText = "Const alias finding limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
            ReDim Preserve Messages(0 To UBound(Pending))
        End If
        Dim As String AliasName
        If DeniedTypeQualifiedName(Schema27Number(Inputs(Slot).AliasRow, 1), AliasName, WorkLeft) = 0 Then
            FailureText = "Const alias qualified identity is unavailable": Exit For
        End If
        If SelfAssignmentSite(Inputs(Slot).Origin, Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit For
        If Schema27Number(Inputs(Slot).SubjectRow, 3) = 2 Then
            Messages(PendingCount) = "Constant pointer value uses typedef '" + AliasName + "' with a mutable immediate pointee. "
        Else
            Messages(PendingCount) = "Const-qualified pointer typedef '" + AliasName + "' makes the pointer value read-only while its immediate pointee remains mutable. "
        End If
        Messages(PendingCount) += "If read-only pointed data was intended, qualify the pointee in the typedef. No automatic rewrite."
        PendingCount += 1
    Next Slot
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, Messages(Slot)) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: Const alias publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, Messages(Slot), "ptr"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_const_alias.bi
