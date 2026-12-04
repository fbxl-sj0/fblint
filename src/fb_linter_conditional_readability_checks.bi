' Project: fb-linter
' File: fb_linter_conditional_readability_checks.bi
' Purpose: Publish compiler-proven conditional readability findings.
' Responsibilities: Accepted If arms, original IIf inputs and atomic reporting.
' This file intentionally does NOT load models, rewrite source or infer aliases.
' The loading thread owns the schema and its work fields. This pass restores
' the shared Boolean index before borrowing those fields for its local frame.
#Ifndef FB_LINTER_CONDITIONAL_READABILITY_CHECKS_BI
#Define FB_LINTER_CONDITIONAL_READABILITY_CHECKS_BI

' -------------------------------------------------------------------------
' Source assignment destinations
' -------------------------------------------------------------------------

Private Function ProductConditionalDestination(ByVal NodeId As LongInt, _
    Nodes() As ConditionalBranchNode) As LongInt
    If NodeId < 1 OrElse NodeId > UBound(Nodes) Then Return 0
    Dim As LongInt RowIndex = Nodes(NodeId).RowIndex
    ' FBC AST_NODECLASS_ASSIGN is 2; only an observed source store qualifies.
    If RowIndex = 0 OrElse Schema27Number(RowIndex, 4) <> 2 OrElse _
       Schema27Property(Schema27Value(RowIndex, 1), "initialization") <> "0" Then Return 0
    Dim As LongInt LeftId = Nodes(NodeId).LeftId
    If LeftId < 1 OrElse LeftId > UBound(Nodes) Then Return 0
    If Nodes(LeftId).HasBinding = 0 AndAlso Nodes(LeftId).HasSourceExpression = 0 Then Return 0
    RowIndex = Nodes(LeftId).RowIndex
    If RowIndex = 0 OrElse Schema27Number(RowIndex, 4) <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Return 0
    Return RowIndex
End Function

Private Function ProductConditionalSameDestination(ByVal FirstRow As LongInt, _
    ByVal SecondRow As LongInt) As Integer
    If FirstRow = 0 OrElse SecondRow = 0 Then Return 0
    ' Match the native class, type, symbol, subtype and operation payload.
    ' A same-spelled variable or a different receiver is not the same store.
    For FieldIndex As Integer = 4 To 10
        If Schema27Value(FirstRow, FieldIndex) <> Schema27Value(SecondRow, FieldIndex) Then Return 0
    Next FieldIndex
    Return -1
End Function

' -------------------------------------------------------------------------
' One source store in each accepted If/Else arm
' -------------------------------------------------------------------------

Private Function ProductCollectConditionalAssignments(ByRef RootPath As String, _
    Findings() As CompilerBooleanFinding, ByRef FindingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As BooleanReplayStatement Frame()
    Dim As BooleanReplayNode ReplayNodes()
    Dim As LongInt StatementCount, ReplayNodeCount
    If IndexBooleanReplayFrame(Frame(), StatementCount, ReplayNodes(), ReplayNodeCount, FailureText, 0) = 0 Then Return 0
    Dim As Integer NeedsReplay
    If PrepareBooleanReplayStatements(RootPath, Frame(), StatementCount, 0, 0, NeedsReplay, FailureText) = 0 Then Return 0
    If ConditionalHeaderLocationsComplete(Frame(), StatementCount, 0, WorkLeft, FailureText) = 0 Then Return 0

    Dim As ConditionalBranchStatement Statements()
    Dim As ConditionalBranchNode Nodes()
    Dim As EmptyControlBody Bodies()
    Dim As LongInt BodyCount, BodyStatements(), BodyFirst(), FollowingBodies()
    If IndexConditionalBranchBodies(StatementCount, Statements(), Bodies(), BodyCount, BodyStatements(), _
        BodyFirst(), FollowingBodies(), WorkLeft, FailureText) = 0 Then Return 0
    If IndexConditionalBranchNodes(Nodes(), Statements(), WorkLeft, FailureText) = 0 Then Return 0

    Dim As AssignmentInput Assignments()
    Dim As LongInt AssignmentCount
    If IndexAssignmentInputs(Assignments(), AssignmentCount, WorkLeft) = 0 Then
        FailureText = "conditional assignment source inputs are incomplete": Return 0
    End If
    Dim As LateInitContext Context
    ReDim Context.AssignmentSlots(0 To Schema27RowCount)
    ReDim Context.ScopeBlocks(0 To Schema27RowCount)
    For Slot As LongInt = 1 To AssignmentCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "conditional assignment context budget exceeded": Return 0
        Dim As LongInt StatementRow = Assignments(Slot).StatementRow
        If StatementRow < 1 OrElse StatementRow > Schema27RowCount OrElse Context.AssignmentSlots(StatementRow) <> 0 Then
            FailureText = "conditional assignment statement ownership is inconsistent": Return 0
        End If
        Context.AssignmentSlots(StatementRow) = CLng(Slot)
    Next Slot
    Dim As LongInt BlockRow = Schema27First("BLK")
    Do While BlockRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "conditional assignment scope budget exceeded": Return 0
        If Schema27Value(BlockRow, 5) = "scope" Then
            Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(BlockRow, 3))
            If HeaderRow < 1 OrElse HeaderRow > Schema27RowCount OrElse Context.ScopeBlocks(HeaderRow) <> 0 Then
                FailureText = "conditional assignment scope ownership is inconsistent": Return 0
            End If
            Context.ScopeBlocks(HeaderRow) = CLng(BlockRow)
        End If
        BlockRow = Schema27Rows(BlockRow).NextTag
    Loop

    Dim As LongInt Destinations(), DestinationCounts(), StoreSlots()
    ReDim Destinations(0 To StatementCount)
    ReDim DestinationCounts(0 To StatementCount)
    ReDim StoreSlots(0 To StatementCount)
    For NodeId As LongInt = 1 To UBound(Nodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "conditional assignment destination budget exceeded": Return 0
        Dim As LongInt StatementSlot = Nodes(NodeId).StatementSlot
        If StatementSlot < 1 OrElse StatementSlot > StatementCount Then Continue For
        Dim As LongInt DestinationRow = ProductConditionalDestination(NodeId, Nodes())
        If DestinationRow = 0 Then Continue For
        Destinations(StatementSlot) = DestinationRow
        DestinationCounts(StatementSlot) += 1
    Next NodeId

    Dim As AssignmentStorage Stores()
    Dim As Long StorageNodes()
    Dim As LongInt StoreCount, StorageNodeCount
    If IndexAssignmentStorage(Stores(), StoreCount, StorageNodes(), StorageNodeCount) = 0 Then
        FailureText = "conditional assignment original storage is incomplete": Return 0
    End If
    For StoreSlot As LongInt = 1 To StoreCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "conditional assignment input budget exceeded": Return 0
        Dim As LongInt StatementSlot = Schema27Rows(Stores(StoreSlot).Input.StatementRow).WorkValue
        If StatementSlot < 1 OrElse StatementSlot > StatementCount Then Continue For
        With Stores(StoreSlot).Input
            Dim As String Payload = Schema27Value(.PropertyRow, 4)
            If Schema27Number(.CountRow, 4) <> 1 OrElse _
               Schema20Choice(FblintTsvField(Payload, 2), "|copy|let|") = 0 OrElse _
               FblintTsvField(Payload, 4) <> "builtin" Then Continue For
        End With
        If StoreSlots(StatementSlot) <> 0 Then
            FailureText = "conditional assignment input is duplicated": Return 0
        End If
        StoreSlots(StatementSlot) = StoreSlot
    Next StoreSlot

    Dim As String RuleId = "FBL-BOOL-046", CategoryText = "bool"
    Dim As String MessageText = "use IIf for this same-type scalar If/Else assignment when clearer; no automatic rewrite."
    For BodySlot As LongInt = 1 To BodyCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "conditional assignment arm budget exceeded": Return 0
        If Bodies(BodySlot).Kind <> EMPTY_BODY_IF OrElse BodyStatements(BodySlot) <> 1 Then Continue For
        Dim As LongInt OtherBody = FollowingBodies(BodySlot)
        If OtherBody < 1 OrElse OtherBody > BodyCount Then Continue For
        If Bodies(OtherBody).Kind <> EMPTY_BODY_ELSE OrElse BodyStatements(OtherBody) <> 1 OrElse _
           FollowingBodies(OtherBody) <> 0 Then Continue For
        Dim As LongInt HeaderSlot = Schema27Rows(Bodies(BodySlot).HeaderRow).WorkValue
        If HeaderSlot < 1 OrElse HeaderSlot > StatementCount Then
            FailureText = "conditional assignment header owner is missing": Return 0
        End If
        ' Expanded macro replay belongs to its existing provider. This bounded
        ' statement-to-expression rule keeps only the accepted original arm.
        If Frame(HeaderSlot).NeedsEager <> 0 Then Continue For
        Dim As LongInt FirstSlot = BodyFirst(BodySlot), SecondSlot = BodyFirst(OtherBody)
        If FirstSlot < 1 OrElse FirstSlot > StatementCount OrElse _
           SecondSlot < 1 OrElse SecondSlot > StatementCount Then
            FailureText = "conditional assignment body owner is missing": Return 0
        End If
        If DestinationCounts(FirstSlot) <> 1 OrElse DestinationCounts(SecondSlot) <> 1 Then Continue For
        If StoreSlots(FirstSlot) = 0 OrElse StoreSlots(SecondSlot) = 0 Then Continue For
        If ProductConditionalSameDestination(Destinations(FirstSlot), Destinations(SecondSlot)) = 0 Then Continue For
        If ConditionalReadabilityAssignment(Statements(HeaderSlot).ExpressionRow, _
            Stores(StoreSlots(FirstSlot)).Input.RightRow, Stores(StoreSlots(SecondSlot)).Input.RightRow, _
            Destinations(FirstSlot), WorkLeft, FailureText) = 0 Then
            If Len(FailureText) Then Return 0
            Continue For
        End If
        With Frame(HeaderSlot)
            If AppendCompilerBooleanFinding(Findings(), FindingCount, RuleId, CategoryText, .ConditionalPath, _
                .ConditionalLine, .ConditionalColumn, MessageText, FailureText) = 0 Then Return 0
        End With
    Next BodySlot
    Return -1
End Function

' -------------------------------------------------------------------------
' Original IIf operands and atomic publication
' -------------------------------------------------------------------------

Sub RunConditionalReadabilityChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 Then Exit Sub
    Dim As Integer CheckAssignment = RuleIsEnabled("FBL-BOOL-046", "bool")
    Dim As Integer CheckIif = RuleIsEnabled("FBL-BOOL-047", "bool")
    If CheckAssignment = 0 AndAlso CheckIif = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: conditional readability requires a current compiler model for " + RootPath
        Exit Sub
    End If
    Dim As CompilerBooleanFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount, WorkLeft = CONDITIONAL_BRANCH_WORK_LIMIT
    Dim As String FailureText
    Dim As Integer Valid
    Do
        If IndexCompilerBooleanExpressions(FailureText) = 0 Then Exit Do
        If CheckIif Then
            ' Preparation belongs to the active model, including a model
            ' restored after another provider's expanded-source replay.
            If CompleteIifPrepare(WorkLeft, FailureText) = 0 Then Exit Do
            Dim As IifExpressionInput Inputs()
            Dim As LongInt InputCount
            If IndexIifExpressionInputs(Inputs(), InputCount) = 0 Then
                FailureText = "conditional readability IIf input coverage is incomplete": Exit Do
            End If
            Dim As String RuleId = "FBL-BOOL-047", CategoryText = "bool"
            Dim As String MessageText = "invert the Boolean IIf condition and swap its arms to avoid Not; no automatic rewrite."
            For Slot As LongInt = 1 To InputCount
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "conditional readability IIf budget exceeded": Exit For
                With Inputs(Slot)
                    If ConditionalReadabilityCompleteIIf(.ExpressionRow, .ConditionRow, .TrueRow, .FalseRow, _
                        WorkLeft, FailureText) = 0 Then
                        If Len(FailureText) Then Exit For
                        Continue For
                    End If
                    Dim As String SitePath
                    Dim As Integer SiteLine, SiteColumn
                    BooleanExpressionSite RootPath, .ExpressionRow, 0, SitePath, SiteLine, SiteColumn
                    If SiteLine < 1 Then
                        FailureText = "conditional readability IIf physical site is missing": Exit For
                    End If
                    If AppendCompilerBooleanFinding(Pending(), PendingCount, RuleId, CategoryText, SitePath, _
                        SiteLine, SiteColumn, MessageText, FailureText) = 0 Then Exit For
                End With
            Next Slot
            If WorkLeft < 0 OrElse Len(FailureText) Then Exit Do
        End If
        If CheckAssignment Then
            If ProductCollectConditionalAssignments(RootPath, Pending(), PendingCount, WorkLeft, FailureText) = 0 Then Exit Do
        End If
        Valid = -1
        Exit Do
    Loop
    If Valid = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    For Slot As LongInt = 1 To PendingCount
        With Pending(Slot)
            ConstantReportAt .SitePath, .SiteLine, .SiteColumn, .RuleId, .MessageText, .CategoryText
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_conditional_readability_checks.bi
