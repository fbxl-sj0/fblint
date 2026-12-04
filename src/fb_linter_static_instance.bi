' Project: fb-linter compiler-owned member policies
' File: fb_linter_static_instance.bi
' Purpose: Identify static members selected through an instance expression.
' Responsibilities: Selected identity, native ownership, occurrence roles/sites.
' This file intentionally does NOT parse dots, infer overloads or rewrite bases.
#Ifndef FB_LINTER_STATIC_INSTANCE_BI
#Define FB_LINTER_STATIC_INSTANCE_BI
#Include Once "fb_linter_semantic_nonfield_members.bi"
#Include Once "fb_linter_default_call_rules.bi"

Const STATIC_INSTANCE_WORK_LIMIT As LongInt = 32000000
Const STATIC_INSTANCE_SITE_LIMIT As Integer = 100000
' FB_UDTOPT_ISANON identifies aggregates that have no usable type qualifier.
Const STATIC_INSTANCE_ANONYMOUS As LongInt = &H2

Private Function StaticInstanceAggregate(ByRef Identity As String, ByRef FailureText As String) As LongInt
    Dim As LongInt AggregateRow = Schema27Find("U", Identity)
    If AggregateRow = 0 OrElse Schema20Choice(Schema27Value(AggregateRow, 2), "|type|union|") = 0 Then
        FailureText = "static member aggregate facts are unavailable": Return 0
    End If
    Return AggregateRow
End Function

Private Function StaticInstanceTarget(ByVal SymbolRow As LongInt, ByRef Receiver As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ' S attributes describe the exact selected overload, rather than the first
    ' declaration in an overload chain. Static procedures have no METHOD bit;
    ' a static data member is a VAR with native STATIC/SHARED storage. FIELDs
    ' never enter this consumer. CONST includes nested enum constants.
    Select Case Schema27Number(SymbolRow, 3)
        Case 1
            If (Schema27Number(SymbolRow, 7) And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED)) = 0 Then Return 0
        Case 2
        Case 3
            If (Schema27Number(SymbolRow, 8) And FBLINT_SEMANTIC_PROC_ATTRIB_METHOD) <> 0 Then Return 0
            If Schema27Find("F", Schema27Value(SymbolRow, 1)) = 0 Then
                FailureText = "static member selected procedure is unavailable": Return 0
            End If
        Case Else: Return 0
    End Select
    Dim As LongInt ReceiverRow = StaticInstanceAggregate(Receiver, FailureText)
    If Len(FailureText) Then Return 0
    If (Schema27Number(ReceiverRow, 6) And STATIC_INSTANCE_ANONYMOUS) <> 0 Then Return 0

    ' The receiver may be derived from the declaration owner. Enum scopes and
    ' promoted anonymous aggregates add ownership steps, not inheritance steps.
    ' A named enclosing record is never an implicit member-search step.
    Dim As String OwnerText = Schema27Value(SymbolRow, 11)
    Dim As Integer OwnerReady
    For Depth As LongInt = 0 To Schema27Count("S")
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "static member owner budget exceeded": Return 0
        Dim As LongInt OwnerRow = Schema27Find("S", OwnerText)
        If OwnerRow = 0 Then FailureText = "static member owner is unavailable": Return 0
        If Schema27Number(OwnerRow, 3) = 9 Then
            OwnerText = Schema27Value(OwnerRow, 11)
            Continue For
        End If
        Dim As LongInt AggregateRow = StaticInstanceAggregate(OwnerText, FailureText)
        If Len(FailureText) Then Return 0
        If OwnerText = Receiver OrElse (Schema27Number(AggregateRow, 6) And STATIC_INSTANCE_ANONYMOUS) = 0 Then
            OwnerReady = -1: Exit For
        End If
        OwnerText = Schema27Value(OwnerRow, 11)
    Next Depth
    If OwnerReady = 0 Then FailureText = "static member owner ancestry is cyclic": Return 0
    Dim As String CurrentText = Receiver
    For Depth As LongInt = 0 To Schema27Count("U")
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "static member receiver budget exceeded": Return 0
        If CurrentText = OwnerText Then Return -1
        Dim As LongInt AggregateRow = StaticInstanceAggregate(CurrentText, FailureText)
        If Len(FailureText) Then Return 0
        CurrentText = Schema27Value(AggregateRow, 3)
        If CurrentText = "0" Then
            FailureText = "static member receiver cannot reach selected owner": Return 0
        End If
    Next Depth
    FailureText = "static member receiver ancestry is cyclic"
    Return 0
End Function

Sub RunStaticInstanceChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-DESIGN-019"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "design") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: static member policy requires native ownership for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "selected-nonfield-member-roles") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "macro-reference-origins") = 0 Then
            RecordAnalysisFailure "fb-linter: static member policy requires complete non-field roles and macro origins for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    If Schema27ValidateNonfieldMembers() = 0 Then
        RecordAnalysisFailure "fb-linter: static member occurrence coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = STATIC_INSTANCE_WORK_LIMIT, ByteCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To INITIAL_ARRAY_CAPACITY - 1)
    If DeniedVerifySources(SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "static member selection budget exceeded": Exit Do
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As Integer Binding = (Left(KeyText, Len(NONFIELD_SELECTION_BINDING_PREFIX)) = NONFIELD_SELECTION_BINDING_PREFIX)
        Dim As Integer Reference = (Left(KeyText, Len(NONFIELD_SELECTION_REFERENCE_PREFIX)) = NONFIELD_SELECTION_REFERENCE_PREFIX)
        If Binding OrElse Reference Then
            Dim As String Payload = Schema27Value(RowIndex, 4)
            If FblintTsvField(Payload, 0) = "expression" Then
                Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(RowIndex, 2))
                Dim As String Receiver = FblintTsvField(Payload, 1)
                Dim As Integer Eligible = StaticInstanceTarget(SymbolRow, Receiver, WorkLeft, FailureText)
                If Len(FailureText) Then Exit Do
                If Eligible Then
                    If PendingCount >= STATIC_INSTANCE_SITE_LIMIT Then FailureText = "static member finding limit exceeded": Exit Do
                    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                    Dim As LongInt LocationRow = 0
                    If Binding Then
                        Dim As String Ordinal = Mid(KeyText, Len(NONFIELD_SELECTION_BINDING_PREFIX) + 1)
                        LocationRow = Schema27Find("LOC", "binding", Ordinal, "range")
                    Else
                        Dim As LongInt Expansion = ValLng(FblintTsvField(Payload, 2))
                        If DeniedApiMacroSite(Expansion, LocationRow, Pending(PendingCount).NameText, WorkLeft, FailureText, -1) = 0 Then Exit Do
                    End If
                    Dim As String Coordinates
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
    ' FreeBASIC discards receiver expression trees for these static selections.
    ' This policy explains ownership only. It does not offer a C++-style fix or
    ' promise equivalent lifetime/side-effect behavior for a source rewrite.
    Dim As String MessageText = "Static member accessed through an instance. Consider a type-qualified reference to make ownership clear; review receiver evaluation and temporary lifetimes. No automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: static member publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "design", SEVERITY_INFO
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_static_instance.bi
