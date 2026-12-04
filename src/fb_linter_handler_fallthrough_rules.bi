' Project: fb-linter
' File: fb_linter_handler_fallthrough_rules.bi
' Purpose: Review normal entry into native error-handler and GOSUB labels.
' Responsibilities: Selected targets, ordinary graph paths and atomic findings.
' This file intentionally does NOT guess target roles from label names, follow
' error dispatch, prove that a GOSUB body returns, or enter opaque assembly.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_HANDLER_FALLTHROUGH_RULES_BI
#Define FB_LINTER_HANDLER_FALLTHROUGH_RULES_BI

' Scratch belongs to one accepted context and is rebuilt before publication.
' The model and its wire identities remain unchanged. Only the shared graph
' index uses Work fields, as in the existing reachability consumers.
Const HANDLER_FALLTHROUGH_ERROR As UByte = 1
Const HANDLER_FALLTHROUGH_GOSUB As UByte = 2
Const HANDLER_OPERATION_ERROR As UByte = 1
Const HANDLER_OPERATION_GOSUB As UByte = 2
Const HANDLER_OPERATION_RETURN As UByte = 3
Const HANDLER_OPERATION_OTHER As UByte = 4

Function IndexHandlerOperations(Operations() As UByte, ByRef WorkLeft As LongInt) As Integer
    ReDim Operations(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("SOP"), StatementRow
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 1))
        If StatementRow = 0 Then Return 0
        Dim As UByte OperationKind
        OperationKind = 0
        Select Case Schema27Value(RowIndex, 2)
        Case "on-error-set": OperationKind = HANDLER_OPERATION_ERROR
        Case "gosub", "on-gosub": OperationKind = HANDLER_OPERATION_GOSUB
        Case "gosub-return", "gosub-return-label": OperationKind = HANDLER_OPERATION_RETURN
        Case "goto", "on-goto", "on-error-clear", "procedure-return": OperationKind = HANDLER_OPERATION_OTHER
        End Select
        If OperationKind > 0 Then
            If Operations(StatementRow) > 0 Then Return 0
            Operations(StatementRow) = OperationKind
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As String KeywordNames()
    If EmptyBodyKeywordNames(KeywordNames()) = 0 Then Return 0
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt EndingRow = Schema27Find("STE", Schema27Value(RowIndex, 1))
        ' Keyword-shaped aggregate members are accepted declarations, not
        ' executable transfers. Only the intrinsic parser dispatch requires
        ' a matching control operation; spelling alone cannot assign a role.
        If Schema27Value(EndingRow, 3) = "parsed" AndAlso _
           Schema27Value(EndingRow, 2) = "intrinsic" Then
            Select Case EmptyBodyKeyword(RowIndex, KeywordNames())
            Case "ON", "GOTO", "GOSUB", "RETURN"
                If Operations(RowIndex) = 0 Then Return 0
            End Select
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Compiler-selected target identities
' -------------------------------------------------------------------------

Function IndexHandlerTargets(Blocks() As CompilerControlBlock, ByVal BlockCount As LongInt, _
    Operations() As UByte, Targets() As UByte, ByRef WorkLeft As LongInt) As Integer
    ReDim Targets(0 To FBLINT_MAX_SEMANTIC_SYMBOL_TYPES)
    Dim As UByte Observed()
    ReDim Observed(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("N"), SymbolRow, StatementRow, SymbolId, EdgeRow
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        SymbolRow = Schema27Find("T", Schema27Value(RowIndex, 9))
        If ControlSourceLabel(SymbolRow) AndAlso _
           Schema27Property(Schema27Value(RowIndex, 1), "kind") = "variable" Then
            StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", _
                Schema27Value(RowIndex, 1)), 3))
            If Operations(StatementRow) = HANDLER_OPERATION_ERROR Then
                SymbolId = Schema27Number(SymbolRow, 1)
                If SymbolId < 1 OrElse SymbolId > UBound(Targets) Then Return 0
                Targets(SymbolId) Or= HANDLER_FALLTHROUGH_ERROR
                Observed(StatementRow) = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To BlockCount
        If Operations(Blocks(Slot).OwnerRow) <> HANDLER_OPERATION_GOSUB Then Continue For
        EdgeRow = Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            SymbolRow = Schema27Find("T", Schema27Value(EdgeRow, 5))
            If ControlSourceLabel(SymbolRow) Then
                SymbolId = Schema27Number(SymbolRow, 1)
                If SymbolId < 1 OrElse SymbolId > UBound(Targets) Then Return 0
                Targets(SymbolId) Or= HANDLER_FALLTHROUGH_GOSUB
                Observed(Blocks(Slot).OwnerRow) = 1
            End If
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
        ' GAS embeds computed tables in a sequence root. Its actual J
        ' destinations remain separate from the root's generic CE edges.
        RowIndex = Blocks(Slot).EmbeddedTable
        If RowIndex > 0 Then
            EdgeRow = Schema27Rows(RowIndex).WorkCount
            Do While EdgeRow > 0
                WorkLeft -= 1
                If WorkLeft < 0 Then Return 0
                SymbolRow = Schema27Find("T", Schema27Value(EdgeRow, 4))
                If ControlSourceLabel(SymbolRow) Then
                    SymbolId = Schema27Number(SymbolRow, 1)
                    If SymbolId < 1 OrElse SymbolId > UBound(Targets) Then Return 0
                    Targets(SymbolId) Or= HANDLER_FALLTHROUGH_GOSUB
                    Observed(Blocks(Slot).OwnerRow) = 1
                End If
                EdgeRow = Schema27Rows(EdgeRow).WorkOrdinal
            Loop
        End If
    Next Slot
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If (Operations(RowIndex) = HANDLER_OPERATION_ERROR OrElse _
            Operations(RowIndex) = HANDLER_OPERATION_GOSUB) AndAlso Observed(RowIndex) = 0 Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Ordinary paths from each observed procedure entry
' -------------------------------------------------------------------------

Sub QueueHandlerSuccessor(ByVal SourceSlot As LongInt, ByVal TargetSlot As LongInt, _
    ByVal IsFallthrough As Integer, Blocks() As CompilerControlBlock, _
    Operations() As UByte, Queue() As LongInt, Reachable() As LongInt, FallenInto() As UByte, _
    ByRef Count As LongInt, ByRef WorkLeft As LongInt)
    If TargetSlot < 1 OrElse TargetSlot > UBound(Blocks) Then Exit Sub
    If IsFallthrough = 0 AndAlso Operations(Blocks(SourceSlot).OwnerRow) = HANDLER_OPERATION_GOSUB Then
        Dim As LongInt SymbolRow = Schema27Find("T", Schema27Value(Blocks(TargetSlot).NodeRow, 9))
        ' The backend can spell a GOSUB dispatch as CALL, JMP or a table.
        ' Its source target is never ordinary entry. Generated continuation
        ' labels and the computed table's default route remain ordinary edges.
        If ControlSourceLabel(SymbolRow) Then Exit Sub
    End If
    If IsFallthrough Then FallenInto(TargetSlot) = 1
    ControlFlowQueue TargetSlot, Queue(), Reachable(), 1, Count, WorkLeft
End Sub

Function CollectHandlerFallthrough(Blocks() As CompilerControlBlock, ByVal BlockCount As LongInt, _
    Operations() As UByte, FallenInto() As UByte, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt Queue(), Reachable(), Count, ReadIndex, Slot, EdgeRow, PairRow, TargetSlot
    ReDim Queue(0 To BlockCount)
    ReDim Reachable(0 To BlockCount)
    ReDim FallenInto(0 To BlockCount)
    For Slot = 1 To BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Number(Blocks(Slot).RowIndex, 3) = 0 AndAlso _
           Schema27Number(Blocks(Slot).PhaseRow, 4) = 1 Then _
            ControlFlowQueue Slot, Queue(), Reachable(), 1, Count, WorkLeft
    Next Slot
    Do While ReadIndex < Count AndAlso WorkLeft >= 0
        Slot = Queue(ReadIndex): ReadIndex += 1
        If Blocks(Slot).Terminates OrElse Blocks(Slot).HasOpaqueFlow OrElse _
           Blocks(Slot).HasEmbeddedAssembly OrElse Blocks(Slot).KindText = "assembly" Then Continue Do
        ' Runtime/setjmp RETURN can look like an ordinary returning call in
        ' the C graph. Its accepted grammar dispatch closes this normal path.
        If Operations(Blocks(Slot).OwnerRow) = HANDLER_OPERATION_RETURN Then Continue Do
        If Blocks(Slot).KindText = "call" Then
            Dim As LongInt CalledRow = Schema27Find("T", Schema27Value(Blocks(Slot).NodeRow, 9))
            If Schema27Value(CalledRow, 18) = "runtime" AndAlso _
               Schema27Value(CalledRow, 15) = "fb_End" Then Continue Do
        End If
        If Blocks(Slot).EmbeddedTable > 0 Then
            QueueHandlerSuccessor Slot, Blocks(Slot).TableDefault, 0, Blocks(), _
                Operations(), Queue(), Reachable(), FallenInto(), Count, WorkLeft
            PairRow = Schema27Rows(Blocks(Slot).EmbeddedTable).WorkCount
            Do While PairRow > 0
                QueueHandlerSuccessor Slot, Schema27Rows(PairRow).WorkValue, 0, Blocks(), _
                    Operations(), Queue(), Reachable(), FallenInto(), Count, WorkLeft
                WorkLeft -= 1
                If WorkLeft < 0 Then Return 0
                PairRow = Schema27Rows(PairRow).WorkOrdinal
            Loop
        End If
        EdgeRow = Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            TargetSlot = Schema27Rows(EdgeRow).WorkValue
            Select Case Schema27Value(EdgeRow, 4)
            Case "fallthrough"
                If Blocks(Slot).EmbeddedTable = 0 Then _
                    QueueHandlerSuccessor Slot, TargetSlot, -1, Blocks(), _
                        Operations(), Queue(), Reachable(), FallenInto(), Count, WorkLeft
            Case "label", "conditional-label", "case-label", "default-label"
                QueueHandlerSuccessor Slot, TargetSlot, 0, Blocks(), _
                    Operations(), Queue(), Reachable(), FallenInto(), Count, WorkLeft
            End Select
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Loop
    Return (WorkLeft >= 0)
End Function

' -------------------------------------------------------------------------
' Verified context and atomic reporting
' -------------------------------------------------------------------------

Sub RunHandlerFallthroughChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 Then Exit Sub
    Dim As Integer CheckError = RuleIsEnabled("FBL-CF-004", "cf") OrElse RuleIsEnabled("FBL-ERR-006", "err")
    Dim As Integer CheckGosub = RuleIsEnabled("FBL-CF-006", "cf")
    If CheckError = 0 AndAlso CheckGosub = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: handler fallthrough requires complete compiler ownership for " + RootPath
        Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "statement-control-operations"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "lowered-ast"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: handler fallthrough requires accepted control operations for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As CompilerControlBlock Blocks()
    Dim As LongInt BlockCount, WorkLeft, Count, SymbolRow, SymbolId, StatementRow
    Dim As String FailureText
    Dim As UByte Operations(), Targets(), FallenInto(), Reported()
    Dim As ControlSymbolFinding Pending()
    If IndexCompilerControlFlow(Blocks(), BlockCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    If Schema27Count("ST") > CONTROL_SYMBOL_STATEMENT_LIMIT OrElse _
       Schema27Count("SOP") > CONTROL_SYMBOL_STATEMENT_LIMIT OrElse _
       IndexHandlerOperations(Operations(), WorkLeft) = 0 OrElse _
       IndexHandlerTargets(Blocks(), BlockCount, Operations(), Targets(), WorkLeft) = 0 OrElse _
       CollectHandlerFallthrough(Blocks(), BlockCount, Operations(), FallenInto(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: handler fallthrough inputs or work budget are incomplete for " + RootPath
        Exit Sub
    End If
    ReDim Reported(0 To FBLINT_MAX_SEMANTIC_SYMBOL_TYPES)
    ReDim Pending(0 To Schema27Count("ST") * 2 + 1)
    For Slot As LongInt = 1 To BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "handler fallthrough work budget exceeded": Exit For
        If FallenInto(Slot) = 0 OrElse Blocks(Slot).KindText <> "label" Then Continue For
        SymbolRow = Schema27Find("T", Schema27Value(Blocks(Slot).NodeRow, 9))
        If ControlSourceLabel(SymbolRow) = 0 Then Continue For
        SymbolId = Schema27Number(SymbolRow, 1)
        If SymbolId < 1 OrElse SymbolId > UBound(Targets) Then FailureText = "handler label identity exceeds budget": Exit For
        StatementRow = Blocks(Slot).OwnerRow
        Dim As LongInt EndingRow = Schema27Find("STE", Schema27Value(StatementRow, 1))
        If StatementRow = 0 OrElse Schema27Value(EndingRow, 2) <> "label" OrElse _
           Schema27Value(EndingRow, 3) <> "parsed" Then FailureText = "handler label lacks an accepted declaration": Exit For
        For RuleKind As Integer = 4 To 6 Step 2
            Dim As UByte TargetKind = IIf(RuleKind = 4, HANDLER_FALLTHROUGH_ERROR, HANDLER_FALLTHROUGH_GOSUB)
            If (RuleKind = 4 AndAlso CheckError = 0) OrElse (RuleKind = 6 AndAlso CheckGosub = 0) Then Continue For
            If (Targets(SymbolId) And TargetKind) <> 0 AndAlso (Reported(SymbolId) And TargetKind) = 0 Then
                If AddControlSymbolFinding(Pending(), Count, StatementRow, RuleKind, Schema27Value(SymbolRow, 2)) = 0 Then
                    FailureText = "handler fallthrough finding budget exceeded": Exit For
                End If
                Reported(SymbolId) Or= TargetKind
            End If
        Next RuleKind
        If Len(FailureText) Then Exit For
    Next Slot
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 AndAlso Count > 0 Then _
        DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If Count > 0 AndAlso Count > WorkLeft \ (CLngInt(FindingCount) + Count) Then
        RecordAnalysisFailure "fb-linter: handler fallthrough publication budget exceeded for " + RootPath
        Exit Sub
    End If
    Dim As String SitePath, MessageText, RuleId
    Dim As Integer SiteLine, SiteColumn
    For Slot As LongInt = 1 To Count
        If Pending(Slot).RuleKind = 4 Then
            RuleId = "FBL-CF-004"
            If RuleIsEnabled(RuleId, "cf") = 0 Then RuleId = "FBL-ERR-006"
            MessageText = "Compiler-selected error handler `"
        Else
            RuleId = "FBL-CF-006": MessageText = "Compiler-selected GOSUB target `"
        End If
        MessageText += Pending(Slot).NameText + "` has an incoming normal fallthrough path from its procedure entry."
        EmptyBodyReportSite RootPath, Pending(Slot).StatementRow, SitePath, SiteLine, SiteColumn
        If SiteLine = 0 Then MessageText += " Expanded label has no physical reporting range."
        Dim As String CategoryText = "cf"
        If RuleId = "FBL-ERR-006" Then CategoryText = "err"
        ConstantReportAt SitePath, SiteLine, SiteColumn, RuleId, MessageText, CategoryText
    Next Slot
End Sub

#EndIf
' end of fb_linter_handler_fallthrough_rules.bi
