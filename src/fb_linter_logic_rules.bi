'
' Project: fb-linter
' ------------------
'
' File: fb_linter_logic_rules.bi
'
' Purpose:
'
'     Review literal OR expressions in compiler-owned CASE alternatives.
'
' Responsibilities:
'
'     - follow original operations, literal origins and accepted clauses
'     - explain comma alternatives and intentional grouped masks
'
' This file intentionally does NOT contain:
'
'     - CASE ownership or value inference from physical source
'     - file scanning or diagnostic output formatting
'     - chained-comparison checks, owned by fb_linter_logical_rules.bi
'
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
#Ifndef FB_LINTER_LOGIC_RULES_BI
#Define FB_LINTER_LOGIC_RULES_BI

' -------------------------------------------------------------------------
' Original literal OR trees
' -------------------------------------------------------------------------

' Parsed EX links survive constant folding. Literal properties distinguish
' decimal tokens from equal-valued named constants. Explicit grouping and
' radix literals document masks, so they remain outside this spelling policy.
Function CaseLiteralOrTree(ByVal ExpressionRow As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef SawOr As Integer, ByRef WorkLeft As LongInt) As Integer
    ' A long folded OR chain is valid compiler input. An explicit stack avoids
    ' making its length depend on the linter process's native call-stack size.
    ' EX/H predecessors strictly decrease identity, so pending DFS siblings
    ' cannot exceed the model's expression count plus its current root.
    Dim As LongInt PendingRows(), PendingCount = 1, Maximum = Schema27Count("E") + 1
    ReDim PendingRows(0 To 31)
    PendingRows(0) = ExpressionRow
    Do While PendingCount > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        PendingCount -= 1
        ExpressionRow = ExpressionParsedResult(PendingRows(PendingCount), OriginHeads(), NextOrigins(), WorkLeft)
        If ExpressionRow = 0 Then Return 0
        Dim As ConversionNumericType NumericType
        If NumericSemanticExpressionType(ExpressionRow, NumericType) = 0 OrElse NumericType.IsFloating Then Return 0
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        If OperandRow > 0 Then
            Select Case Schema27Value(OperandRow, 2)
            Case "binary"
                If Schema27Value(OperandRow, 3) <> "or" Then Return 0
                SawOr = -1
                If PendingCount + 2 > Maximum Then WorkLeft = -1: Return 0
                If PendingCount + 2 > UBound(PendingRows) + 1 Then
                    Dim As LongInt NewCapacity = (UBound(PendingRows) + 1) * 2
                    If NewCapacity > Maximum Then NewCapacity = Maximum
                    ReDim Preserve PendingRows(0 To NewCapacity - 1)
                End If
                PendingRows(PendingCount) = Schema27Find("E", Schema27Value(OperandRow, 4))
                PendingRows(PendingCount + 1) = Schema27Find("E", Schema27Value(OperandRow, 5))
                PendingCount += 2
                Continue Do
            Case "unary"
                If Schema27Value(OperandRow, 3) <> "negate" AndAlso Schema27Value(OperandRow, 3) <> "unary-plus" Then Return 0
                ExpressionRow = ExpressionParsedResult(Schema27Find("E", Schema27Value(OperandRow, 4)), OriginHeads(), NextOrigins(), WorkLeft)
                If ExpressionRow = 0 OrElse Schema27Find("EX", Schema27Value(ExpressionRow, 1)) > 0 Then Return 0
            Case Else: Return 0
            End Select
        End If
        If NumericLiteralProperty(ExpressionRow, "numeric-literal-kind") <> "integer" OrElse _
           NumericLiteralProperty(ExpressionRow, "numeric-literal-base") <> "decimal" Then Return 0
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Atomic per-root analysis and compiler-owned reporting
' -------------------------------------------------------------------------

Sub RunCaseLiteralOrChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-CASE-009", "case") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "select-case-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-numeric-literals"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: compiler CASE inputs or numeric literal origins are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As SelectInputGroup Groups()
    Dim As SelectInputClause Clauses()
    Dim As SelectInputAlternative Alternatives()
    Dim As LongInt GroupCount, ClauseCount, AlternativeCount, WorkLeft = SELECT_INPUT_WORK_LIMIT
    If IndexSelectInputs(Groups(), GroupCount, Clauses(), ClauseCount, Alternatives(), AlternativeCount, WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: compiler CASE input index failed for " + RootPath
        Exit Sub
    End If
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated(), Pending()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim Pending(0 To ClauseCount)
    For Slot As LongInt = 1 To AlternativeCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        With Alternatives(Slot)
            If .Kind <> 0 Then Continue For
            Dim As Integer SawOr
            If CaseLiteralOrTree(.FirstRow, OriginHeads(), NextOrigins(), SawOr, WorkLeft) AndAlso SawOr Then Pending(.ClauseSlot) = 1
        End With
    Next Slot
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: CASE literal graph work budget exceeded for " + RootPath: Exit Sub
    For Slot As LongInt = 1 To ClauseCount
        If Pending(Slot) = 0 Then Continue For
        Dim As String SitePath
        Dim As Integer SiteLine, SiteColumn
        ' CASE diagnostics use the accepted statement header. The shared site
        ' helper also follows MR/MI links to the physical macro invocation.
        EmptyBodyReportSite RootPath, Clauses(Slot).StatementRow, SitePath, SiteLine, SiteColumn
        If SiteLine < 1 Then Continue For
        ConstantReportAt SitePath, SiteLine, SiteColumn, "FBL-CASE-009", _
            "CASE uses a bitwise OR of literals; use commas for alternatives, or parentheses to document an intentional combined value.", "case"
    Next Slot
End Sub

#EndIf

' end of fb_linter_logic_rules.bi
