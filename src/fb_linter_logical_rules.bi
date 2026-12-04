' Project: fb-linter logical expression checks
' File: fb_linter_logical_rules.bi
' Purpose: Review chained comparisons in the compiler's original operand graph.
' Responsibilities: Grouping boundaries, physical operator sites and atomic advice.
' This file intentionally does NOT tokenize source or reconstruct expressions.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_LOGICAL_RULES_BI
#Define FB_LINTER_LOGICAL_RULES_BI

' This pass owns its bounded index. Shared row keys, aliases and scratch remain
' unchanged on repeated queries. Keep only the first two sites per component.
Const LOGICAL_EXPRESSION_LIMIT As LongInt = 1000000

Type LogicalComparisonNode
    OperandRow As LongInt
    FirstSite As LongInt
    SecondSite As LongInt
    ComparisonCount As Integer
    HasParent As UByte
    Physical As UByte
End Type

Private Function LogicalComparisonOperator(ByRef OperatorText As String) As Integer
    Return Schema20Choice(OperatorText, _
        "|equal|not-equal|less-than|greater-than|less-or-equal|greater-or-equal|")
End Function

Private Function LogicalSiteBefore(ByVal FirstSite As LongInt, ByVal SecondSite As LongInt) As Integer
    If SecondSite = 0 Then Return -1
    If Schema27Number(FirstSite, 5) <> Schema27Number(SecondSite, 5) Then _
        Return (Schema27Number(FirstSite, 5) < Schema27Number(SecondSite, 5))
    Return (Schema27Number(FirstSite, 6) < Schema27Number(SecondSite, 6))
End Function

Private Sub LogicalRememberSite(ByRef Node As LogicalComparisonNode, ByVal SiteRow As LongInt)
    If SiteRow = 0 OrElse SiteRow = Node.FirstSite OrElse SiteRow = Node.SecondSite Then Exit Sub
    If LogicalSiteBefore(SiteRow, Node.FirstSite) Then
        Node.SecondSite = Node.FirstSite: Node.FirstSite = SiteRow
    ElseIf LogicalSiteBefore(SiteRow, Node.SecondSite) Then
        Node.SecondSite = SiteRow
    End If
End Sub

' Precedence differs between comparison operators. The outer comparison can
' precede its right operand's comparison in source. Mapped locations keep the
' advice on the second written operator for either association.
Private Function LogicalOperatorSite(ByVal OperandRow As LongInt, ByRef FailureText As String) As LongInt
    Dim As LongInt SiteRow = Schema27Find("LOC", "expression", Schema27Value(OperandRow, 1), "operator")
    If SiteRow = 0 OrElse Schema27Value(SiteRow, 11) <> "mapped" OrElse _
       Schema27Value(SiteRow, 4) <> Schema27Value(OperandRow, 6) Then
        FailureText = "comparison operator location is unavailable": Return 0
    End If
    For Offset As Integer = 0 To 3
        If Schema27Number(SiteRow, 5 + Offset) <> Schema27Number(OperandRow, 9 + Offset) Then
            FailureText = "comparison operator location disagrees with its parser receipt": Return 0
        End If
    Next Offset
    Dim As LongInt LineNumber = Schema27Number(SiteRow, 5), ColumnNumber = Schema27Number(SiteRow, 6)
    If LineNumber < 1 OrElse LineNumber > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnNumber < 0 OrElse ColumnNumber >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "comparison reporting coordinates exceed the supported range": Return 0
    End If
    Return SiteRow
End Function

Private Function LogicalSameFile(ByVal FirstSite As LongInt, ByVal SecondSite As LongInt) As Integer
    Dim As LongInt FirstSource = Schema27Find("SRC", Schema27Value(FirstSite, 4))
    Dim As LongInt SecondSource = Schema27Find("SRC", Schema27Value(SecondSite, 4))
    Return (FirstSource > 0 AndAlso SecondSource > 0 AndAlso _
        Schema27Value(FirstSource, 3) = Schema27Value(SecondSource, 3))
End Function

Private Function LogicalIndexComparisons(Nodes() As LogicalComparisonNode, ByRef MaxIdentity As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Schema27Count("E") > LOGICAL_EXPRESSION_LIMIT OrElse Schema27Count("EX") > LOGICAL_EXPRESSION_LIMIT Then
        FailureText = "comparison expression budget exceeded": Return 0
    End If
    Dim As String ActiveStatement = "0", TagText
    For RowIndex As LongInt = 1 To Schema27RowCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "comparison ownership work budget exceeded": Return 0
        TagText = Schema27Value(RowIndex, 0)
        Select Case TagText
        Case "ST": ActiveStatement = Schema27Value(RowIndex, 1)
        Case "STE": ActiveStatement = Schema27Value(Schema27Find("ST", Schema27Value(RowIndex, 1)), 2)
        Case "E"
            Dim As LongInt Identity = Schema27Number(RowIndex, 1)
            If Identity < 1 OrElse Identity > LOGICAL_EXPRESSION_LIMIT Then
                FailureText = "comparison expression identity exceeds the supported range": Return 0
            End If
            If Identity > MaxIdentity Then MaxIdentity = Identity
            If ActiveStatement <> "0" AndAlso Schema27Value(Schema27Find("OWN", "expression", _
                Schema27Value(RowIndex, 1)), 3) <> ActiveStatement Then
                FailureText = "comparison expression statement ownership is incomplete": Return 0
            End If
        End Select
    Next RowIndex
    WorkLeft -= MaxIdentity
    If WorkLeft < 0 Then FailureText = "comparison identity work budget exceeded": Return 0
    ReDim Nodes(0 To MaxIdentity)
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "comparison operand work budget exceeded": Return 0
        If Schema27Value(RowIndex, 2) = "binary" AndAlso LogicalComparisonOperator(Schema27Value(RowIndex, 3)) Then
            Dim As LongInt Identity = Schema27Number(RowIndex, 1)
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 1))
            If ExpressionRow = 0 OrElse Identity < 1 OrElse Identity > MaxIdentity Then
                FailureText = "comparison expression is missing": Return 0
            End If
            Dim As String KindText = Schema27Value(ExpressionRow, 11)
            ' Folding replaces the E opcode with CONST. EX retains the original
            ' built-in comparison. An overloaded operator has a separate meaning.
            If KindText = "builtin" OrElse (KindText = "none" AndAlso _
                Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_CONST) Then
                With Nodes(Identity)
                    .OperandRow = RowIndex: .ComparisonCount = 1
                    .Physical = (Schema27Number(ExpressionRow, 2) = 1 AndAlso Schema27Number(RowIndex, 7) = 1)
                    If .Physical Then
                        .FirstSite = LogicalOperatorSite(RowIndex, FailureText)
                        If .FirstSite = 0 Then Return 0
                    End If
                End With
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function LogicalCollectComparisons(Nodes() As LogicalComparisonNode, ByVal MaxIdentity As LongInt, _
    Pending() As FormalSpanFinding, ByRef PendingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ' Parser children precede their parent identity. Combine each ungrouped
    ' component without recursion. Groups, casts and other operators stop it.
    For Identity As LongInt = 1 To MaxIdentity
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "comparison graph work budget exceeded": Return 0
        If Nodes(Identity).OperandRow = 0 Then Continue For
        Dim As LongInt OwnerRow = Schema27Find("OWN", "expression", LTrim(Str(Identity)))
        For FieldIndex As Integer = 4 To 5
            Dim As LongInt ChildId = Schema27Number(Nodes(Identity).OperandRow, FieldIndex)
            If ChildId < 1 OrElse ChildId >= Identity Then
                FailureText = "comparison operand identity is invalid": Return 0
            End If
            Dim As LongInt ChildOwner = Schema27Find("OWN", "expression", LTrim(Str(ChildId)))
            If Schema27Value(OwnerRow, 3) <> Schema27Value(ChildOwner, 3) Then
                FailureText = "comparison operand belongs to a different statement": Return 0
            End If
            If Nodes(ChildId).OperandRow = 0 Then Continue For
            Nodes(ChildId).HasParent = 1
            If Nodes(ChildId).Physical = 0 Then Nodes(Identity).Physical = 0
            If Nodes(Identity).Physical Then
                If LogicalSameFile(Nodes(Identity).FirstSite, Nodes(ChildId).FirstSite) = 0 Then
                    FailureText = "comparison component crosses physical sources": Return 0
                End If
            End If
            Nodes(Identity).ComparisonCount = 2
            LogicalRememberSite Nodes(Identity), Nodes(ChildId).FirstSite
            LogicalRememberSite Nodes(Identity), Nodes(ChildId).SecondSite
        Next FieldIndex
    Next Identity
    ReDim Pending(0 To 31)
    For Identity As LongInt = 1 To MaxIdentity
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "comparison finding work budget exceeded": Return 0
        With Nodes(Identity)
            ' A nonphysical parent vetoes the whole component. A plain child
            ' fragment cannot bypass the existing macro-origin boundary.
            If .ComparisonCount < 2 OrElse .HasParent OrElse .Physical = 0 Then Continue For
            Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(.SecondSite, 4))
            Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
            If .SecondSite = 0 OrElse FileRow = 0 Then
                FailureText = "comparison physical reporting source is missing": Return 0
            End If
            Dim As String SourcePath = Schema27Value(FileRow, 2)
            WorkLeft -= Len(SourcePath) + SizeOf(FormalSpanFinding)
            If WorkLeft < 0 Then FailureText = "comparison finding storage budget exceeded": Return 0
            If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
            Pending(PendingCount).Path = SourcePath
            Pending(PendingCount).LineNumber = CInt(Schema27Number(.SecondSite, 5))
            Pending(PendingCount).ColumnNumber = CInt(Schema27Number(.SecondSite, 6) + 1)
            PendingCount += 1
        End With
    Next Identity
    Return -1
End Function

Sub RunLogicalExpressionRuleChecks(ByRef RootPath As String)
    If RuleIsEnabled("FBL-BOOL-013", "bool") = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 Then
        FailureText = "comparison chains require a complete current compiler model"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "typed-source-expressions"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-expression-origins"), 3) <> "available" Then
                FailureText = "comparison chain operands are unavailable in this compiler export": Exit For
            End If
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    If Schema27Count("E") > LOGICAL_EXPRESSION_LIMIT OrElse Schema27Count("EX") > LOGICAL_EXPRESSION_LIMIT Then
        RecordAnalysisFailure "fb-linter: comparison expression budget exceeded for " + RootPath: Exit Sub
    End If
    ' The full operand capability is partial. Require exact EX coverage of
    ' physical built-in O records rather than claiming every AST node is covered.
    If BooleanComparisonReceiptsComplete(FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LogicalComparisonNode Nodes()
    Dim As FormalSpanFinding Pending()
    Dim As LongInt MaxIdentity, PendingCount, WorkLeft = FormalSpanWorkBudget()
    If LogicalIndexComparisons(Nodes(), MaxIdentity, WorkLeft, FailureText) Then _
        LogicalCollectComparisons Nodes(), MaxIdentity, Pending(), PendingCount, WorkLeft, FailureText
    Erase Nodes
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), FileRow = Schema27First("FILE"), ByteCount
    Dim As Integer FileCount
    Do While FileRow > 0 AndAlso Len(FailureText) = 0 AndAlso PendingCount > 0
        If VerifyFormalSpanFile(FileRow, VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Exit Do
        FileRow = Schema27Rows(FileRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-BOOL-013", CategoryText = "bool"
    Dim As String MessageText = "Chained comparisons compare a comparison result with another value; use separate comparisons joined with AndAlso, or parentheses to document the intended Boolean-to-value comparison."
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: comparison finding publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText, CategoryText
    Next Slot
End Sub

#EndIf
' end of fb_linter_logical_rules.bi
