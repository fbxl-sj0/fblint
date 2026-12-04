' Project: fb-linter compiler-owned Boolean readability
' File: fb_linter_boolean_grouping.bi
' Purpose: Review ungrouped adjacency between native logical AND/OR families.
' Responsibilities: Exact parser edges, normalized truth domains and atomic sites.
' This file intentionally does NOT reorder evaluation or replace eager operators.
#Ifndef FB_LINTER_BOOLEAN_GROUPING_BI
#Define FB_LINTER_BOOLEAN_GROUPING_BI

Const BOOLEAN_GROUPING_WORK_LIMIT As LongInt = 32000000
Const BOOLEAN_GROUPING_SITE_LIMIT As LongInt = 250000

' One synchronous root owns both caches. States are unseen, visiting, false
' and true. The explicit stack avoids recursion limits for long written chains.
Type BooleanGroupingTruthCache
    States(Any) As UByte
    Stack(Any) As Long
End Type

' -------------------------------------------------------------------------
' Compiler-proven normalized truth, kept separate from integer bit masks
' -------------------------------------------------------------------------

Private Function BooleanGroupingPush(ByVal RowIndex As LongInt, ByRef Cache As BooleanGroupingTruthCache, _
    ByRef Count As LongInt, ByRef FailureText As String) As Integer
    If RowIndex < 1 OrElse RowIndex > UBound(Cache.States) OrElse Cache.States(RowIndex) = 1 Then
        FailureText = "Boolean grouping truth graph is missing or cyclic": Return 0
    End If
    If Cache.States(RowIndex) > 1 Then Return -1
    If Count > UBound(Cache.Stack) Then ReDim Preserve Cache.Stack(0 To (UBound(Cache.Stack) + 1) * 2 - 1)
    Cache.Stack(Count) = CLng(RowIndex): Count += 1
    Return -1
End Function

Private Function BooleanGroupingTruth(ByVal ExpressionRow As LongInt, ByRef Cache As BooleanGroupingTruthCache, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Count
    If BooleanGroupingPush(ExpressionRow, Cache, Count, FailureText) = 0 Then Return 0
    Do While Count > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "Boolean grouping truth budget exceeded": Return 0
        Dim As LongInt RowIndex = Cache.Stack(Count - 1)
        If Cache.States(RowIndex) > 1 Then Count -= 1: Continue Do
        Dim As SemanticExpressionFact Fact
        If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 Then
            FailureText = "Boolean grouping truth type is unavailable": Return 0
        End If
        Dim As LongInt OperatorRow = Fact.OperatorRow
        Dim As String FamilyText = Schema27Value(OperatorRow, 2), OperatorText = Schema27Value(OperatorRow, 3)
        If Cache.States(RowIndex) = 0 Then
            If (Fact.Primitive = "boolean" AndAlso Fact.PointerDepth = 0) OrElse _
               (BooleanAlgebraBuiltin(RowIndex) AndAlso FamilyText = "binary" AndAlso _
                (BooleanModelRelation(OperatorText) OrElse OperatorText = "logical-and" OrElse OperatorText = "logical-or")) Then
                Cache.States(RowIndex) = 3: Count -= 1: Continue Do
            End If
            If FamilyText <> "group" AndAlso (BooleanAlgebraBuiltin(RowIndex) = 0 OrElse _
               Not((FamilyText = "unary" AndAlso OperatorText = "not") OrElse _
                   (FamilyText = "binary" AndAlso (OperatorText = "and" OrElse OperatorText = "or")))) Then
                Cache.States(RowIndex) = 2: Count -= 1: Continue Do
            End If
            Cache.States(RowIndex) = 1
            If FamilyText = "binary" Then
                Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperatorRow, 5))
                If BooleanGroupingPush(RightRow, Cache, Count, FailureText) = 0 Then Return 0
            End If
            Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperatorRow, 4))
            If BooleanGroupingPush(LeftRow, Cache, Count, FailureText) = 0 Then Return 0
        Else
            Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperatorRow, 4))
            Dim As Integer KnownTruth = (Cache.States(LeftRow) = 3)
            If FamilyText = "binary" Then
                Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperatorRow, 5))
                KnownTruth And= (Cache.States(RightRow) = 3)
            End If
            Cache.States(RowIndex) = IIf(KnownTruth, 3, 2): Count -= 1
        End If
    Loop
    Return (Cache.States(ExpressionRow) = 3)
End Function

Private Function BooleanGroupingFamily(ByRef Fact As SemanticExpressionFact, ByRef Cache As BooleanGroupingTruthCache, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Fact.OperatorRow = 0 OrElse BooleanAlgebraBuiltin(Fact.RowIndex) = 0 OrElse _
       Schema27Value(Fact.OperatorRow, 2) <> "binary" Then Return 0
    Dim As String OperatorText = Schema27Value(Fact.OperatorRow, 3)
    Select Case OperatorText
    Case "logical-and": Return 1
    Case "logical-or": Return 2
    Case "and", "or"
        If BooleanGroupingTruth(Fact.RowIndex, Cache, WorkLeft, FailureText) = 0 Then Return 0
        Return IIf(OperatorText = "and", 1, 2)
    End Select
    Return 0
End Function

' -------------------------------------------------------------------------
' Original adjacency and complete, source-verified publication
' -------------------------------------------------------------------------

Sub RunBooleanGroupingChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-BOOL-026", "bool") = 0 Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse Schema27FactsComplete = 0 Then
        FailureText = "Boolean grouping requires a complete current compiler model"
    Else
        Dim As String Features(0 To 3) = {"parsed-expression-origins", "parsed-macro-expressions", _
            "source-assignment-inputs", "parsed-expression-input-coverage"}
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            For Slot As Integer = 0 To 3
                If ExpressionReceiptCapability(ModuleOrdinal, Features(Slot)) = 0 Then
                    FailureText = "Boolean grouping requires complete original expression coverage": Exit For
                End If
            Next Slot
            If Len(FailureText) Then Exit For
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt WorkLeft = BOOLEAN_GROUPING_WORK_LIMIT, ByteCount, PendingCount
    Dim As BooleanGroupingTruthCache Cache
    ReDim Cache.States(0 To Schema27RowCount): ReDim Cache.Stack(0 To 63)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "Boolean grouping traversal budget exceeded": Exit Do
        Dim As String OperatorText = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 2) = "binary" AndAlso _
           Schema20Choice(OperatorText, "|and|or|logical-and|logical-or|") Then
            Dim As SemanticExpressionFact Fact
            Dim As SemanticExpressionOperation Operation
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 OrElse _
               SemanticExpressionGetOperation(Fact, Operation) = 0 Then
                FailureText = "Boolean grouping original operands are missing": Exit Do
            End If
            Dim As Integer Family = BooleanGroupingFamily(Fact, Cache, WorkLeft, FailureText)
            If Len(FailureText) Then Exit Do
            If Family > 0 Then
                Dim As Integer LeftFamily = BooleanGroupingFamily(Operation.OriginalLeft, Cache, WorkLeft, FailureText)
                Dim As Integer RightFamily = BooleanGroupingFamily(Operation.OriginalRight, Cache, WorkLeft, FailureText)
                If Len(FailureText) Then Exit Do
                ' Group/cast nodes are not transparent here. Only the written
                ' parser edge establishes ungrouped adjacency. Short-circuit
                ' ANDALSO/ORELSE share a tier in FBC, unlike Python's and/or.
                If (LeftFamily > 0 AndAlso LeftFamily <> Family) OrElse (RightFamily > 0 AndAlso RightFamily <> Family) Then
                    If Fact.StatementRow = 0 OrElse Schema27ParsedExpressionInputs(Fact.StatementRow) = 0 Then
                        FailureText = "Boolean grouping statement input closure is unavailable": Exit Do
                    End If
                    Dim As Integer Compound = PrecedenceCompoundOperation(Fact, Operation, WorkLeft, FailureText)
                    If Len(FailureText) Then Exit Do
                    If Compound = 0 Then
                        If PendingCount >= BOOLEAN_GROUPING_SITE_LIMIT Then FailureText = "Boolean grouping site limit exceeded": Exit Do
                        Dim As SemanticExpressionOrigin Origin
                        If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 Then
                            FailureText = "Boolean grouping reporting origin is unavailable": Exit Do
                        End If
                        If Origin.LineNumber < 1 OrElse Origin.LineNumber > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
                           Origin.ColumnNumber < 1 OrElse Origin.ColumnNumber > CONSTRUCT_METRIC_POSITION_LIMIT Then
                            FailureText = "Boolean grouping reporting coordinates are invalid": Exit Do
                        End If
                        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                        Pending(PendingCount).Path = Origin.Path
                        Pending(PendingCount).LineNumber = CInt(Origin.LineNumber)
                        Pending(PendingCount).ColumnNumber = CInt(Origin.ColumnNumber)
                        WorkLeft -= Len(Origin.Path) + SizeOf(FormalSpanFinding): PendingCount += 1
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If PendingCount > 0 AndAlso Len(FailureText) = 0 Then _
        DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    If WorkLeft < 0 Then FailureText = "Boolean grouping work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-BOOL-026"
    Dim As String MessageText = "Built-in logical AND/OR families are mixed without explicit grouping; parenthesize the existing evaluation order. Preserve eager and short-circuit behavior."
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            With Pending(Slot)
                If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
            End With
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: Boolean grouping publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "bool"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_boolean_grouping.bi
