' Project: fb-linter
' File: fb_linter_branch_structure.bi
' Purpose: Find compiler-owned conditional wrappers that can be flattened.
' Responsibilities: Sole-child arms, condition types, cleanup and original sites.
' This file intentionally does NOT reparse source or rewrite scopes and macros.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BRANCH_STRUCTURE_BI
#Define FB_LINTER_BRANCH_STRUCTURE_BI

Function CompilerBranchStructureEnabled() As Integer
    Return (SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-BOOL-033", "bool") OrElse _
        RuleIsEnabled("FBL-BOOL-034", "bool")))
End Function

' -------------------------------------------------------------------------
' Original condition conversions and temporary lifetimes
' -------------------------------------------------------------------------

Function IndexBranchStructureCleanup(CleanupStatements() As Integer, ByVal StatementCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim CleanupStatements(0 To StatementCount)
    Dim As LongInt RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "compiler nested cleanup index budget exceeded": Return 0
        If Schema27Number(RowIndex, 4) = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
            Dim As String TargetId = Schema27Value(RowIndex, 9)
            Dim As LongInt TargetRow = Schema27Find("T", TargetId)
            Dim As LongInt ProcedureRow = Schema27Find("F", TargetId)
            If ProcedureRow = 0 AndAlso Schema27Value(TargetRow, 19) = "source" Then
                FailureText = "compiler nested call procedure metadata is missing": Return 0
            End If
            Dim As Integer IsCleanup = (Schema27Value(ProcedureRow, 2) = "destructor")
            ' These compiler runtime symbols free managed string temporaries.
            ' A user procedure with the same spelling is not runtime evidence.
            If Schema27Value(TargetRow, 19) = "runtime" AndAlso _
               Schema20Choice(UCase(Schema27Value(TargetRow, 2)), "|FB_STRDELETE|FB_WSTRDELETE|") <> 0 Then IsCleanup = -1
            If IsCleanup <> 0 Then
                Dim As LongInt OwnerRow = Schema27Find("OWN", "node", Schema27Value(RowIndex, 1))
                Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
                Dim As LongInt Slot = Schema27Rows(StatementRow).WorkValue
                If Slot > 0 AndAlso Slot <= StatementCount Then CleanupStatements(Slot) = -1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function BranchStructureScalarCondition(ByVal ExpressionRow As LongInt, ByRef FailureText As String) As Integer
    If ExpressionRow = 0 Then FailureText = "compiler nested condition expression is missing": Return 0
    Dim As LongInt TypeRow = Schema27Find("NT", "expression", Schema27Value(ExpressionRow, 1), "value")
    If TypeRow = 0 Then FailureText = "compiler nested condition type is missing": Return 0
    If Schema27Number(TypeRow, 6) > 0 Then Return -1
    Return Schema20Choice(Schema27Value(TypeRow, 4), _
        "|boolean|byte|ubyte|short|ushort|integer|uinteger|long|ulong|longint|ulongint|single|double|enum|")
End Function

Function BranchStructureConditionCleanup(ByVal ExpressionRow As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt RowIndex = Schema27First("I")
    Dim As LongInt StartLine = Schema27Number(ExpressionRow, 4)
    Dim As LongInt StartColumn = Schema27Number(ExpressionRow, 5)
    Dim As LongInt EndLine = Schema27Number(ExpressionRow, 6)
    Dim As LongInt EndColumn = Schema27Number(ExpressionRow, 7)
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "compiler nested cleanup query budget exceeded": Return 0
        If Schema27Value(RowIndex, 4) = "temporary-destructor" AndAlso _
           UCase(Schema27Value(RowIndex, 6)) = UCase(Schema27Value(ExpressionRow, 3)) Then
            Dim As LongInt CallStartLine = Schema27Number(RowIndex, 7)
            Dim As LongInt CallStartColumn = Schema27Number(RowIndex, 8)
            Dim As LongInt CallEndLine = Schema27Number(RowIndex, 9)
            Dim As LongInt CallEndColumn = Schema27Number(RowIndex, 10)
            If (CallStartLine > StartLine OrElse (CallStartLine = StartLine AndAlso CallStartColumn >= StartColumn)) AndAlso _
               (CallEndLine < EndLine OrElse (CallEndLine = EndLine AndAlso CallEndColumn <= EndColumn)) Then Return -1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return 0
End Function

' -------------------------------------------------------------------------
' Accepted conditional bodies, not physical-line nesting
' -------------------------------------------------------------------------

Function CollectCompilerBranchStructure(ByRef RootPath As String, SourceStatements() As BooleanReplayStatement, _
    Statements() As ConditionalBranchStatement, Bodies() As EmptyControlBody, ByVal BodyCount As LongInt, _
    BodyStatements() As LongInt, BodyFirst() As LongInt, FollowingBodies() As LongInt, _
    Findings() As CompilerBooleanFinding, ByRef FindingCount As LongInt, ByVal IsReplay As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt HeaderBodies(), OnlyChildren(), MergeParents()
    Dim As Integer CleanupStatements()
    ReDim HeaderBodies(0 To UBound(Statements))
    ReDim OnlyChildren(0 To BodyCount)
    ReDim MergeParents(0 To BodyCount)
    If RuleIsEnabled("FBL-BOOL-033", "bool") <> 0 Then
        If IndexBranchStructureCleanup(CleanupStatements(), UBound(Statements), WorkLeft, FailureText) = 0 Then Return 0
    End If
    For BodySlot As LongInt = 1 To BodyCount
        Dim As LongInt HeaderRow = Bodies(BodySlot).HeaderRow
        Dim As LongInt HeaderSlot = Schema27Rows(HeaderRow).WorkValue
        If HeaderSlot < 1 OrElse HeaderSlot > UBound(Statements) Then
            FailureText = "compiler nested header ownership is missing": Return 0
        End If
        If Bodies(BodySlot).Kind = EMPTY_BODY_IF AndAlso _
           Schema27Value(Bodies(BodySlot).BlockRow, 3) = Schema27Value(HeaderRow, 1) Then _
            HeaderBodies(HeaderSlot) = BodySlot
    Next BodySlot
    For BodySlot As LongInt = 1 To BodyCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "compiler nested body query budget exceeded": Return 0
        If BodyStatements(BodySlot) <> 1 Then Continue For
        Dim As LongInt ChildSlot = BodyFirst(BodySlot)
        If ChildSlot < 1 OrElse ChildSlot > UBound(Statements) Then
            FailureText = "compiler sole nested statement is missing": Return 0
        End If
        ' An accepted If header owns its BLK. ELSEIF and END IF dispatches
        ' cannot become a nested construct merely by sharing physical text.
        OnlyChildren(BodySlot) = HeaderBodies(ChildSlot)
    Next BodySlot
    For BodySlot As LongInt = 1 To BodyCount
        If RuleIsEnabled("FBL-BOOL-033", "bool") = 0 Then Exit For
        Dim As LongInt ChildBody = OnlyChildren(BodySlot)
        If ChildBody = 0 OrElse Bodies(BodySlot).Kind <> EMPTY_BODY_IF OrElse _
           FollowingBodies(BodySlot) <> 0 OrElse FollowingBodies(ChildBody) <> 0 Then Continue For
        Dim As LongInt HeaderSlot = Schema27Rows(Bodies(BodySlot).HeaderRow).WorkValue
        Dim As LongInt ChildSlot = Schema27Rows(Bodies(ChildBody).HeaderRow).WorkValue
        If ((SourceStatements(HeaderSlot).NeedsEager <> 0) <> (IsReplay <> 0)) Then Continue For
        Dim As LongInt ExpressionRow = Statements(HeaderSlot).ExpressionRow
        If BranchStructureScalarCondition(ExpressionRow, FailureText) = 0 OrElse _
           BranchStructureScalarCondition(Statements(ChildSlot).ExpressionRow, FailureText) = 0 Then
            If Len(FailureText) > 0 Then Return 0
            Continue For
        End If
        ' Statement IF flushes its condition's temporaries before the next
        ' test. ANDALSO lowers through IIf and can keep the left temporary
        ' alive while evaluating the right operand. Such a pair stays nested.
        If CleanupStatements(HeaderSlot) <> 0 Then Continue For
        If BranchStructureConditionCleanup(ExpressionRow, WorkLeft, FailureText) <> 0 Then Continue For
        If Len(FailureText) > 0 Then Return 0
        MergeParents(ChildBody) = BodySlot
    Next BodySlot
    Dim As String RuleId, MessageText, SitePath
    Dim As String CategoryText = "bool"
    Dim As Integer SiteLine, SiteColumn
    For BodySlot As LongInt = 1 To BodyCount
        Dim As LongInt ChildBody = OnlyChildren(BodySlot)
        If ChildBody = 0 Then Continue For
        Dim As LongInt HeaderSlot = Schema27Rows(Bodies(BodySlot).HeaderRow).WorkValue
        If HeaderSlot < 1 OrElse HeaderSlot > UBound(SourceStatements) Then
            FailureText = "compiler nested reporting owner is missing": Return 0
        End If
        If ((SourceStatements(HeaderSlot).NeedsEager <> 0) <> (IsReplay <> 0)) Then Continue For
        RuleId = "": MessageText = ""
        If Bodies(BodySlot).Kind = EMPTY_BODY_ELSE AndAlso RuleIsEnabled("FBL-BOOL-034", "bool") <> 0 Then
            RuleId = "FBL-BOOL-034"
            MessageText = "Else contains only a nested If; use ElseIf, retaining its alternatives, comments and body scopes."
        ElseIf Bodies(BodySlot).Kind = EMPTY_BODY_IF AndAlso MergeParents(BodySlot) = 0 AndAlso _
               MergeParents(ChildBody) = BodySlot AndAlso RuleIsEnabled("FBL-BOOL-033", "bool") <> 0 Then
            RuleId = "FBL-BOOL-033"
            MessageText = "sole nested If tests can use ((first condition) <> 0) AndAlso ((second condition) <> 0), in the same order; retain the body scope."
        End If
        If Len(RuleId) = 0 Then Continue For
        With SourceStatements(HeaderSlot)
            SitePath = .ConditionalPath: SiteLine = .ConditionalLine: SiteColumn = .ConditionalColumn
        End With
        If AppendCompilerBooleanFinding(Findings(), FindingCount, RuleId, CategoryText, SitePath, _
            SiteLine, SiteColumn, MessageText, FailureText) = 0 Then Return 0
    Next BodySlot
    FailureText = ""
    Return -1
End Function

#EndIf
' end of fb_linter_branch_structure.bi
