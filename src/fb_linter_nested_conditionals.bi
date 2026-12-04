' Project: fb-linter conditional-expression policies
' File: fb_linter_nested_conditionals.bi
' Purpose: Advise against direct conditional operands of another IIf.
' Responsibilities: Compiler-owned argument roles, wrappers and reporting sites.
' This file intentionally does NOT parse expression text or hoist result arms.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NESTED_CONDITIONALS_BI
#Define FB_LINTER_NESTED_CONDITIONALS_BI

Function CompilerNestedConditionalsEnabled() As Integer
    Return ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
        RuleIsEnabled("FBL-STYLE-010", "style"))
End Function

Function NestedConditionalOperand(ByVal RowIndex As LongInt, Frames() As CompilerConditionalFrame, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then
            FailureText = "compiler nested conditional wrapper budget exceeded": Return 0
        End If
        Dim As LongInt ExpressionId = Schema27Number(RowIndex, 1)
        If ExpressionId < 1 OrElse ExpressionId > UBound(Frames) OrElse _
           Frames(ExpressionId).RowIndex <> RowIndex Then
            FailureText = "compiler nested conditional operand is incomplete": Return 0
        End If
        If Frames(ExpressionId).IsIIf <> 0 Then Return RowIndex
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(RowIndex, 1))
        Dim As LongInt ChildRow
        If Schema27Value(OperandRow, 2) = "group" OrElse Schema27Value(OperandRow, 2) = "cast" Then
            ChildRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        ElseIf OperandRow = 0 AndAlso Schema27Value(RowIndex, 11) = "none" Then
            ChildRow = Frames(ExpressionId).ParsedSourceRow
            If ChildRow = 0 Then Return 0
        Else
            Return 0
        End If
        If ChildRow = 0 Then
            FailureText = "compiler nested conditional wrapper operand is missing": Return 0
        End If
        Dim As LongInt ChildId = Schema27Number(ChildRow, 1)
        If ChildId < 1 OrElse ChildId > UBound(Frames) OrElse ChildId = ExpressionId Then
            FailureText = "compiler nested conditional wrapper identity is invalid": Return 0
        End If
        With Frames(ChildId)
            If .RowIndex <> ChildRow OrElse .OwnerRow <> Frames(ExpressionId).OwnerRow OrElse _
               Schema27Rows(ChildRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse ChildId >= ExpressionId Then
                FailureText = "compiler nested conditional wrapper ownership is invalid": Return 0
            End If
        End With
        RowIndex = ChildRow
    Loop
    FailureText = "compiler nested conditional argument is missing"
    Return 0
End Function

Function CollectNestedConditionalOperands(ByRef RootPath As String, ByVal ParentId As LongInt, _
    Frames() As CompilerConditionalFrame, Statements() As BooleanReplayStatement, _
    ByVal IsReplay As Integer, Findings() As CompilerBooleanFinding, ByRef FindingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String RuleId = "FBL-STYLE-010"
    Dim As String CategoryText = "style"
    Dim As String RoleText, MessageText, SitePath
    Dim As Integer SiteLine, SiteColumn
    For ArgumentIndex As Integer = 2 To 0 Step -1
        Dim As LongInt NestedRow = NestedConditionalOperand(Frames(ParentId).ArgumentRows(ArgumentIndex), _
            Frames(), WorkLeft, FailureText)
        If Len(FailureText) > 0 Then Return 0
        If NestedRow = 0 Then Continue For
        Select Case ArgumentIndex
        Case 2: RoleText = "condition"
        Case 1: RoleText = "true arm"
        Case 0: RoleText = "false arm"
        End Select
        Dim As LongInt Slot = Schema27Rows(Frames(ParentId).OwnerRow).WorkOrdinal
        Dim As Integer UseStatementSite = (IsReplay <> 0 OrElse Statements(Slot).OriginalReplaySites <> 0)
        If UseStatementSite Then
            With Statements(Slot)
                SitePath = .ConditionalPath: SiteLine = .ConditionalLine: SiteColumn = .ConditionalColumn
            End With
        Else
            SitePath = RootPath: SiteLine = 0: SiteColumn = 0
            If ConditionalMappedSite(RootPath, "expression", NestedRow, SitePath, SiteLine, SiteColumn) = 0 Then
                FailureText = "compiler nested conditional reporting range is missing": Return 0
            End If
        End If
        MessageText = "IIf is the " + RoleText + " of another IIf after parentheses or casts; " + _
            "consider a clearer conditional structure. Preserve one condition evaluation and lazy arm evaluation."
        If UseStatementSite Then MessageText += " Expanded conditional is anchored to its owning source statement."
        If AppendCompilerBooleanFinding(Findings(), FindingCount, RuleId, CategoryText, SitePath, _
            SiteLine, SiteColumn, MessageText, FailureText) = 0 Then Return 0
    Next ArgumentIndex
    Return -1
End Function

#EndIf
' end of fb_linter_nested_conditionals.bi
