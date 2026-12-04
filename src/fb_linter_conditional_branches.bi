' Project: fb-linter
' File: fb_linter_conditional_branches.bi
' Purpose: Index compiler-owned If arms and collect conditional-result policies.
' Responsibilities: Shared arm ownership, destinations, return pairs and wrappers.
' This file intentionally does NOT merge setters or change scopes and cleanup.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_CONDITIONAL_BRANCHES_BI
#Define FB_LINTER_CONDITIONAL_BRANCHES_BI

Const CONDITIONAL_BRANCH_WORK_LIMIT As LongInt = 8 * SCHEMA27_ROW_LIMIT
Const CONDITIONAL_TARGET_DEPTH_LIMIT As Integer = 64

Type ConditionalBranchStatement
    RowIndex As LongInt
    ExpressionRow As LongInt
    BodySlot As LongInt
    AssignmentId As LongInt
    AssignmentCount As Integer
    IsReturn As Integer
End Type

Type ConditionalBranchNode
    RowIndex As LongInt
    LeftId As LongInt
    RightId As LongInt
    StatementSlot As LongInt
    RootId As LongInt
    FirstChildId As LongInt
    LastChildId As LongInt
    NextSiblingId As LongInt
    HasBinding As Integer
    HasSourceExpression As Integer
End Type

#Include Once "fb_linter_branch_structure.bi"
#Include Once "fb_linter_branch_inversion.bi"

Function CompilerConditionalReplayEnabled() As Integer
    Return (CompilerInvertedSubtractionEnabled() OrElse RuleIsEnabled("FBL-BOOL-015", "bool") OrElse _
        (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-BOOL-017", "bool")) OrElse _
        CompilerBranchStructureEnabled())
End Function

Function CompilerConditionalBranchesEnabled() As Integer
    Return (CompilerConditionalReplayEnabled() OrElse CompilerBranchInversionEnabled())
End Function

Function IndexConditionalBranchNodes(Nodes() As ConditionalBranchNode, _
    Statements() As ConditionalBranchStatement, ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal IncludeExpressions As Integer = 0) As Integer
    If Schema27Count("N") > EMPTY_BODY_NODE_LIMIT OrElse Schema27Count("H") > EMPTY_BODY_NODE_LIMIT * 4 Then
        FailureText = "compiler conditional node budget exceeded": Return 0
    End If
    ' Node identities use the validated node count, not the symbol-type limit.
    ReDim Nodes(0 To Schema27Count("N"))
    Dim As LongInt RowIndex = Schema27First("N")
    Dim As LongInt NodeId, ParentId, StatementRow, Slot
    Dim As String EdgeText
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "compiler conditional node work budget exceeded": Return 0
        NodeId = Schema27Number(RowIndex, 1)
        If NodeId < 1 OrElse NodeId > UBound(Nodes) Then Return 0
        Nodes(NodeId).RowIndex = RowIndex
        StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", _
            Schema27Value(RowIndex, 1)), 3))
        If StatementRow > 0 Then Nodes(NodeId).StatementSlot = Schema27Rows(StatementRow).WorkValue
        EdgeText = Schema27Value(RowIndex, 3)
        If EdgeText = "root" Then
            Nodes(NodeId).RootId = NodeId
        Else
            ParentId = Schema27Number(RowIndex, 2)
            If ParentId < 1 OrElse ParentId > UBound(Nodes) OrElse Nodes(ParentId).RowIndex = 0 Then Return 0
            Nodes(NodeId).RootId = Nodes(ParentId).RootId
            If Nodes(ParentId).LastChildId > 0 Then
                Nodes(Nodes(ParentId).LastChildId).NextSiblingId = NodeId
            Else
                Nodes(ParentId).FirstChildId = NodeId
            End If
            Nodes(ParentId).LastChildId = NodeId
            If EdgeText = "left" Then Nodes(ParentId).LeftId = NodeId
            If EdgeText = "right" Then Nodes(ParentId).RightId = NodeId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema20Choice(Schema27Value(RowIndex, 5), "|source-binding|source-expression|") <> 0 Then
            NodeId = Schema27Number(RowIndex, 2)
            If NodeId < 1 OrElse NodeId > UBound(Nodes) Then Return 0
            If Schema27Value(RowIndex, 5) = "source-binding" Then
                Nodes(NodeId).HasBinding = -1
            Else
                Nodes(NodeId).HasSourceExpression = -1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        NodeId = Schema27Number(RowIndex, 1)
        Slot = Nodes(NodeId).StatementSlot
        If Slot = 0 AndAlso Schema27Number(RowIndex, 4) = 2 AndAlso _
           Schema27Property(Schema27Value(RowIndex, 1), "initialization") = "0" Then
            Dim As LongInt LeftId = Nodes(NodeId).LeftId
            If LeftId > 0 AndAlso Nodes(LeftId).StatementSlot > 0 AndAlso _
               (Nodes(LeftId).HasBinding <> 0 OrElse Nodes(LeftId).HasSourceExpression <> 0) Then
                FailureText = "compiler conditional assignment owner is missing": Return 0
            End If
        End If
        If Slot > 0 AndAlso Slot <= UBound(Statements) AndAlso Schema27Number(RowIndex, 4) = 2 AndAlso _
           (Schema27Property(Schema27Value(RowIndex, 1), "initialization") = "0" OrElse _
            Statements(Slot).IsReturn <> 0) Then
            Dim As LongInt LeftId = Nodes(NodeId).LeftId
            Dim As LongInt RightId = Nodes(NodeId).RightId
            If LeftId > 0 AndAlso RightId > 0 AndAlso (IncludeExpressions OrElse Schema27Number(Nodes(RightId).RowIndex, 4) = _
               FBLINT_SEMANTIC_NODE_CLASS_CONST) Then
                ' Compiler temporaries also use ASSIGN. Only an observed
                ' return or a bound source destination can supply this claim.
                Dim As Integer SourceDestination = Statements(Slot).IsReturn
                Dim As LongInt CurrentId = LeftId
                Dim As Integer Depth
                Do While CurrentId > 0 AndAlso Depth <= CONDITIONAL_TARGET_DEPTH_LIMIT
                    If Nodes(CurrentId).HasBinding <> 0 OrElse Nodes(CurrentId).HasSourceExpression <> 0 Then _
                        SourceDestination = -1: Exit Do
                    CurrentId = Nodes(CurrentId).LeftId
                    Depth += 1
                Loop
                If Depth > CONDITIONAL_TARGET_DEPTH_LIMIT Then
                    FailureText = "compiler conditional source destination depth exceeded": Return 0
                End If
                If SourceDestination <> 0 Then
                    Statements(Slot).AssignmentId = NodeId
                    Statements(Slot).AssignmentCount += 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' The parser can capture a simple destination again after its value.
    ' Emission order is therefore not the assignment's result expression.
    ' Original assignment inputs name that value before lowering, and the
    ' storage reader validates their statement owner and selected operation.
    Dim As AssignmentStorage Stores()
    Dim As Long StorageNodes()
    Dim As LongInt StoreCount, StorageNodeCount
    If IndexAssignmentStorage(Stores(), StoreCount, StorageNodes(), StorageNodeCount) = 0 Then
        FailureText = "compiler conditional assignment inputs are incomplete": Return 0
    End If
    For StoreSlot As LongInt = 1 To StoreCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "compiler conditional assignment work budget exceeded": Return 0
        Slot = Schema27Rows(Stores(StoreSlot).Input.StatementRow).WorkValue
        If Slot < 1 OrElse Slot > UBound(Statements) Then Continue For
        If Statements(Slot).IsReturn <> 0 Then Continue For
        Statements(Slot).ExpressionRow = 0
        Dim As String Payload = Schema27Value(Stores(StoreSlot).Input.PropertyRow, 4)
        If Schema27Number(Stores(StoreSlot).Input.CountRow, 4) <> 1 OrElse _
           Schema20Choice(FblintTsvField(Payload, 2), "|copy|let|") = 0 OrElse _
           FblintTsvField(Payload, 4) <> "builtin" Then Continue For
        Statements(Slot).ExpressionRow = Stores(StoreSlot).Input.RightRow
    Next StoreSlot
    Return -1
End Function

Function ConditionalTargetKey(ByVal NodeId As LongInt, Nodes() As ConditionalBranchNode, _
    ByVal Depth As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    If NodeId = 0 Then Return "none"
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > CONDITIONAL_TARGET_DEPTH_LIMIT Then
        FailureText = "compiler conditional destination traversal budget exceeded": Return ""
    End If
    Dim As LongInt RowIndex = Nodes(NodeId).RowIndex
    Dim As LongInt ClassId = Schema27Number(RowIndex, 4)
    ' These typed storage/value nodes have complete stable payloads. Calls
    ' involving temporary copyback, construction or conditional destinations
    ' need a separate selected-operation proof, not a source-name comparison.
    If Schema20Choice(LTrim(Str(ClassId)), "|3|4|5|6|9|16|17|18|19|20|22|23|") = 0 Then Return ""
    Dim As String IdentityText = Schema27Value(RowIndex, 1)
    Dim As String KeyText = ""
    For FieldIndex As Integer = 4 To 10
        KeyText += Schema27Key("field", LTrim(Str(FieldIndex)), Schema27Value(RowIndex, FieldIndex))
    Next FieldIndex
    Dim As LongInt TypeRow = Schema27Find("NT", "node", IdentityText, "value")
    ' ARG is an ABI edge, not a value expression. Its selected mode/width
    ' comes from K and its value child has the actual NT type.
    If ClassId <> 22 Then
        If TypeRow = 0 Then FailureText = "compiler conditional destination type is missing": Return ""
        For FieldIndex As Integer = 4 To 9
            KeyText += Schema27Key("type", LTrim(Str(FieldIndex)), Schema27Value(TypeRow, FieldIndex))
        Next FieldIndex
    End If
    Dim As String Properties = Schema27RequiredProperties(Schema27NodeKind(ClassId)) + "|"
    Dim As Integer Position = 1
    Dim As Integer NextPosition
    Do While Position < Len(Properties)
        NextPosition = InStr(Position, Properties, "|")
        Dim As String PropertyText = Mid(Properties, Position, NextPosition - Position)
        KeyText += Schema27Key("property", PropertyText, Schema27Property(IdentityText, PropertyText))
        Position = NextPosition + 1
    Loop
    If ClassId = 9 Then
        If Schema27Property(IdentityText, "copyback-count") <> "0" Then Return ""
        KeyText += Schema27Key("call", Schema27Property(IdentityText, "call-kind"))
    ElseIf ClassId = 16 Then
        Dim As LongInt ValueRow = Schema27Find("C", "node", IdentityText)
        If ValueRow = 0 Then FailureText = "compiler conditional destination constant is missing": Return ""
        KeyText += Schema27Key("constant", Schema27Value(ValueRow, 3), Schema27Value(ValueRow, 4))
    End If
    Dim As LongInt ChildId = Nodes(NodeId).FirstChildId
    Do While ChildId > 0
        Dim As String ChildKey = ConditionalTargetKey(ChildId, Nodes(), Depth + 1, WorkLeft, FailureText)
        If Len(ChildKey) = 0 Then Return ""
        ChildKey = Schema27Key(Schema27Value(Nodes(ChildId).RowIndex, 3), ChildKey)
        WorkLeft -= Len(ChildKey)
        If WorkLeft < 0 OrElse Len(ChildKey) > CONDITIONAL_SOURCE_BYTE_LIMIT - Len(KeyText) Then
            FailureText = "compiler conditional destination text budget exceeded": Return ""
        End If
        KeyText += ChildKey
        ChildId = Nodes(ChildId).NextSiblingId
    Loop
    Return KeyText
End Function

Function ConditionalBranchPair(ByVal FirstSlot As LongInt, ByVal SecondSlot As LongInt, _
    ByVal ConditionRow As LongInt, _
    Statements() As ConditionalBranchStatement, Nodes() As ConditionalBranchNode, _
    ByRef RuleId As String, ByRef MessageText As String, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    RuleId = "": MessageText = ""
    If FirstSlot < 1 OrElse SecondSlot < 1 OrElse FirstSlot > UBound(Statements) OrElse _
       SecondSlot > UBound(Statements) Then Return -1
    If Statements(FirstSlot).AssignmentCount <> 1 OrElse Statements(SecondSlot).AssignmentCount <> 1 OrElse _
       Statements(FirstSlot).IsReturn <> Statements(SecondSlot).IsReturn Then Return -1
    Dim As LongInt FirstAssignment = Statements(FirstSlot).AssignmentId
    Dim As LongInt SecondAssignment = Statements(SecondSlot).AssignmentId
    Dim As String FirstKey = ConditionalTargetKey(Nodes(FirstAssignment).LeftId, Nodes(), 0, WorkLeft, FailureText)
    Dim As String SecondKey = ConditionalTargetKey(Nodes(SecondAssignment).LeftId, Nodes(), 0, WorkLeft, FailureText)
    If Len(FailureText) > 0 Then Return 0
    If Len(FirstKey) = 0 OrElse FirstKey <> SecondKey Then Return -1
    Dim As Integer FirstValue, SecondValue, FirstBoolean, SecondBoolean, FirstKnown, SecondKnown
    FirstKnown = ConditionalConstantValue(Statements(FirstSlot).ExpressionRow, FirstValue, FirstBoolean, FailureText)
    SecondKnown = ConditionalConstantValue(Statements(SecondSlot).ExpressionRow, SecondValue, SecondBoolean, FailureText)
    If Len(FailureText) > 0 Then Return 0
    If FirstKnown = 0 OrElse SecondKnown = 0 OrElse FirstValue = SecondValue Then Return -1
    If FirstBoolean <> 0 AndAlso SecondBoolean <> 0 AndAlso RuleIsEnabled("FBL-BOOL-015", "bool") <> 0 Then
        RuleId = "FBL-BOOL-015"
        MessageText = "If arms produce opposite Boolean constants for the same result; normalize the condition to Boolean"
    ElseIf FirstBoolean = 0 AndAlso SecondBoolean = 0 AndAlso _
           (FirstValue = 0 OrElse FirstValue = 1) AndAlso (SecondValue = 0 OrElse SecondValue = 1) AndAlso _
           SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-BOOL-017", "bool") <> 0 Then
        Dim As LongInt DestinationRow = Nodes(Nodes(FirstAssignment).LeftId).RowIndex
        Dim As LongInt TypeRow = Schema27Find("NT", "node", Schema27Value(DestinationRow, 1), "value")
        If Schema27Value(TypeRow, 4) = "boolean" Then Return -1
        RuleId = "FBL-BOOL-017"
        MessageText = "If arms convert a condition to integer 1/0 for the same result; use " + _
            ConditionalConversionAdvice(ConditionRow, FirstValue = 0, -1)
    Else
        Return -1
    End If
    If RuleId = "FBL-BOOL-015" AndAlso FirstValue = 0 Then MessageText += ", negating the normalized Boolean first"
    MessageText += ". Evaluate the condition once before the destination; retain its selected cast, original value type, scopes and cleanup order."
    Return -1
End Function

Function IndexConditionalBranchBodies(ByVal StatementCount As LongInt, Statements() As ConditionalBranchStatement, _
    Bodies() As EmptyControlBody, ByRef BodyCount As LongInt, BodyStatements() As LongInt, _
    BodyFirst() As LongInt, FollowingBodies() As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Statements(0 To StatementCount)
    Dim As String Keywords()
    If EmptyBodyKeywordNames(Keywords()) = 0 Then
        FailureText = "compiler conditional keyword identities are incomplete": Return 0
    End If
    Dim As LongInt RowIndex = Schema27First("ST")
    Dim As LongInt Slot
    Do While RowIndex > 0
        ' ST also records unsuccessful parser dispatch attempts inside valid
        ' calls. The replay frame indexes only accepted STE/parsed statements;
        ' attempted dispatches must not shift its ownership or reporting slots.
        Dim As LongInt EndingRow = Schema27Find("STE", Schema27Value(RowIndex, 1))
        If Schema27Value(EndingRow, 3) = "parsed" Then
            Slot += 1
            If Slot > StatementCount Then FailureText = "compiler conditional statement sequence is incomplete": Return 0
            Statements(Slot).RowIndex = RowIndex
            Statements(Slot).ExpressionRow = Schema27Rows(RowIndex).WorkValue
            Statements(Slot).IsReturn = (EmptyBodyKeyword(RowIndex, Keywords()) = "RETURN")
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Slot <> StatementCount Then FailureText = "compiler conditional statement sequence is incomplete": Return 0
    If CollectEmptyControlBodies(Bodies(), BodyCount, FailureText) = 0 Then Return 0
    Dim As LongInt BodyNext(), HeaderBodies(), HeaderTails()
    ReDim BodyStatements(0 To BodyCount)
    ReDim BodyFirst(0 To BodyCount)
    ReDim BodyNext(0 To BodyCount)
    ReDim HeaderBodies(0 To StatementCount)
    ReDim HeaderTails(0 To StatementCount)
    ReDim FollowingBodies(0 To BodyCount)
    For Slot = 1 To StatementCount
        RowIndex = Statements(Slot).RowIndex
        Statements(Slot).BodySlot = Schema27Rows(RowIndex).WorkOrdinal
        Dim As LongInt BodySlot = Statements(Slot).BodySlot
        If BodySlot > 0 Then
            BodyStatements(BodySlot) += 1
            BodyFirst(BodySlot) = Slot
        End If
        Schema27Rows(RowIndex).WorkValue = Slot
    Next Slot
    ' A label or compile-time declaration can make deleting a scope change
    ' meaning even when it emits no runtime action. Such arms remain intact.
    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        Schema27Rows(RowIndex).WorkCount = 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt ControlRow, BlockRow, HeaderSlot, CurrentBody, EndingRow
    For BodySlot As LongInt = 1 To BodyCount
        RowIndex = Bodies(BodySlot).HeaderRow
        HeaderSlot = Schema27Rows(RowIndex).WorkValue
        If HeaderTails(HeaderSlot) > 0 Then
            BodyNext(HeaderTails(HeaderSlot)) = BodySlot
        Else
            HeaderBodies(HeaderSlot) = BodySlot
        End If
        HeaderTails(HeaderSlot) = BodySlot
    Next BodySlot
    For Slot = 1 To StatementCount
        CurrentBody = HeaderBodies(Slot)
        Do While CurrentBody > 0
            ' Body allocation order is not arm order: structured ELSE arms
            ' and inline scopes are discovered after the initial IF blocks.
            ' Link arms in the accepted statement stream, separately per BLK.
            Dim As LongInt PreviousBody = Schema27Rows(Bodies(CurrentBody).BlockRow).WorkCount
            If PreviousBody > 0 Then FollowingBodies(PreviousBody) = CurrentBody
            Schema27Rows(Bodies(CurrentBody).BlockRow).WorkCount = CurrentBody
            CurrentBody = BodyNext(CurrentBody)
        Loop
        RowIndex = Statements(Slot).RowIndex
        If Schema27Rows(RowIndex).WorkCount < 0 OrElse Statements(Slot).BodySlot > 0 Then Continue For
        Dim As String RouteText = Schema27Value(Schema27Find("STE", Schema27Value(RowIndex, 1)), 2)
        If RouteText <> "label" AndAlso RouteText <> "declaration" Then Continue For
        BlockRow = Schema27Find("BLK", Schema27Value(RowIndex, 3))
        ControlRow = Schema27Rows(BlockRow).WorkOrdinal
        CurrentBody = Schema27Rows(ControlRow).WorkCount
        If CurrentBody < 1 Then Continue For
        EndingRow = Schema27Find("BEND", Schema27Value(ControlRow, 1))
        If Schema27Value(EndingRow, 2) = Schema27Value(ControlRow, 3) Then
            ' Inline declarations/labels do not always have retained runtime
            ' roots. Invalidate both arms rather than guessing their scope.
            For BodySlot As LongInt = 1 To BodyCount
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "compiler conditional scope budget exceeded": Return 0
                If Bodies(BodySlot).BlockRow = ControlRow Then BodyStatements(BodySlot) += 2
            Next BodySlot
        Else
            BodyStatements(CurrentBody) += 2
        End If
    Next Slot
    Return -1
End Function

#Include Once "fb_linter_inverted_subtraction_branches.bi"

Function CollectCompilerConditionalBranches(ByRef RootPath As String, SourceStatements() As BooleanReplayStatement, _
    ByVal StatementCount As LongInt, Findings() As CompilerBooleanFinding, ByRef FindingCount As LongInt, _
    ByVal IsReplay As Integer, ByRef FailureText As String) As Integer
    Dim As ConditionalBranchStatement Statements()
    Dim As ConditionalBranchNode Nodes()
    Dim As EmptyControlBody Bodies()
    Dim As LongInt BodyCount, BodyStatements(), BodyFirst(), FollowingBodies()
    Dim As LongInt WorkLeft = CONDITIONAL_BRANCH_WORK_LIMIT
    If ConditionalHeaderLocationsComplete(SourceStatements(), StatementCount, IsReplay, WorkLeft, FailureText) = 0 Then Return 0
    If IndexConditionalBranchBodies(StatementCount, Statements(), Bodies(), BodyCount, BodyStatements(), _
        BodyFirst(), FollowingBodies(), WorkLeft, FailureText) = 0 Then Return 0
    If CompilerInvertedSubtractionEnabled() Then
        If CollectInvertedSubtractionBranches(RootPath, SourceStatements(), Statements(), Bodies(), BodyCount, _
            BodyStatements(), BodyFirst(), FollowingBodies(), Findings(), FindingCount, IsReplay, WorkLeft, FailureText) = 0 Then Return 0
    End If
    If CompilerBranchInversionEnabled() <> 0 Then
        If CollectCompilerBranchInversion(RootPath, SourceStatements(), Statements(), Bodies(), BodyCount, _
            FollowingBodies(), Findings(), FindingCount, IsReplay, WorkLeft, FailureText) = 0 Then Return 0
    End If
    If CompilerBranchStructureEnabled() <> 0 Then
        If CollectCompilerBranchStructure(RootPath, SourceStatements(), Statements(), Bodies(), BodyCount, _
            BodyStatements(), BodyFirst(), FollowingBodies(), Findings(), FindingCount, IsReplay, _
            WorkLeft, FailureText) = 0 Then Return 0
    End If
    If RuleIsEnabled("FBL-BOOL-015", "bool") = 0 AndAlso _
       (SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-BOOL-017", "bool") = 0) Then Return -1
    If IndexConditionalBranchNodes(Nodes(), Statements(), WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt FollowingBody, FirstSlot, SecondSlot, FollowingRow, RowIndex, HeaderSlot, BlockRow, EndingRow
    Dim As String RuleId, MessageText, SitePath
    Dim As String CategoryText = "bool"
    Dim As Integer SiteLine, SiteColumn
    For BodySlot As LongInt = 1 To BodyCount
        If Bodies(BodySlot).Kind <> EMPTY_BODY_IF OrElse BodyStatements(BodySlot) <> 1 Then Continue For
        RowIndex = Bodies(BodySlot).HeaderRow
        HeaderSlot = Schema27Rows(RowIndex).WorkValue
        If HeaderSlot < 1 OrElse HeaderSlot > StatementCount OrElse _
           ((SourceStatements(HeaderSlot).NeedsEager <> 0) <> (IsReplay <> 0)) Then Continue For
        If Statements(HeaderSlot).ExpressionRow = 0 Then
            FailureText = "compiler conditional test expression is missing": Return 0
        End If
        FirstSlot = BodyFirst(BodySlot): SecondSlot = 0
        FollowingBody = FollowingBodies(BodySlot)
        If FollowingBody > 0 Then
            If Bodies(FollowingBody).Kind <> EMPTY_BODY_ELSE OrElse BodyStatements(FollowingBody) <> 1 Then Continue For
            SecondSlot = BodyFirst(FollowingBody)
        ElseIf Statements(FirstSlot).IsReturn <> 0 Then
            BlockRow = Bodies(BodySlot).BlockRow
            EndingRow = Schema27Find("BEND", Schema27Value(BlockRow, 1))
            FollowingRow = Schema27Rows(RowIndex).NextTag
            Do While FollowingRow > 0 AndAlso FollowingRow < EndingRow
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "compiler conditional fallthrough budget exceeded": Return 0
                FollowingRow = Schema27Rows(FollowingRow).NextTag
            Loop
            If FollowingRow > 0 AndAlso Schema27Value(FollowingRow, 3) = Schema27Value(BlockRow, 2) AndAlso _
               Schema27Value(FollowingRow, 4) = Schema27Value(RowIndex, 4) Then
                SecondSlot = Schema27Rows(FollowingRow).WorkValue
                If Statements(SecondSlot).IsReturn = 0 Then SecondSlot = 0
            End If
        End If
        FailureText = ""
        If ConditionalBranchPair(FirstSlot, SecondSlot, Statements(HeaderSlot).ExpressionRow, _
            Statements(), Nodes(), RuleId, MessageText, WorkLeft, FailureText) = 0 Then Return 0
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
' end of fb_linter_conditional_branches.bi
