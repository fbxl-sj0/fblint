' Project: fb-linter semantic infrastructure
' File: fb_linter_semantic_expression_contexts.bi
' Purpose: Keep declaration context and nested policy sites out of source heuristics.
' Responsibilities: Declaration ownership, positive code uses and expression ancestry.
' This file intentionally does NOT infer reachability, purity or missing coverage.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_EXPRESSION_CONTEXTS_BI
#Define FB_LINTER_SEMANTIC_EXPRESSION_CONTEXTS_BI

#Include Once "fb_linter_semantic_producer.bi"
#Include Once "fb_linter_semantic_expression_uses.bi"

' These are consumer scratch limits, not compiler language limits. One accepted
' synchronous model owns the arrays; resetting the model invalidates the index.
' Match the schema reader's row ceiling and keep AST/link projections bounded.
Const SEMANTIC_POLICY_ROW_LIMIT As LongInt = SCHEMA27_ROW_LIMIT
Const SEMANTIC_POLICY_LINK_LIMIT As LongInt = 1048576
Const SEMANTIC_POLICY_NODE_LIMIT As LongInt = 1048576
' ST carries native lexer IDs. The accepted AST-code version pins CONST to 335.
' This is a declaration context, not a search for that word in source text.
Const SEMANTIC_POLICY_CONST_TOKEN As LongInt = 335

Type SemanticPolicyNativeLink
    NodeRow As LongInt
    ExpressionRow As LongInt
    NextLink As LongInt
    NextExpression As LongInt
End Type

Type SemanticExpressionPolicyIndex
    Epoch As ULongInt
    UseEpoch As ULongInt
    ModelRows As LongInt
    LinkCount As LongInt
    LinkCapacity As LongInt
    Ready As Integer
    StaticStatements(Any) As UByte
    NativeFirst(Any) As LongInt
    ExpressionFirst(Any) As LongInt
    Links(Any) As SemanticPolicyNativeLink
    Uses(Any) As UByte
End Type

Sub SemanticExpressionPolicyReset(ByRef Index As SemanticExpressionPolicyIndex)
    Index.Epoch = 0: Index.UseEpoch = 0: Index.ModelRows = 0
    Index.LinkCount = 0: Index.LinkCapacity = 0: Index.Ready = 0
    Erase Index.StaticStatements
    Erase Index.NativeFirst: Erase Index.ExpressionFirst: Erase Index.Links: Erase Index.Uses
End Sub

Function SemanticExpressionPolicyLive(ByRef Index As SemanticExpressionPolicyIndex) As Integer
    Return (Schema27FactsComplete <> 0 AndAlso Index.Ready <> 0 AndAlso Index.Epoch <> 0 AndAlso _
        Index.Epoch = Schema27Epoch AndAlso Index.UseEpoch = Index.Epoch AndAlso _
        Index.ModelRows = Schema27RowCount AndAlso Index.ModelRows > 0 AndAlso _
        Index.ModelRows <= SEMANTIC_POLICY_ROW_LIMIT AndAlso _
        LBound(Index.StaticStatements) = 0 AndAlso UBound(Index.StaticStatements) = Index.ModelRows AndAlso _
        LBound(Index.NativeFirst) = 0 AndAlso UBound(Index.NativeFirst) = Index.ModelRows AndAlso _
        LBound(Index.ExpressionFirst) = 0 AndAlso UBound(Index.ExpressionFirst) = Index.ModelRows AndAlso _
        Index.LinkCapacity >= 0 AndAlso Index.LinkCapacity <= SEMANTIC_POLICY_LINK_LIMIT AndAlso _
        LBound(Index.Links) = 0 AndAlso UBound(Index.Links) = Index.LinkCapacity AndAlso _
        LBound(Index.Uses) = 0 AndAlso UBound(Index.Uses) = Index.ModelRows \ 8 AndAlso _
        Index.LinkCount >= 0 AndAlso Index.LinkCount <= UBound(Index.Links))
End Function

Function SemanticPolicyAddNativeLink(ByRef Index As SemanticExpressionPolicyIndex, ByVal NodeRow As LongInt, _
    ByVal ExpressionRow As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SemanticValueSpendWork(WorkLeft, "policy native link budget exceeded", FailureText) = 0 Then Return 0
    If NodeRow < 1 OrElse NodeRow > Index.ModelRows OrElse ExpressionRow < 1 OrElse ExpressionRow > Index.ModelRows Then
        FailureText = "policy native link endpoints are invalid": Return 0
    End If
    Dim As LongInt LinkSlot = Index.NativeFirst(NodeRow), Visits
    Do While LinkSlot > 0
        If SemanticValueSpendWork(WorkLeft, "policy native link deduplication budget exceeded", FailureText) = 0 Then Return 0
        Visits += 1
        If LinkSlot > Index.LinkCount OrElse Visits > Index.LinkCount Then FailureText = "policy native link chain is invalid": Return 0
        If Index.Links(LinkSlot).ExpressionRow = ExpressionRow Then Return -1
        LinkSlot = Index.Links(LinkSlot).NextLink
    Loop
    If LinkSlot < 0 Then FailureText = "policy native link chain is negative": Return 0
    If Index.LinkCount >= SEMANTIC_POLICY_LINK_LIMIT Then FailureText = "policy native link limit exceeded": Return 0
    If Index.LinkCount >= Index.LinkCapacity Then
        Dim As LongInt NewCapacity = (Index.LinkCapacity + 1) * 2 - 1
        If NewCapacity > SEMANTIC_POLICY_LINK_LIMIT Then NewCapacity = SEMANTIC_POLICY_LINK_LIMIT
        ReDim Preserve Index.Links(0 To NewCapacity)
        Index.LinkCapacity = NewCapacity
    End If
    Index.LinkCount += 1
    Index.Links(Index.LinkCount).NodeRow = NodeRow
    Index.Links(Index.LinkCount).ExpressionRow = ExpressionRow
    Index.Links(Index.LinkCount).NextLink = Index.NativeFirst(NodeRow)
    Index.Links(Index.LinkCount).NextExpression = Index.ExpressionFirst(ExpressionRow)
    Index.NativeFirst(NodeRow) = Index.LinkCount: Index.ExpressionFirst(ExpressionRow) = Index.LinkCount
    Return -1
End Function

' -------------------------------------------------------------------------
' Native operation use when optimisation replaces the original BOP node
' -------------------------------------------------------------------------

Function SemanticPolicyNativeBranch(ByVal NodeRow As LongInt, ByVal AncestorRow As LongInt, _
    ByRef BranchText As String, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    BranchText = ""
    Do While NodeRow > AncestorRow
        If SemanticValueSpendWork(WorkLeft, "policy native operand ancestry budget exceeded", FailureText) = 0 Then Return 0
        If Schema27Value(NodeRow, 3) = "root" Then Return -1
        Dim As LongInt ParentRow = Schema27Find("N", Schema27Value(NodeRow, 2))
        If ParentRow < 1 OrElse ParentRow >= NodeRow Then FailureText = "policy native operand parent is invalid": Return 0
        If ParentRow = AncestorRow Then BranchText = Schema27Value(NodeRow, 3): Return -1
        NodeRow = ParentRow
    Loop
    Return -1
End Function

Function SemanticPolicyNativeOperator(ByRef SourceOperator As String, ByRef NativeOperator As String) As Integer
    If SourceOperator = NativeOperator Then Return -1
    ' FBC can replace subtraction with addition of a negated constant, or
    ' division with multiplication by a reciprocal. This proves a code use,
    ' not value equality, operand order or permission to rewrite source.
    If (SourceOperator = "add" OrElse SourceOperator = "subtract") AndAlso _
       (NativeOperator = "add" OrElse NativeOperator = "subtract") Then Return -1
    If (SourceOperator = "multiply" OrElse SourceOperator = "divide") AndAlso _
       (NativeOperator = "multiply" OrElse NativeOperator = "divide") Then Return -1
    Return (SourceOperator = "power" AndAlso NativeOperator = "multiply")
End Function

Function SemanticExpressionPolicyRecoverUses(ByRef Index As SemanticExpressionPolicyIndex, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt OperatorRow = Schema27First("EX")
    Do While OperatorRow > 0
        If SemanticValueSpendWork(WorkLeft, "policy original use recovery budget exceeded", FailureText) = 0 Then Return 0
        Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(OperatorRow, 1))
        If Schema27Value(OperatorRow, 2) = "binary" AndAlso Schema27Number(ExpressionRow, 8) = 3 AndAlso _
           Schema27Value(ExpressionRow, 11) = "builtin" AndAlso _
           (Index.Uses(ExpressionRow \ 8) And CUByte(1 Shl (ExpressionRow And 7))) = 0 Then
            Dim As SemanticExpressionFact Parent, LeftFact, RightFact
            If SemanticExpressionRead(Schema27Number(OperatorRow, 1), Parent) = 0 OrElse _
               SemanticExpressionRead(Schema27Number(OperatorRow, 4), LeftFact) = 0 OrElse _
               SemanticExpressionRead(Schema27Number(OperatorRow, 5), RightFact) = 0 Then
                FailureText = "policy original operation operands are unavailable": Return 0
            End If
            If SemanticExpressionIsNumeric(Parent) Then
                Dim As LongInt LeftSlot = Index.ExpressionFirst(LeftFact.RowIndex), LeftVisits
                Do While LeftSlot > 0
                    If SemanticValueSpendWork(WorkLeft, "policy original left observation budget exceeded", FailureText) = 0 Then Return 0
                    LeftVisits += 1
                    If LeftSlot > Index.LinkCount OrElse LeftVisits > Index.LinkCount Then FailureText = "policy original left observation chain is invalid": Return 0
                    Dim As LongInt ChildRow = Index.Links(LeftSlot).NodeRow
                    Do While Schema27Value(ChildRow, 3) <> "root"
                        If SemanticValueSpendWork(WorkLeft, "policy original operation ancestor budget exceeded", FailureText) = 0 Then Return 0
                        Dim As String LeftBranch = Schema27Value(ChildRow, 3)
                        Dim As LongInt NativeRow = Schema27Find("N", Schema27Value(ChildRow, 2))
                        If NativeRow < 1 OrElse NativeRow >= ChildRow Then FailureText = "policy original operation parent is invalid": Return 0
                        Dim As String SourceOperator = Schema27Value(OperatorRow, 3), NativeOperator = Schema27Value(NativeRow, 6)
                        If (LeftBranch = "left" OrElse LeftBranch = "right") AndAlso _
                           Schema27Number(NativeRow, 4) = 3 AndAlso Schema27Value(NativeRow, 7) = "builtin" AndAlso _
                           Schema27Rows(NativeRow).ModuleOrdinal = Parent.ModuleOrdinal AndAlso _
                           (Schema27Number(NativeRow, 8) And &h1ff) = (Parent.Dtype And &h1ff) AndAlso _
                           Schema27Number(NativeRow, 10) = Parent.SubtypeId AndAlso _
                           SemanticPolicyNativeOperator(SourceOperator, NativeOperator) Then
                            Dim As LongInt RightSlot = Index.ExpressionFirst(RightFact.RowIndex), RightVisits
                            Do While RightSlot > 0
                                If SemanticValueSpendWork(WorkLeft, "policy original right observation budget exceeded", FailureText) = 0 Then Return 0
                                RightVisits += 1
                                If RightSlot > Index.LinkCount OrElse RightVisits > Index.LinkCount Then FailureText = "policy original right observation chain is invalid": Return 0
                                Dim As String RightBranch
                                If SemanticPolicyNativeBranch(Index.Links(RightSlot).NodeRow, NativeRow, RightBranch, WorkLeft, FailureText) = 0 Then Return 0
                                If (LeftBranch = "left" AndAlso RightBranch = "right") OrElse _
                                   (LeftBranch = "right" AndAlso RightBranch = "left") Then
                                    If SemanticPolicyAddNativeLink(Index, NativeRow, Parent.RowIndex, WorkLeft, FailureText) = 0 Then Return 0
                                    Index.Uses(Parent.RowIndex \ 8) Or= CUByte(1 Shl (Parent.RowIndex And 7))
                                    Exit Do
                                End If
                                RightSlot = Index.Links(RightSlot).NextExpression
                            Loop
                            If RightSlot < 0 Then FailureText = "policy original right observation chain is negative": Return 0
                        End If
                        ChildRow = NativeRow
                    Loop
                    LeftSlot = Index.Links(LeftSlot).NextExpression
                Loop
                If LeftSlot < 0 Then FailureText = "policy original left observation chain is negative": Return 0
            End If
        End If
        OperatorRow = Schema27Rows(OperatorRow).NextTag
    Loop
    Return -1
End Function

Function SemanticExpressionPolicyBuild(ByRef Index As SemanticExpressionPolicyIndex, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    SemanticExpressionPolicyReset Index
    If SemanticValueSpendWork(WorkLeft, "expression policy initialization budget exceeded", FailureText) = 0 Then Return 0
    If Schema27FactsComplete = 0 OrElse Schema27Epoch = 0 OrElse Schema27RowCount < 1 OrElse _
       Schema27RowCount > SEMANTIC_POLICY_ROW_LIMIT OrElse Schema27Count("N") > SEMANTIC_POLICY_NODE_LIMIT OrElse _
       Schema27Count("H") > SEMANTIC_POLICY_LINK_LIMIT OrElse _
       FblintSemanticProducerSupported(Schema27Value(Schema27First("FBCSEM"), 2)) = 0 Then
        FailureText = "expression policies require a bounded model with pinned native context codes": Return 0
    End If
    Index.Epoch = Schema27Epoch: Index.ModelRows = Schema27RowCount
    ReDim Index.StaticStatements(0 To Index.ModelRows)
    ReDim Index.NativeFirst(0 To Index.ModelRows): ReDim Index.ExpressionFirst(0 To Index.ModelRows)
    Index.LinkCapacity = Schema27Count("H")
    ReDim Index.Links(0 To Index.LinkCapacity)
    ' T names actual storage. DIM SHARED and local STATIC initializers are
    ' constant-required in FBC, unlike executable ordinary DIM initializers.
    ' Use the declaration binding's OWN edge, not the variable's statement
    ' number. Legacy unscoped variables deliberately receive the procedure's
    ' starting number in symbAddVar(), regardless of their declaration site.
    Dim As LongInt RowIndex = Schema27First("B"), BindingOrdinal
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "policy static declaration budget exceeded", FailureText) = 0 Then GoTo ExpressionPolicyFailed
        BindingOrdinal += 1
        If Schema27Value(RowIndex, 2) = "declaration" Then
            Dim As LongInt TypeRow = Schema27Find("T", Schema27Value(RowIndex, 1))
            If Schema27Value(TypeRow, 3) = "variable" AndAlso Schema27Value(TypeRow, 17) = "static" AndAlso _
               Schema27Value(TypeRow, 18) = "source" Then
                Dim As LongInt OwnRow = Schema27Find("OWN", "binding", LTrim(Str(BindingOrdinal)))
                Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnRow, 3))
                Dim As LongInt EndRow = Schema27Find("STE", Schema27Value(StatementRow, 1))
                If StatementRow = 0 OrElse Schema27Rows(StatementRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
                   Schema27Value(EndRow, 3) <> "parsed" OrElse _
                   Schema20Choice(Schema27Value(EndRow, 2), "|declaration|aggregate-member|") = 0 Then
                    FailureText = "policy static declaration statement is unavailable": GoTo ExpressionPolicyFailed
                End If
                Index.StaticStatements(StatementRow) = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "policy native expression index budget exceeded", FailureText) = 0 Then GoTo ExpressionPolicyFailed
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            If NodeRow = 0 OrElse ExpressionRow = 0 OrElse Schema27Value(RowIndex, 6) <> "0" OrElse _
               Schema27Rows(NodeRow).ModuleOrdinal <> Schema27Rows(ExpressionRow).ModuleOrdinal Then
                FailureText = "policy native expression ownership is invalid": GoTo ExpressionPolicyFailed
            End If
            If SemanticPolicyAddNativeLink(Index, NodeRow, ExpressionRow, WorkLeft, FailureText) = 0 Then GoTo ExpressionPolicyFailed
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If SemanticExpressionUsesInit(Index.Uses(), Index.UseEpoch, WorkLeft, FailureText) = 0 Then GoTo ExpressionPolicyFailed
    If SemanticExpressionPolicyRecoverUses(Index, WorkLeft, FailureText) = 0 Then GoTo ExpressionPolicyFailed
    Index.Ready = -1: FailureText = ""
    Return -1
ExpressionPolicyFailed:
    If Len(FailureText) = 0 Then FailureText = "expression policy initialization is incomplete"
    SemanticExpressionPolicyReset Index
    Return 0
End Function

Function SemanticExpressionPolicyContext(ByRef Index As SemanticExpressionPolicyIndex, ByRef Fact As SemanticExpressionFact, _
    ByRef ConstantDeclaration As Integer, ByRef HasUse As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ConstantDeclaration = 0: HasUse = 0
    If SemanticValueSpendWork(WorkLeft, "expression policy context budget exceeded", FailureText) = 0 Then Return 0
    If SemanticExpressionPolicyLive(Index) = 0 OrElse SemanticExpressionLive(Fact) = 0 OrElse Fact.StatementRow = 0 Then
        FailureText = "expression policy context handle is invalid": Return 0
    End If
    Dim As LongInt StatementRow = Fact.StatementRow
    If Schema27Rows(StatementRow).ModuleOrdinal <> Fact.ModuleOrdinal Then
        FailureText = "expression policy statement ownership is invalid": Return 0
    End If
    Dim As LongInt EndRow = Schema27Find("STE", Schema27Value(StatementRow, 1))
    If Schema27Value(EndRow, 3) <> "parsed" Then FailureText = "expression policy statement is not completely parsed": Return 0
    ConstantDeclaration = (Index.StaticStatements(StatementRow) <> 0 OrElse _
        (Schema27Value(EndRow, 2) = "declaration" AndAlso Schema27Number(StatementRow, 9) = SEMANTIC_POLICY_CONST_TOKEN))
    Return SemanticExpressionHasUse(Fact, Index.Uses(), Index.UseEpoch, HasUse, WorkLeft, FailureText)
End Function

' -------------------------------------------------------------------------
' Original and lowered descendants of already marked policy expressions
' -------------------------------------------------------------------------

Function SemanticExpressionPolicyDescendants(ByRef Index As SemanticExpressionPolicyIndex, Candidates() As UByte, _
    Covered() As UByte, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SemanticValueSpendWork(WorkLeft, "policy ancestry initialization budget exceeded", FailureText) = 0 Then Return 0
    If SemanticExpressionPolicyLive(Index) = 0 OrElse LBound(Candidates) <> 0 OrElse UBound(Candidates) <> Index.ModelRows Then
        FailureText = "policy ancestry epoch or candidate scratch is invalid": Return 0
    End If
    ReDim Covered(0 To Index.ModelRows)
    Dim As LongInt Blockers(), StackRows(), StackCount
    ReDim Blockers(0 To Index.ModelRows): ReDim StackRows(0 To 31)
    Dim As LongInt RowIndex = Schema27First("N")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "policy native ancestry budget exceeded", FailureText) = 0 Then Return 0
        Dim As LongInt Blocker
        If Schema27Value(RowIndex, 3) <> "root" Then
            Dim As LongInt ParentRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            If ParentRow = 0 OrElse ParentRow >= RowIndex Then FailureText = "policy native parent order is invalid": Return 0
            Blocker = Blockers(ParentRow)
        End If
        Dim As LongInt LinkSlot = Index.NativeFirst(RowIndex), Visits, LocalBlocker
        Do While LinkSlot > 0
            If SemanticValueSpendWork(WorkLeft, "policy native ancestry link budget exceeded", FailureText) = 0 Then Return 0
            Visits += 1
            If LinkSlot > Index.LinkCount OrElse Visits > Index.LinkCount Then FailureText = "policy native ancestry link is invalid": Return 0
            Dim As LongInt ExpressionRow = Index.Links(LinkSlot).ExpressionRow
            If ExpressionRow < 1 OrElse ExpressionRow > Index.ModelRows Then FailureText = "policy native expression row is invalid": Return 0
            If Candidates(ExpressionRow) Then
                If Blocker > 0 AndAlso Blocker <> ExpressionRow Then Covered(ExpressionRow) = 1
                ' ARG and assignment wrappers can also carry the expression's
                ' origin. They do not own its source subtree: an ARG chain may
                ' include a different, independent argument. Seed ancestry only
                ' at a node matching the original operation's class and type.
                If Schema27Number(RowIndex, 4) = Schema27Number(ExpressionRow, 8) AndAlso _
                   (Schema27Number(RowIndex, 8) And &h1ff) = (Schema27Number(ExpressionRow, 12) And &h1ff) AndAlso _
                   Schema27Number(RowIndex, 10) = Schema27Number(ExpressionRow, 14) Then LocalBlocker = ExpressionRow
            End If
            LinkSlot = Index.Links(LinkSlot).NextLink
        Loop
        If LinkSlot < 0 Then FailureText = "policy native ancestry link is negative": Return 0
        Blockers(RowIndex) = IIf(Blocker > 0, Blocker, LocalBlocker)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Original EX children survive folding and explain nested operations that
    ' no longer have separate lowered nodes. Calls with no EX use N ancestry.
    RowIndex = Schema27First("E")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "policy original ancestry seed budget exceeded", FailureText) = 0 Then Return 0
        If Candidates(RowIndex) Then
            If StackCount > UBound(StackRows) Then ReDim Preserve StackRows(0 To (UBound(StackRows) + 1) * 2 - 1)
            StackRows(StackCount) = RowIndex: StackCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Do While StackCount > 0
        If SemanticValueSpendWork(WorkLeft, "policy original ancestry budget exceeded", FailureText) = 0 Then Return 0
        StackCount -= 1
        Dim As SemanticExpressionFact Parent
        If SemanticExpressionRead(Schema27Number(StackRows(StackCount), 1), Parent) = 0 Then
            FailureText = "policy original ancestry handle is invalid": Return 0
        End If
        Dim As LongInt Children(0 To 1)
        If Parent.OperatorRow > 0 Then
            Children(0) = Schema27Number(Parent.OperatorRow, 4): Children(1) = Schema27Number(Parent.OperatorRow, 5)
        Else
            Dim As LongInt PreviousRow = Schema27Alias(Schema27Key("expression-predecessor", LTrim(Str(Parent.Identity))))
            If PreviousRow > 0 Then Children(0) = Schema27Number(PreviousRow, 4)
        End If
        For Side As Integer = 0 To 1
            If Children(Side) = 0 Then Continue For
            If SemanticValueSpendWork(WorkLeft, "policy original descendant budget exceeded", FailureText) = 0 Then Return 0
            Dim As SemanticExpressionFact Child
            If SemanticExpressionRead(Children(Side), Child) = 0 OrElse Child.Identity >= Parent.Identity OrElse _
               Child.ModuleOrdinal <> Parent.ModuleOrdinal Then
                FailureText = "policy original descendant ownership is invalid": Return 0
            End If
            If Covered(Child.RowIndex) Then Continue For
            Covered(Child.RowIndex) = 1
            If StackCount >= Index.ModelRows Then FailureText = "policy original ancestry queue limit exceeded": Return 0
            If StackCount > UBound(StackRows) Then ReDim Preserve StackRows(0 To (UBound(StackRows) + 1) * 2 - 1)
            StackRows(StackCount) = Child.RowIndex: StackCount += 1
        Next Side
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_expression_contexts.bi
