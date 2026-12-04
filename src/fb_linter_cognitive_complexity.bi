' Project: fb-linter cognitive complexity policy
' File: fb_linter_cognitive_complexity.bi
' Purpose: Compute the pinned clang-tidy cognitive complexity metric.
' Responsibilities: B1 increments, B2 nesting and B3 nesting penalties for
' compiler-owned FreeBASIC procedures and original expression trees.
' This file intentionally does NOT replace branch complexity, count inactive
' preprocessing, infer recursion cycles or rewrite control flow.

#Ifndef FB_LINTER_COGNITIVE_COMPLEXITY_BI
#Define FB_LINTER_COGNITIVE_COMPLEXITY_BI

Const COGNITIVE_COMPLEXITY_RULE As String = "FBL-DESIGN-023"
Const COGNITIVE_COMPLEXITY_CATEGORY As String = "design"
Const COGNITIVE_COMPLEXITY_FINDING_LIMIT As LongInt = 4096

Type CognitiveComplexityMetric
    RootRow As LongInt
    Total As LongInt
End Type

' -------------------------------------------------------------------------
' Compiler-owned nesting and procedure identity
' -------------------------------------------------------------------------

Private Function CognitiveNestingKind(ByRef KindText As String) As Integer
    Return Schema20Choice(KindText, "|if|select|for|while|do|") <> 0
End Function

Private Function CognitiveMacroConstruct(ByVal BlockRow As LongInt) As Integer
    If BlockRow < 1 Then Return 0
    Return Schema27Find("MR", "construct", Schema27Value(BlockRow, 1), "start") > 0
End Function

Private Function CognitiveMacroStatement(ByVal StatementRow As LongInt) As Integer
    If StatementRow < 1 Then Return 0
    Return Schema27Find("MR", "statement", Schema27Value(StatementRow, 1), "start") > 0
End Function

Private Function CognitiveMacroExpression(ByVal ExpressionRow As LongInt) As Integer
    If ExpressionRow < 1 Then Return 0
    Return Schema27Find("MR", "expression", Schema27Value(ExpressionRow, 1), "start") > 0
End Function

Private Function CognitiveStatementIgnored(ByVal StatementRow As LongInt, _
    IgnoredBlocks() As UByte) As Integer
    If Options.CognitiveComplexityIgnoreMacros = 0 Then Return 0
    If StatementRow < 1 OrElse StatementRow > Schema27RowCount Then Return 0
    If CognitiveMacroStatement(StatementRow) Then Return -1
    Dim As LongInt ParentRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
    If ParentRow < 1 OrElse ParentRow > UBound(IgnoredBlocks) Then Return 0
    Return IgnoredBlocks(ParentRow) <> 0
End Function

Private Function CognitiveExpressionIgnored(ByVal ExpressionRow As LongInt, _
    ByVal StatementRow As LongInt, IgnoredBlocks() As UByte) As Integer
    If Options.CognitiveComplexityIgnoreMacros = 0 Then Return 0
    If CognitiveMacroExpression(ExpressionRow) Then Return -1
    Return CognitiveStatementIgnored(StatementRow, IgnoredBlocks())
End Function

Private Function CognitiveProcedureSlot(ByVal StatementRow As LongInt, _
    ProcedureSlots() As Long) As Long
    If StatementRow < 1 OrElse StatementRow > Schema27RowCount Then Return 0
    Dim As LongInt ProcedureId = EnumCanonicalSymbolId(Schema27Number(StatementRow, 4))
    If ProcedureId < 1 OrElse ProcedureId > UBound(ProcedureSlots) Then Return 0
    Return ProcedureSlots(ProcedureId)
End Function

Private Function CognitiveIndexBlocks(Metrics() As CognitiveComplexityMetric, _
    ByRef MetricCount As LongInt, ProcedureSlots() As Long, _
    BlockProcedures() As Long, BlockNesting() As Long, BlockInside() As Long, _
    HeaderBlocks() As Long, IgnoredBlocks() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt BlockCount = Schema27Count("BLK")
    If BlockCount > CONSTRUCT_METRIC_BLOCK_LIMIT Then _
        FailureText = "cognitive complexity block limit exceeded": Return 0
    ReDim Metrics(0 To BlockCount), ProcedureSlots(0 To UBound(ContractSymbols))
    ReDim BlockProcedures(0 To Schema27RowCount), BlockNesting(0 To Schema27RowCount)
    ReDim BlockInside(0 To Schema27RowCount), HeaderBlocks(0 To Schema27RowCount)
    ReDim IgnoredBlocks(0 To Schema27RowCount)
    MetricCount = 0

    Dim As LongInt RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KindText = Schema27Value(RowIndex, 5)
        Dim As LongInt ParentRow = Schema27Find("BLK", Schema27Value(RowIndex, 2))
        If KindText = "procedure" Then
            Dim As LongInt ProcedureId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 4))
            If ProcedureId < 1 OrElse ProcedureId > UBound(ProcedureSlots) OrElse _
               ProcedureSlots(ProcedureId) <> 0 Then _
                FailureText = "cognitive complexity procedure owner is invalid": Return 0
            MetricCount += 1
            Metrics(MetricCount).RootRow = RowIndex
            ProcedureSlots(ProcedureId) = MetricCount
            BlockProcedures(RowIndex) = MetricCount
        Else
            If ParentRow < 1 OrElse ParentRow > Schema27RowCount OrElse _
               BlockProcedures(ParentRow) = 0 Then _
                FailureText = "cognitive complexity block parent is invalid": Return 0
            Dim As Long Slot = BlockProcedures(ParentRow)
            BlockProcedures(RowIndex) = Slot
            BlockNesting(RowIndex) = BlockInside(ParentRow)
            IgnoredBlocks(RowIndex) = IgnoredBlocks(ParentRow)
            If Options.CognitiveComplexityIgnoreMacros AndAlso _
               CognitiveMacroConstruct(RowIndex) Then IgnoredBlocks(RowIndex) = 1
            If CognitiveNestingKind(KindText) AndAlso IgnoredBlocks(RowIndex) = 0 Then
                Metrics(Slot).Total += 1 + BlockNesting(RowIndex)
                BlockInside(RowIndex) = BlockNesting(RowIndex) + 1
            Else
                BlockInside(RowIndex) = BlockNesting(RowIndex)
            End If
        End If
        Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
        If HeaderRow > 0 Then HeaderBlocks(HeaderRow) = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' IF arms, IIf expressions and logical operator sequences
' -------------------------------------------------------------------------

Private Function CognitiveExpressionParents(Parents() As Long, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Parents(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        For FieldIndex As Integer = 4 To 5
            Dim As LongInt ChildRow = Schema27Find("E", Schema27Value(RowIndex, FieldIndex))
            If ChildRow > 0 Then
                If Parents(ChildRow) <> 0 AndAlso Parents(ChildRow) <> _
                   Schema27Find("E", Schema27Value(RowIndex, 1)) Then _
                    FailureText = "cognitive expression has conflicting parents": Return 0
                Parents(ChildRow) = Schema27Find("E", Schema27Value(RowIndex, 1))
            End If
        Next FieldIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Optional captures can introduce several snapshots of the same IIf.
    ' Only the original snapshot owns original-iif-inputs, so recognize the
    ' native node class along the whole alias chain. These links establish
    ' parentage without counting snapshots as additional conditionals.
    ' Do not cross into CALL snapshots: calls reset logical sequences.
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "expression" AndAlso _
           Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "parsed-expression-source" Then
            Dim As LongInt ParentRow = Schema27Find("E", Schema27Value(RowIndex, 2))
            Dim As LongInt ChildRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            If ChildRow > 0 AndAlso Schema27Number(ChildRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
                If ParentRow = 0 Then _
                    FailureText = "cognitive IIf source alias is invalid": Return 0
                If Schema27Number(ParentRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_IIF AndAlso _
                   Parents(ChildRow) = 0 Then Parents(ChildRow) = ParentRow
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function CognitiveExpressionNesting(ByVal ExpressionRow As LongInt, _
    Parents() As Long, IifExpressions() As UByte, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt ResultValue, ParentRow = Parents(ExpressionRow)
    For Depth As Integer = 0 To 128
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If ParentRow = 0 Then Return ResultValue
        If ParentRow < 1 OrElse ParentRow > UBound(Parents) Then WorkLeft = -1: Return 0
        If IifExpressions(ParentRow) Then ResultValue += 1
        ParentRow = Parents(ParentRow)
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function CognitiveStatementNesting(ByVal StatementRow As LongInt, _
    BlockInside() As Long, HeaderBlocks() As Long) As LongInt
    Dim As LongInt ParentRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
    Dim As LongInt ResultValue
    If ParentRow > 0 AndAlso ParentRow <= UBound(BlockInside) Then _
        ResultValue = BlockInside(ParentRow)
    Dim As LongInt HeaderBlock = HeaderBlocks(StatementRow)
    If HeaderBlock > 0 Then
        Dim As String KindText = Schema27Value(HeaderBlock, 5)
        If KindText <> "if" AndAlso CognitiveNestingKind(KindText) Then ResultValue += 1
    End If
    Return ResultValue
End Function

Private Function CognitiveAddExpressions(Metrics() As CognitiveComplexityMetric, _
    ProcedureSlots() As Long, BlockInside() As Long, HeaderBlocks() As Long, _
    IgnoredBlocks() As UByte, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As IifExpressionInput IifInputs()
    Dim As LongInt IifCount
    If IndexIifExpressionInputs(IifInputs(), IifCount) = 0 Then _
        FailureText = "cognitive IIf input index is incomplete": Return 0
    Dim As UByte IifExpressions(0 To Schema27RowCount)
    For Slot As LongInt = 1 To IifCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With IifInputs(Slot)
            IifExpressions(.ExpressionRow) = 1
        End With
    Next Slot
    Dim As Long Parents()
    If CognitiveExpressionParents(Parents(), WorkLeft, FailureText) = 0 Then Return 0
    For Slot As LongInt = 1 To IifCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With IifInputs(Slot)
            Dim As LongInt Children(0 To 2) = {.ConditionRow, .TrueRow, .FalseRow}
            For ChildSlot As Integer = 0 To 2
                If Parents(Children(ChildSlot)) <> 0 AndAlso _
                   Parents(Children(ChildSlot)) <> .ExpressionRow Then _
                    FailureText = "cognitive IIf input has conflicting parent": Return 0
                Parents(Children(ChildSlot)) = .ExpressionRow
            Next ChildSlot
        End With
    Next Slot
    For Slot As LongInt = 1 To IifCount
        With IifInputs(Slot)
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find( _
                "OWN", "expression", Schema27Value(.ExpressionRow, 1)), 3))
            Dim As Long ProcedureSlot = CognitiveProcedureSlot(StatementRow, ProcedureSlots())
            If ProcedureSlot = 0 Then FailureText = "cognitive IIf owner is invalid": Return 0
            If CognitiveExpressionIgnored(.ExpressionRow, StatementRow, _
               IgnoredBlocks()) Then Continue For
            Dim As LongInt Nesting = CognitiveStatementNesting(StatementRow, _
                BlockInside(), HeaderBlocks())
            Nesting += CognitiveExpressionNesting(.ExpressionRow, Parents(), _
                IifExpressions(), WorkLeft)
            If WorkLeft < 0 Then Return 0
            Metrics(ProcedureSlot).Total += 1 + Nesting
        End With
    Next Slot

    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String OperationText = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 2) = "binary" AndAlso _
           Schema20Choice(OperationText, "|logical-and|logical-or|") Then
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 1))
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find( _
                "OWN", "expression", Schema27Value(ExpressionRow, 1)), 3))
            If CognitiveExpressionIgnored(ExpressionRow, StatementRow, _
               IgnoredBlocks()) Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            Dim As LongInt ParentRow = Parents(ExpressionRow)
            Dim As String ParentOperation
            For Depth As Integer = 0 To 128
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                If ParentRow = 0 Then Exit For
                Dim As LongInt ParentOperand = Schema27Find("EX", Schema27Value(ParentRow, 1))
                If ParentOperand > 0 AndAlso Schema27Value(ParentOperand, 2) = "binary" AndAlso _
                   Schema20Choice(Schema27Value(ParentOperand, 3), "|logical-and|logical-or|") Then
                    ParentOperation = Schema27Value(ParentOperand, 3): Exit For
                End If
                ParentRow = Parents(ParentRow)
            Next Depth
            If Len(ParentOperation) = 0 OrElse ParentOperation <> OperationText Then
                Dim As Long ProcedureSlot = CognitiveProcedureSlot(StatementRow, ProcedureSlots())
                If ProcedureSlot = 0 Then FailureText = "cognitive logical owner is invalid": Return 0
                Metrics(ProcedureSlot).Total += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Atomic routine totals
' -------------------------------------------------------------------------

Sub RunCognitiveComplexityChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(COGNITIVE_COMPLEXITY_RULE, COGNITIVE_COMPLEXITY_CATEGORY) = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: cognitive complexity requires complete compiler facts for " + RootPath
        Exit Sub
    End If
    Dim As String Capabilities(0 To 4) = {"if-arm-inputs", _
        "statement-control-operations", "original-logical-storage-trees", _
        "original-iif-inputs", "macro-reference-origins"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For CapabilitySlot As Integer = 0 To UBound(Capabilities)
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
               Capabilities(CapabilitySlot)), 3) <> "available" Then
                RecordAnalysisFailure "fb-linter: cognitive complexity contracts are incomplete for " + RootPath
                Exit Sub
            End If
        Next CapabilitySlot
    Next ModuleOrdinal

    Dim As LongInt WorkLeft = 24 * SCHEMA27_ROW_LIMIT, MetricCount
    Dim As String FailureText
    Dim As CognitiveComplexityMetric Metrics()
    Dim As Long ProcedureSlots(), BlockProcedures(), BlockNesting(), _
        BlockInside(), HeaderBlocks()
    Dim As UByte IgnoredBlocks()
    If CognitiveIndexBlocks(Metrics(), MetricCount, ProcedureSlots(), _
       BlockProcedures(), BlockNesting(), BlockInside(), HeaderBlocks(), _
       IgnoredBlocks(), WorkLeft, FailureText) = 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "cognitive complexity block budget exceeded"

    Dim As IfArmInput Arms()
    Dim As LongInt ArmCount
    If Len(FailureText) = 0 AndAlso IndexIfArmInputs(Arms(), ArmCount, WorkLeft) = 0 Then _
        FailureText = "cognitive complexity IF arm index is incomplete"
    If Len(FailureText) = 0 Then
        For Slot As LongInt = 1 To ArmCount
            WorkLeft -= 1: If WorkLeft < 0 Then Exit For
            With Arms(Slot)
                If FblintTsvField(Schema27Value(.PropertyRow, 4), 0) = "then" OrElse _
                   IgnoredBlocks(.ConstructRow) Then Continue For
                If Options.CognitiveComplexityIgnoreMacros AndAlso .MacroOriginRow > 0 Then Continue For
                Metrics(BlockProcedures(.ConstructRow)).Total += 1
            End With
        Next Slot
        If WorkLeft < 0 Then FailureText = "cognitive complexity IF arm budget exceeded"
    End If
    If Len(FailureText) = 0 AndAlso CognitiveAddExpressions(Metrics(), _
       ProcedureSlots(), BlockInside(), HeaderBlocks(), IgnoredBlocks(), _
       WorkLeft, FailureText) = 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "cognitive complexity expression budget exceeded"

    Dim As LongInt RowIndex = Schema27First("SOP")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "cognitive jump budget exceeded": Exit Do
        Dim As String OperationText = Schema27Value(RowIndex, 2)
        If Schema20Choice(OperationText, "|goto|on-goto|gosub|on-gosub|") Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 1))
            Dim As Long ProcedureSlot = CognitiveProcedureSlot(StatementRow, ProcedureSlots())
            If ProcedureSlot = 0 Then FailureText = "cognitive jump owner is invalid": Exit Do
            If CognitiveStatementIgnored(StatementRow, _
               IgnoredBlocks()) Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            Metrics(ProcedureSlot).Total += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For Slot As LongInt = 1 To MetricCount
        If Metrics(Slot).Total <= Options.MaxCognitiveComplexity Then Continue For
        If PendingCount >= COGNITIVE_COMPLEXITY_FINDING_LIMIT Then _
            FailureText = "cognitive complexity finding limit exceeded": Exit For
        Dim As String SitePath, NameText = ConstructMetricRoutineName(Metrics(Slot).RootRow)
        Dim As Integer SiteLine, SiteColumn
        ConstructMetricSite RootPath, Metrics(Slot).RootRow, SitePath, SiteLine, SiteColumn
        Dim As FormalSpanFinding Site
        Site.Path = SitePath: Site.LineNumber = SiteLine: Site.ColumnNumber = SiteColumn
        Dim As String MessageText = "Routine '" + NameText + "' has cognitive complexity " + _
            LTrim(Str(Metrics(Slot).Total)) + "; configured limit is " + _
            LTrim(Str(Options.MaxCognitiveComplexity)) + "."
        PrivateUseAppend Pending(), PendingCount, Site, COGNITIVE_COMPLEXITY_RULE, _
            MessageText, WorkLeft
    Next Slot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "cognitive complexity publication budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, _
               .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then _
        RecordAnalysisFailure "fb-linter: cognitive complexity publication failed for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, _
                .RuleId, .MessageText, COGNITIVE_COMPLEXITY_CATEGORY
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_cognitive_complexity.bi
