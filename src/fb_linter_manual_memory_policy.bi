' Project: fb-linter compiler-owned storage policies
' File: fb_linter_manual_memory_policy.bi
' Purpose: Review explicitly selected manual C/native allocation APIs.
' Responsibilities: Actual ABI identity, written calls and atomic advice.
' This file intentionally does NOT diagnose leaks, change allocation families
' or prescribe an unconditional NEW/DELETE replacement for raw storage.
#Ifndef FB_LINTER_MANUAL_MEMORY_POLICY_BI
#Define FB_LINTER_MANUAL_MEMORY_POLICY_BI
#Include Once "fb_linter_default_call_rules.bi"

Const MANUAL_MEMORY_WORK_LIMIT As LongInt = 32000000
Const MANUAL_MEMORY_SITE_LIMIT As Integer = 100000
Const MANUAL_MEMORY_FIRST_DEALLOCATOR As UByte = 1
Const MANUAL_MEMORY_FIRST_OTHER As UByte = 2
Const MANUAL_MEMORY_FIRST_MALLOC As UByte = 3
Const MANUAL_MEMORY_FIRST_CALLOC As UByte = 4
Const MANUAL_MEMORY_FIRST_REALLOC As UByte = 5

Private Function ManualMemoryReferenceKind(ByVal TypeRow As LongInt) As UByte
    If Schema27Value(TypeRow, 18) <> "runtime" Then Return MANUAL_MEMORY_FIRST_OTHER
    Dim As String NameText = Schema27Value(TypeRow, 2)
    Dim As String AliasText = Schema27Value(TypeRow, 15)
    If Left(NameText, 2) = "__" Then NameText = Mid(NameText, 3)
    If NameText = "DEALLOCATE" AndAlso AliasText = "free" Then Return MANUAL_MEMORY_FIRST_DEALLOCATOR
    If NameText = "ALLOCATE" AndAlso AliasText = "malloc" Then Return MANUAL_MEMORY_FIRST_MALLOC
    If NameText = "CALLOCATE" AndAlso AliasText = "calloc" Then Return MANUAL_MEMORY_FIRST_CALLOC
    If NameText = "REALLOCATE" AndAlso AliasText = "realloc" Then Return MANUAL_MEMORY_FIRST_REALLOC
    Return MANUAL_MEMORY_FIRST_OTHER
End Function

Private Function ManualMemorySignature(ByVal ProcedureId As LongInt, ByRef AliasText As String) As Integer
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText), Count
    Select Case AliasText
    Case "malloc": Count = 1
    Case "calloc", "realloc": Count = 2
    Case "free": Count = 1
    Case Else: Return 0
    End Select
    If Schema27Number(ProcedureRow, 4) <> Count OrElse Schema27Find("G", ProcedureText, "-1") > 0 Then Return 0
    If AliasText = "free" Then
        If Schema27Value(ProcedureRow, 2) <> "sub" Then Return 0
    Else
        Dim As LongInt TypeRow = Schema27Find("NT", "symbol", ProcedureText, "value")
        If Schema27Value(ProcedureRow, 2) <> "function" OrElse Schema27Number(TypeRow, 6) <> 1 Then Return 0
    End If
    For Ordinal As Integer = 0 To Count - 1
        Dim As String KindText = "size"
        If Ordinal = 0 AndAlso (AliasText = "realloc" OrElse AliasText = "free") Then KindText = "ptr"
        If SemanticCallFormal(ProcedureId, Ordinal, KindText) = 0 Then Return 0
    Next Ordinal
    Return -1
End Function

Private Function ManualMemoryRuntimeAlias(ByVal CallRow As LongInt) As String
    If Schema27Property(Schema27Value(CallRow, 1), "call-kind") <> "runtime" Then Return ""
    Dim As String ProcedureText = Schema27Value(CallRow, 9)
    Dim As LongInt TypeRow = Schema27Find("T", ProcedureText)
    If Schema27Value(TypeRow, 18) <> "runtime" Then Return ""
    Dim As String NameText = Schema27Value(TypeRow, 2), AliasText = Schema27Value(TypeRow, 15)
    If Left(NameText, 2) = "__" Then NameText = Mid(NameText, 3)
    If (NameText = "ALLOCATE" AndAlso AliasText = "malloc") OrElse _
       (NameText = "CALLOCATE" AndAlso AliasText = "calloc") OrElse _
       (NameText = "REALLOCATE" AndAlso AliasText = "realloc") OrElse _
       (NameText = "DEALLOCATE" AndAlso AliasText = "free") Then Return AliasText
    Return ""
End Function

Private Function ManualMemoryProcedureAlias(ByVal ProcedureId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As String
    Dim As String Identity = LTrim(Str(ProcedureId))
    Dim As LongInt TypeRow = Schema27Find("T", Identity), ProcedureRow = Schema27Find("F", Identity)
    Dim As String AliasText = Schema27Value(TypeRow, 15)
    If Schema20Choice(AliasText, "|malloc|calloc|realloc|free|") = 0 Then Return ""
    If Schema27Value(TypeRow, 18) = "runtime" Then
        Dim As String NameText = Schema27Value(TypeRow, 2)
        If Left(NameText, 2) = "__" Then NameText = Mid(NameText, 3)
        If (NameText = "ALLOCATE" AndAlso AliasText = "malloc") OrElse _
           (NameText = "CALLOCATE" AndAlso AliasText = "calloc") OrElse _
           (NameText = "REALLOCATE" AndAlso AliasText = "realloc") OrElse _
           (NameText = "DEALLOCATE" AndAlso AliasText = "free") Then Return AliasText
        Return ""
    End If
    If Schema27Value(TypeRow, 3) <> "procedure" OrElse _
       Schema27Find("G", Identity, "-1") > 0 OrElse Schema27Number(ProcedureRow, 6) <> 0 Then Return ""
    Dim As String LinkageText = Schema27Value(Schema27Find("K", "symbol", Identity, "procedure-linkage"), 4)
    If LinkageText <> "c" AndAlso LinkageText <> "basic" Then Return ""
    If Schema27Value(ProcedureRow, 3) <> "cdecl" Then
        Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(Schema27Rows(TypeRow).ModuleOrdinal)))
        If Schema27Value(ProcedureRow, 3) <> "stdcall" OrElse Schema27Value(TargetRow, 2) <> "win64" OrElse _
           Schema27Number(TargetRow, 6) <> 8 Then Return ""
    End If
    Dim As LongInt BodyRow = Schema27First("P")
    Do While BodyRow > 0
        If SemanticValueSpendWork(WorkLeft, "manual memory body budget exceeded", FailureText) = 0 Then Return ""
        If Schema27Value(BodyRow, 1) = Identity Then Return ""
        BodyRow = Schema27Rows(BodyRow).NextTag
    Loop
    Return AliasText
End Function

Private Function ManualMemoryStage(ByVal LocationRow As LongInt, ByVal Generated As Integer, ByRef AliasText As String, _
    Pending() As DefaultCallFinding, ByRef PendingCount As Integer, SourceBytes() As String, Files() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If PendingCount >= MANUAL_MEMORY_SITE_LIMIT Then FailureText = "manual memory finding limit exceeded": Return 0
    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
    Dim As String AnchorText
    If UnusedRoundingLocation(LocationRow, Pending(PendingCount).Site, AnchorText, SourceBytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
    With Pending(PendingCount)
        .MessageText = "Selected manual allocation policy: " + AliasText + " manages raw storage. Review an owned wrapper, dynamic array or typed NEW/DELETE where appropriate; preserve ABI, allocation failure, construction and release pairing. No automatic rewrite."
        If Generated Then .MessageText = "Macro expansion at this invocation: " + .MessageText
    End With
    PendingCount += 1
    Return -1
End Function

' -------------------------------------------------------------------------
' Written runtime calls, separate from the helpers emitted for NEW/DELETE
' -------------------------------------------------------------------------

Sub RunManualMemoryPolicyChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled("FBL-DESIGN-014", "design") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: manual memory policy requires native ownership for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 4) = {"procedure-linkage", "source-call-bindings", "parsed-expression-origins", "parsed-macro-expressions", "macro-reference-origins"}
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: manual memory policy requires " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = MANUAL_MEMORY_WORK_LIMIT, ByteCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As Long CallBindings()
    Dim As UByte SourceReferences(), Releases()
    ReDim CallBindings(0 To Calls.NodeCount), SourceReferences(0 To Schema27RowCount), Releases(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "manual memory binding budget exceeded", FailureText) = 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "binding" AndAlso Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            CallBindings(Calls.RowToNode(NodeRow)) = CLng(Schema27Find("B", Schema27Value(RowIndex, 4)))
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        If SemanticValueSpendWork(WorkLeft, "manual memory release budget exceeded", FailureText) = 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "memory-release-kind" Then
            Dim As String KindText = Schema27Value(RowIndex, 4)
            If KindText = "scalar" OrElse KindText = "array" Then
                Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "expression", Schema27Value(RowIndex, 2)), 3))
                Releases(StatementRow) = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' A macro-expanded SUB has no result-expression receipt. Its explicit
    ' source reference and original call/assignment statement still establish
    ' the chosen runtime procedure; DELETE's separate release receipt excludes
    ' its manufactured free helper. No procedure name is read from caller text.
    Dim As LongInt BindingEvent = Schema27First("B"), MacroEvent = Schema27First("MR")
    Dim As LongInt NextStatement = Schema27First("ST"), CurrentStatement, BindingOrdinal
    Do While (BindingEvent > 0 OrElse MacroEvent > 0) AndAlso Len(FailureText) = 0
        If SemanticValueSpendWork(WorkLeft, "manual memory reference budget exceeded", FailureText) = 0 Then Exit Do
        Dim As LongInt StatementRow, TypeRow
        If BindingEvent > 0 AndAlso (MacroEvent = 0 OrElse BindingEvent < MacroEvent) Then
            RowIndex = BindingEvent: BindingEvent = Schema27Rows(RowIndex).NextTag
            BindingOrdinal += 1
            ' B identities are accepted ordinals, not their referenced S IDs.
            If Schema27Value(RowIndex, 2) <> "reference" Then Continue Do
            StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "binding", LTrim(Str(BindingOrdinal))), 3))
            TypeRow = Schema27Find("T", Schema27Value(RowIndex, 1))
        Else
            RowIndex = MacroEvent: MacroEvent = Schema27Rows(RowIndex).NextTag
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Left(Schema27Value(RowIndex, 4), 10) <> "reference-" Then Continue Do
            ' Macro expansion records a selected symbol reference instead of B.
            ' Native ST/STE intervals own its event order. Walk out of a closed
            ' nested statement rather than attributing the event to its sibling.
            Do While NextStatement > 0 AndAlso NextStatement < RowIndex
                If SemanticValueSpendWork(WorkLeft, "manual memory statement budget exceeded", FailureText) = 0 Then Exit Do
                CurrentStatement = NextStatement: NextStatement = Schema27Rows(NextStatement).NextTag
            Loop
            If Len(FailureText) Then Exit Do
            StatementRow = CurrentStatement
            Do While StatementRow > 0
                If SemanticValueSpendWork(WorkLeft, "manual memory macro ownership budget exceeded", FailureText) = 0 Then Exit Do
                Dim As LongInt EndingRow = Schema27Find("STE", Schema27Value(StatementRow, 1))
                If EndingRow > RowIndex Then Exit Do
                StatementRow = Schema27Find("ST", Schema27Value(StatementRow, 2))
            Loop
            If Len(FailureText) Then Exit Do
            TypeRow = Schema27Find("T", Schema27Value(RowIndex, 2))
        End If
        ' Only the first resolved grammar target can establish a bare call.
        ' A ProcPtr(Deallocate) nested in another expression is not that call.
        If StatementRow > 0 AndAlso SourceReferences(StatementRow) = 0 Then _
            SourceReferences(StatementRow) = ManualMemoryReferenceKind(TypeRow)
    Loop
    Dim As DefaultCallFinding Pending()
    ReDim Pending(0 To 31)
    If Len(FailureText) = 0 Then
        If DeniedVerifySources(SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
        End If
    End If
    ' Original function expressions survive SIZEOF and folded-away IIF arms.
    ' Lowered nodes alone would miss these syntactic calls. Groups, selected
    ' same-call snapshots and procedure-pointer signatures are not new calls.
    RowIndex = Schema27First("E")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        If SemanticValueSpendWork(WorkLeft, "manual memory original call budget exceeded", FailureText) = 0 Then Exit Do
        If Schema27Number(RowIndex, 8) = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
            Dim As SemanticExpressionFact Fact, Previous
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 Then
                FailureText = "manual memory original function is unavailable": Exit Do
            End If
            If Fact.OperatorRow > 0 Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            If SemanticExpressionPredecessor(Fact, Previous) Then
                If Previous.ClassId = Fact.ClassId AndAlso Previous.SymbolId = Fact.SymbolId AndAlso Previous.OperatorRow = 0 Then
                    RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
                End If
            End If
            Dim As String AliasText = ManualMemoryProcedureAlias(Fact.SymbolId, WorkLeft, FailureText)
            If Len(FailureText) Then Exit Do
            If ManualMemorySignature(Fact.SymbolId, AliasText) Then
                Dim As SemanticExpressionOrigin Origin
                If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 Then
                    FailureText = "manual memory original function site is unavailable": Exit Do
                End If
                If ManualMemoryStage(Origin.LocationRow, Origin.Generated, AliasText, Pending(), PendingCount, SourceBytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To Calls.NodeCount
        If Len(FailureText) Then Exit For
        If SemanticValueSpendWork(WorkLeft, "manual memory call budget exceeded", FailureText) = 0 Then Exit For
        Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex
        If Schema27Number(CallRow, 4) <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
        Dim As String ProcedureText = Schema27Value(CallRow, 9)
        Dim As String ProcedureKind = Schema27Value(Schema27Find("F", ProcedureText), 2)
        If Schema20Choice(ProcedureKind, "|function|sub|") = 0 Then Continue For
        ' A discarded function result has no original E call; its selected
        ' node and binding must still be checked. Ordinary expressions were
        ' already reviewed above, including unevaluated and folded branches.
        If ProcedureKind = "function" AndAlso Calls.Nodes(Slot).ExpressionId > 0 Then Continue For
        Dim As String CandidateAlias = Schema27Value(Schema27Find("T", ProcedureText), 15)
        If Schema20Choice(CandidateAlias, "|malloc|calloc|realloc|free|") = 0 Then Continue For
        Dim As String AliasText = ManualMemoryRuntimeAlias(CallRow)
        Dim As Integer RuntimeCall = (Len(AliasText) > 0)
        If RuntimeCall Then
            Dim As Integer Written
            Dim As LongInt BindingRow = CallBindings(Slot)
            If BindingRow > 0 Then
                If Schema27Value(BindingRow, 1) <> ProcedureText OrElse Schema27Value(BindingRow, 2) <> "reference" Then
                    FailureText = "manual memory call binding disagrees with its procedure": Exit For
                End If
                Written = -1
            ElseIf Calls.Nodes(Slot).ExpressionId > 0 Then
                Dim As SemanticExpressionFact Fact
                If SemanticExpressionRead(Calls.Nodes(Slot).ExpressionId, Fact) = 0 Then
                    FailureText = "manual memory original call is unavailable": Exit For
                End If
                Written = (Fact.ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso LTrim(Str(Fact.SymbolId)) = ProcedureText)
            Else
                Dim As String StatementText = Schema27Value(Schema27Find("OWN", "node", Schema27Value(CallRow, 1)), 3)
                Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
                Dim As UByte Wanted = ManualMemoryReferenceKind(Schema27Find("T", ProcedureText))
                Written = (SourceReferences(StatementRow) = Wanted AndAlso _
                    (AliasText <> "free" OrElse Releases(StatementRow) = 0) AndAlso _
                    Schema27Value(Schema27Find("STE", StatementText), 2) = "call-or-assignment")
            End If
            If Written = 0 Then Continue For
        Else
            AliasText = SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText, -1)
            If Len(FailureText) Then Exit For
        End If
        If ManualMemorySignature(ValLng(ProcedureText), AliasText) = 0 Then Continue For
        Dim As LongInt LocationRow
        Dim As Integer Generated
        If DefaultCallLocation(Calls, Slot, LocationRow, Generated, WorkLeft, FailureText) = 0 Then Exit For
        If ManualMemoryStage(LocationRow, Generated, AliasText, Pending(), PendingCount, SourceBytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-DESIGN-014"
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: manual memory publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleId, .MessageText, "design", SEVERITY_INFO
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_manual_memory_policy.bi
