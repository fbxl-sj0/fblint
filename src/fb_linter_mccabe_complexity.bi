' Project: fb-linter native source decision metrics
' File: fb_linter_mccabe_complexity.bi
' Purpose: Apply the C901 source decision convention to native routine facts.
' Responsibilities: IF arms, CASE clauses, loops and computed dispatch targets.
' This file intentionally does NOT count Boolean operands or backend branches.
#Ifndef FB_LINTER_MCCABE_COMPLEXITY_BI
#Define FB_LINTER_MCCABE_COMPLEXITY_BI

Const MCCABE_ON_STATEMENT_LIMIT As LongInt = CONSTRUCT_METRIC_BLOCK_LIMIT

Type RoutinePolicyOnDecision
    StatementId As LongInt
    MetricSlot As Long
    TableId As LongInt
    TargetCount As LongInt
    HasOperation As Integer
    IsDispatch As Integer
End Type

Private Function RoutinePolicyOnSlot(Inputs() As RoutinePolicyOnDecision, ByVal Count As LongInt, _
    ByVal StatementId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt First = 1, Last = Count
    Do While First <= Last
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt Middle = First + (Last - First) \ 2
        If Inputs(Middle).StatementId = StatementId Then Return Middle
        If Inputs(Middle).StatementId < StatementId Then First = Middle + 1 Else Last = Middle - 1
    Loop
    Return 0
End Function

' The accepted shared reader has already closed the IF and CASE receipts.
' Query those rows directly instead of constructing another full arm index.
' Ruff's C901 counts source decisions, including unreachable arms. Boolean
' operators, constant folding and the backend's comparison strategy do not
' change this count. CASE ELSE is the native irrefutable final arm.
Function RoutinePolicyCountMcCabe(Metrics() As RoutinePolicyMetric, ProcedureSlots() As Long, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema20Choice(Schema27Value(RowIndex, 5), "|for|do|while|") Then
            Dim As LongInt OwnerId = Schema27Number(RowIndex, 4)
            If OwnerId > 0 AndAlso OwnerId <= UBound(ProcedureSlots) Then
                Dim As Long Slot = ProcedureSlots(OwnerId)
                If Slot > 0 Then Metrics(Slot).Complexity += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "symbol" Then
            Dim As String KeyText = Schema27Value(RowIndex, 3)
            Dim As Integer Decision = 0
            If Left(KeyText, 7) = "if-arm:" Then
                Decision = Schema20Choice(FblintTsvField(Schema27Value(RowIndex, 4), 0), "|then|elseif|")
            ElseIf Left(KeyText, 19) = "select-case-clause:" Then
                Decision = (FblintTsvField(Schema27Value(RowIndex, 4), 2) = "0")
            End If
            If Decision Then
                Dim As LongInt OwnerId = Schema27Number(RowIndex, 2)
                If OwnerId > 0 AndAlso OwnerId <= UBound(ProcedureSlots) Then
                    Dim As Long Slot = ProcedureSlots(OwnerId)
                    If Slot > 0 Then Metrics(Slot).Complexity += 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    ' ON dispatch has no Python syntax counterpart. The native parser builds
    ' one contiguous jump table, with an out-of-range fallthrough. Each table
    ' entry contributes one source choice, like a non-default CASE clause.
    ' Keep only ON statements here, rather than another model-row-sized array.
    Dim As RoutinePolicyOnDecision Inputs()
    ReDim Inputs(0 To 15)
    Dim As LongInt Count
    Dim As String KeywordNames()
    WorkLeft -= Schema27Count("T"): If WorkLeft < 0 Then Return 0
    If EmptyBodyKeywordNames(KeywordNames()) = 0 Then FailureText = "McCabe source keyword identities are unavailable": Return 0
    Dim As Integer HasOnKeyword
    For Token As LongInt = 0 To UBound(KeywordNames)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If KeywordNames(Token) = "ON" Then HasOnKeyword = -1
    Next Token
    If HasOnKeyword = 0 Then FailureText = "McCabe ON keyword identity is unavailable": Return 0
    ' An available operation capability alone does not close missing SOP rows.
    ' Start from the compiler's ON statement token, then require exactly one
    ' matching operation. No physical or macro replacement text is parsed.
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If EmptyBodyKeyword(RowIndex, KeywordNames()) = "ON" Then
            Dim As LongInt StatementId = Schema27Number(RowIndex, 1)
            Dim As LongInt OwnerId = Schema27Number(RowIndex, 4)
            If OwnerId > 0 AndAlso OwnerId <= UBound(ProcedureSlots) Then
                Dim As Long Slot = ProcedureSlots(OwnerId)
                If Slot > 0 Then
                    If StatementId <= Inputs(Count).StatementId Then FailureText = "McCabe ON statement order is incomplete": Return 0
                    If Count >= MCCABE_ON_STATEMENT_LIMIT Then FailureText = "McCabe ON statement limit exceeded": Return 0
                    Count += 1
                    If Count > UBound(Inputs) Then ReDim Preserve Inputs(0 To (UBound(Inputs) + 1) * 2 - 1)
                    Inputs(Count).StatementId = StatementId: Inputs(Count).MetricSlot = Slot
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("SOP")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String OperationText = Schema27Value(RowIndex, 2)
        If Schema20Choice(OperationText, "|on-goto|on-gosub|on-error-set|on-error-clear|") Then
            Dim As LongInt StatementId = Schema27Number(RowIndex, 1)
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 1))
            Dim As LongInt OwnerId = Schema27Number(StatementRow, 4)
            If OwnerId > 0 AndAlso OwnerId <= UBound(ProcedureSlots) AndAlso ProcedureSlots(OwnerId) > 0 Then
                Dim As LongInt Slot = RoutinePolicyOnSlot(Inputs(), Count, StatementId, WorkLeft)
                If WorkLeft < 0 Then Return 0
                If Slot = 0 Then FailureText = "McCabe ON operation lacks its source header": Return 0
                With Inputs(Slot)
                    If .HasOperation Then FailureText = "McCabe ON operation is duplicated": Return 0
                    .HasOperation = -1
                    .IsDispatch = Schema20Choice(OperationText, "|on-goto|on-gosub|")
                End With
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Count = 0 Then Return -1
    RowIndex = Schema27First("J")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String NodeText = Schema27Value(RowIndex, 1)
        Dim As LongInt OwnerRow = Schema27Find("OWN", "node", NodeText)
        Dim As LongInt Slot = RoutinePolicyOnSlot(Inputs(), Count, Schema27Number(OwnerRow, 3), WorkLeft)
        If WorkLeft < 0 Then Return 0
        If Slot > 0 Then
            With Inputs(Slot)
                If .HasOperation = 0 OrElse .IsDispatch = 0 Then FailureText = "McCabe ON table lacks a dispatch operation": Return 0
                Dim As LongInt NodeId = Schema27Number(RowIndex, 1)
                If .TableId = 0 Then .TableId = NodeId
                If .TableId <> NodeId OrElse Schema27Number(RowIndex, 2) <> .TargetCount OrElse _
                    Schema27Value(RowIndex, 3) <> LTrim(Str(.TargetCount)) Then _
                    FailureText = "McCabe ON target ownership is incomplete": Return 0
                .TargetCount += 1
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To Count
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With Inputs(Slot)
            If .HasOperation = 0 Then FailureText = "McCabe ON source operation is unavailable": Return 0
            If .IsDispatch = 0 Then Continue For
            ' FB_MAXGOTBITEMS is 64 in the native parser. The model reader also
            ' validates its table and edge records before this consumer runs.
            If .TableId = 0 OrElse .TargetCount < 1 OrElse .TargetCount > 64 Then _
                FailureText = "McCabe ON target count is unavailable": Return 0
            Dim As String NodeText = LTrim(Str(.TableId))
            If Schema27Property(NodeText, "kind") <> "jump-table" OrElse _
                Schema27Property(NodeText, "jump-bias") <> "1" OrElse _
                Schema27Property(NodeText, "jump-span") <> LTrim(Str(.TargetCount - 1)) Then _
                FailureText = "McCabe ON table shape is unavailable": Return 0
            Metrics(.MetricSlot).Complexity += .TargetCount
        End With
    Next Slot
    Return -1
End Function

Sub RunMcCabeComplexityChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-DESIGN-025"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "design") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: McCabe source decisions require an accepted compiler model for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 3) = {"if-arm-inputs", "select-case-inputs", "lowered-ast", "statement-control-operations"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: McCabe source decisions require " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    RoutinePolicyRunCore RootPath, -1, RuleId
End Sub
#EndIf
' end of fb_linter_mccabe_complexity.bi
