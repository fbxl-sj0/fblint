' Project: fb-linter compiler-owned storage policies
' File: fb_linter_union_policy.bi
' Purpose: Review explicitly selected object member access through unions.
' Responsibilities: Per-occurrence roles, native aggregate ownership and sites.
' This file intentionally does NOT infer active fields, diagnose undefined
' behavior, compare offsets or rewrite binary-compatible storage layouts.
#Ifndef FB_LINTER_UNION_POLICY_BI
#Define FB_LINTER_UNION_POLICY_BI
#Include Once "fb_linter_semantic_member_selections.bi"
#Include Once "fb_linter_semantic_nonfield_members.bi"
#Include Once "fb_linter_default_call_rules.bi"

Const UNION_POLICY_WORK_LIMIT As LongInt = 32000000
Const UNION_POLICY_SITE_LIMIT As Integer = 100000
' Native FB_UDTOPT_ISANON from symbols/symb.bi, not a guessed layout mask.
Const UNION_POLICY_ANONYMOUS_AGGREGATE As LongInt = &H2

Private Function UnionPolicyAggregate(ByRef Identity As String, ByRef FailureText As String) As LongInt
    Dim As LongInt RowIndex = Schema27Find("U", Identity)
    If RowIndex = 0 OrElse Schema20Choice(Schema27Value(RowIndex, 2), "|type|union|") = 0 Then
        FailureText = "union policy aggregate kind is unavailable": Return 0
    End If
    Return RowIndex
End Function

Private Function UnionPolicyObject(ByVal FieldRow As LongInt, ByRef Receiver As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ReceiverRow = UnionPolicyAggregate(Receiver, FailureText)
    If Len(FailureText) Then Return 0
    If Schema27Value(ReceiverRow, 2) = "union" Then Return -1
    ' A promoted anonymous field retains its original S owner. Only native
    ' anonymous aggregates introduce implicit member steps; a named outer
    ' union containing an ordinary record does not turn record.field into
    ' another union selection. The preceding explicit union step is separate.
    Dim As String OwnerText = Schema27Value(FieldRow, 11)
    For Depth As LongInt = 0 To Schema27Count("U") + 64
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "union owner work budget exceeded": Return 0
        If OwnerText = Receiver Then Return 0
        Dim As LongInt OwnerRow = Schema27Find("S", OwnerText)
        ' A nested ENUM owns its constants but does not introduce an object
        ' receiver. Follow that native scope before testing anonymous storage.
        If Schema27Number(OwnerRow, 3) = 9 Then
            OwnerText = Schema27Value(OwnerRow, 11)
            Continue For
        End If
        Dim As LongInt AggregateRow = UnionPolicyAggregate(OwnerText, FailureText)
        If Len(FailureText) Then Return 0
        If (Schema27Number(AggregateRow, 6) And UNION_POLICY_ANONYMOUS_AGGREGATE) = 0 Then Return 0
        If Schema27Value(AggregateRow, 2) = "union" Then Return -1
        OwnerText = Schema27Value(OwnerRow, 11)
    Next Depth
    FailureText = "union anonymous owner ancestry is cyclic"
    Return 0
End Function

Private Function UnionPolicyOffsetQuery(ByVal Expansion As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    For Depth As LongInt = 0 To Schema27Count("MI")
        If Expansion = 0 Then Return 0
        WorkLeft -= 1
        Dim As LongInt InvocationRow = Schema27Find("MI", LTrim(Str(Expansion)))
        If WorkLeft < 0 OrElse InvocationRow = 0 Then
            FailureText = "union macro ancestry is unavailable": Return 0
        End If
        Dim As LongInt DefinitionRow = Schema27Find("MD", Schema27Value(InvocationRow, 3))
        Dim As LongInt SymbolRow = Schema27Find("T", Schema27Value(DefinitionRow, 2))
        ' The builtin expands to a fabricated zero-pointer member expression.
        ' Its compiler-owned definition identity distinguishes it from a source
        ' macro also named OffsetOf, which can perform a real object selection.
        If UCase(Schema27Value(DefinitionRow, 5)) = "OFFSETOF" AndAlso _
           Schema27Value(SymbolRow, 18) = "compiler" Then Return -1
        Expansion = Schema27Number(InvocationRow, 2)
    Next Depth
    FailureText = "union macro ancestry is cyclic"
    Return 0
End Function

Sub RunUnionPolicyChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-DESIGN-015"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "design") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: union policy requires native ownership for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "selected-member-roles") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "selected-nonfield-member-roles") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "macro-reference-origins") = 0 Then
            RecordAnalysisFailure "fb-linter: union policy requires complete field/non-field roles and macro origins for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    ' Validate occurrence coverage even when all selections should be quiet.
    ' A missing observation or closure must not become an empty successful scan.
    If Schema27ValidateMemberSelections() = 0 OrElse Schema27ValidateNonfieldMembers() = 0 Then
        RecordAnalysisFailure "fb-linter: union policy member coverage is incomplete for " + RootPath: Exit Sub
    End If
    ' Keep selection state initialized before helpers can take an error path.
    ' Each occurrence below resets its expansion before origin traversal.
    Dim As LongInt RowIndex = 0, Expansion = 0
    Dim As Integer Binding = 0, Reference = 0
    Dim As LongInt WorkLeft = UNION_POLICY_WORK_LIMIT, ByteCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To INITIAL_ARRAY_CAPACITY - 1)
    If DeniedVerifySources(SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "union selection work budget exceeded": Exit Do
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As String BindingPrefix = MEMBER_SELECTION_BINDING_PREFIX
        Dim As String ReferencePrefix = MEMBER_SELECTION_REFERENCE_PREFIX
        If Left(KeyText, 18) = "selected-nonfield-" Then
            BindingPrefix = NONFIELD_SELECTION_BINDING_PREFIX
            ReferencePrefix = NONFIELD_SELECTION_REFERENCE_PREFIX
        End If
        Binding = (Left(KeyText, Len(BindingPrefix)) = BindingPrefix)
        Reference = (Left(KeyText, Len(ReferencePrefix)) = ReferencePrefix)
        If Binding OrElse Reference Then
            Dim As String Payload = Schema27Value(RowIndex, 4)
            If FblintTsvField(Payload, 0) = "expression" Then
                Dim As LongInt FieldRow = Schema27Find("S", Schema27Value(RowIndex, 2))
                Dim As String Receiver = FblintTsvField(Payload, 1)
                Dim As Integer Eligible = UnionPolicyObject(FieldRow, Receiver, WorkLeft, FailureText)
                If Len(FailureText) Then Exit Do
                Expansion = 0
                If Reference Then Expansion = ValLng(FblintTsvField(Payload, 2))
                If Eligible AndAlso Expansion > 0 Then
                    If UnionPolicyOffsetQuery(Expansion, WorkLeft, FailureText) Then Eligible = 0
                    If Len(FailureText) Then Exit Do
                End If
                If Eligible Then
                    If PendingCount >= UNION_POLICY_SITE_LIMIT Then FailureText = "union finding limit exceeded": Exit Do
                    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                    Dim As LongInt LocationRow = 0
                    If Binding Then
                        Dim As String Ordinal = Mid(KeyText, Len(BindingPrefix) + 1)
                        LocationRow = Schema27Find("LOC", "binding", Ordinal, "range")
                    Else
                        If DeniedApiMacroSite(Expansion, LocationRow, Pending(PendingCount).NameText, WorkLeft, FailureText, -1) = 0 Then Exit Do
                    End If
                    Dim As String Coordinates = ""
                    For FieldIndex As Integer = 4 To 11
                        If FieldIndex > 4 Then Coordinates += Chr(9)
                        Coordinates += Schema27Value(LocationRow, FieldIndex)
                    Next FieldIndex
                    If DeniedApiConstructionSite(Coordinates, Pending(PendingCount), Files(), SourceBytes(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    PendingCount += 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "Selected union-access policy: review this object member selection. Consider a tagged representation or an encapsulated accessor where appropriate; preserve intentional binary layouts. No active-field or invalid-read claim, and no automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: union publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "design", SEVERITY_INFO
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_union_policy.bi
