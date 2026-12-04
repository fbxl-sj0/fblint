' Project: fb-linter
' File: fb_linter_branch_clone_bodies.bi
' Purpose: Compare complete compiler-owned conditional bodies recursively.
' Responsibilities: Nested control structure, selected operations and exact sites.
' This file intentionally does NOT parse source, move code or infer call purity.
#Ifndef FB_LINTER_BRANCH_CLONE_BODIES_BI
#Define FB_LINTER_BRANCH_CLONE_BODIES_BI

Const BRANCH_CLONE_BODY_KEY_LIMIT As LongInt = 1024 * 1024
' Reserve a bounded 80 MiB for the receiver index inside the shared branch budget.
Const BRANCH_CLONE_WITH_MEMORY_LIMIT As LongInt = 80 * 1024 * 1024

Type BranchCloneWithInput
    PropertyRow As LongInt
    BlockRow As LongInt
    OwnerId As LongInt
    ModuleOrdinal As LongInt
    ExpressionRow As LongInt
    BaseSymbolId As LongInt
    PointerReceiver As Integer
    ScopeId As LongInt
    LocalStart As LongInt
    LocalCount As LongInt
    ScopeMarkerSeen As Integer
    BaseMarkerSeen As Integer
    ExpressionMarkerSeen As Integer
End Type

' Every index belongs to this synchronous rule invocation. Reader scratch and
' other policies' selected bindings remain untouched. Cached arm keys include
' all nested conditions, alternatives and ordered members, not just leaf calls.
Type BranchCloneBodies
    Groups(Any) As SharedBranchGroup
    Arms(Any) As SharedBranchArm
    Conditions(Any) As IfConditionInput
    SelectGroups(Any) As SelectInputGroup
    Alternatives(Any) As SelectInputAlternative
    Clauses(Any) As SelectInputClause
    BlockSlots(Any) As Long
    Membership(Any) As Long
    NextStatement(Any) As Long
    PreviousStatement(Any) As Long
    OpenBlocks(Any) As Long
    CloseBlocks(Any) As Long
    FirstChild(Any) As Long
    NextChild(Any) As Long
    ConditionRows(Any) As Long
    SelectSlots(Any) As Long
    ClauseSlots(Any) As Long
    FirstAlternative(Any) As Long
    NextAlternative(Any) As Long
    LabelBlocks(Any) As Long
    LabelRoles(Any) As UByte
    Heads(Any) As LongInt
    Links(Any) As LongInt
    ArmKeys(Any) As String
    ArmState(Any) As UByte
    BindingKeys(Any) As String
    BoundSymbols(Any) As Long
    DeclGroups(Any) As DeclarationInputGroup
    DeclInputs(Any) As DeclarationTypeInput
    DeclSlots(Any) As Long
    ForCounters(Any) As LongInt
    Unevaluated(Any) As UByte
    ArrayShapes(Any) As String
    DescriptorSymbols(Any) As Long
    OriginalArms(Any) As IfArmInput
    OriginalSlots(Any) As Long
    WithReceiverSlots(Any) As Long
    WithReceivers(Any) As BranchCloneWithInput
    WithReceiverLocalSymbols(Any) As Long
    WithReceiverLocalProperties(Any) As Long
    WithReceiverLocalMarkers(Any) As UByte
    WithReceiverLocalSeenSymbols(Any) As Long
    WithReceiverScopeLocalCounts(Any) As LongInt
    WithReceiverScopeSeen(Any) As UByte
    Graph As PointerGuardGraph
    CurrentPath As String
    BoundCount As LongInt
    GroupCount As LongInt
    ArmCount As LongInt
    ConditionCount As LongInt
    SelectCount As LongInt
    AlternativeCount As LongInt
    WithReceiverCount As LongInt
    WithReceiverLocalCount As LongInt
    WorkLeft As LongInt
    FailureText As String
End Type

Declare Function BranchCloneStatement(ByVal StatementRow As LongInt, ByRef Bodies As BranchCloneBodies, _
    ByVal Depth As Integer) As String
Declare Function BranchCloneArm(ByVal ArmSlot As LongInt, ByRef Bodies As BranchCloneBodies, _
    ByVal Depth As Integer) As String

Private Function BranchCloneAppend(ByRef KeyText As String, ByRef PartText As String, _
    ByRef Bodies As BranchCloneBodies) As Integer
    If Len(PartText) = 0 Then Return 0
    Bodies.WorkLeft -= Len(PartText) + 32
    If Bodies.WorkLeft < 0 OrElse Len(KeyText) + Len(PartText) + 32 > BRANCH_CLONE_BODY_KEY_LIMIT Then
        Bodies.FailureText = "branch clone body key budget exceeded": Return 0
    End If
    KeyText += EquivalentBranchPart(PartText)
    Return -1
End Function

#Include Once "fb_linter_branch_clone_nodes.bi"

Private Function BranchCloneExpression(ByVal ExpressionRow As LongInt, ByVal OwnerId As LongInt, _
    ByRef Bodies As BranchCloneBodies, ByVal Depth As Integer = 0) As String
    If ExpressionRow < 1 Then Bodies.FailureText = "branch clone original input is missing": Return ""
    Bodies.WorkLeft -= 1
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse Bodies.WorkLeft < 0 Then Bodies.WorkLeft = -1: Return ""
    Dim As LongInt IifRow = Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "original-iif-inputs")
    If IifRow Then
        Dim As String IifKey = "conditional:" + Schema27Value(ExpressionRow, 12) + ":" + Schema27Value(ExpressionRow, 14)
        For Ordinal As Integer = 0 To 2
            Dim As String InputKey = BranchCloneExpression(Schema27Find("E", FblintTsvField(Schema27Value(IifRow, 4), Ordinal)), OwnerId, Bodies, Depth + 1)
            If BranchCloneAppend(IifKey, InputKey, Bodies) = 0 Then Return ""
        Next Ordinal
        Return IifKey
    End If
    ExpressionRow = PointerGuardResolve(ExpressionRow, Bodies.Graph, Bodies.WorkLeft)
    If ExpressionRow < 1 Then Return ""
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    Dim As String KindText = Schema27Value(OperandRow, 2)
    If KindText = "group" Then Return BranchCloneExpression(Schema27Find("E", Schema27Value(OperandRow, 4)), OwnerId, Bodies, Depth + 1)
    If KindText = "binary" OrElse KindText = "unary" OrElse KindText = "cast" Then
        If Schema27Value(ExpressionRow, 11) = "overloaded" Then Return ""
        Dim As String KeyText = KindText + ":" + Schema27Value(OperandRow, 3) + ":" + _
            Schema27Value(ExpressionRow, 12) + ":" + Schema27Value(ExpressionRow, 14)
        Dim As String LeftKey = BranchCloneExpression(Schema27Find("E", Schema27Value(OperandRow, 4)), OwnerId, Bodies, Depth + 1)
        If BranchCloneAppend(KeyText, LeftKey, Bodies) = 0 Then Return ""
        If KindText = "binary" Then
            Dim As String RightKey = BranchCloneExpression(Schema27Find("E", Schema27Value(OperandRow, 5)), OwnerId, Bodies, Depth + 1)
            If BranchCloneAppend(KeyText, RightKey, Bodies) = 0 Then Return ""
        End If
        For Side As Integer = 0 To 1
            Dim As LongInt SelectedRow = NumericSelectedOperand(Schema27Number(ExpressionRow, 1), Side)
            If SelectedRow Then KeyText += ":selected:" + Schema27Value(SelectedRow, 12) + ":" + Schema27Value(SelectedRow, 14)
        Next Side
        Return KeyText
    End If
    If Schema27Number(ExpressionRow, 8) = 17 AndAlso NumericSemanticValue(ExpressionRow) = 0 Then
        Dim As String SymbolKey = BranchCloneSymbol(Schema27Number(ExpressionRow, 13), OwnerId, Bodies, Bodies.WorkLeft, Bodies.FailureText)
        If Len(SymbolKey) Then Return "variable:" + Schema27Value(ExpressionRow, 12) + ":" + Schema27Value(ExpressionRow, 14) + ":" + SymbolKey
        Return ""
    End If
    Dim As Integer CallCount
    Return IfChainCallExpressionKey(ExpressionRow, OwnerId, Bodies.Graph, CallCount, _
        Bodies.WorkLeft, Bodies.FailureText)
End Function

#Include Once "fb_linter_branch_clone_with.bi"

' EXIT/CONTINUE keep the compiler-selected target. Two independently lowered
' loops have different label identities; their corresponding lexical ancestor
' and opening/closing role establish equivalence. A GOTO to external storage
' keeps its actual canonical target instead of guessing a label from spelling.
Private Function BranchCloneTransfer(ByVal StatementRow As LongInt, ByVal NodeId As LongInt, ByRef Bodies As BranchCloneBodies) As String
    Dim As LongInt TargetId
    If NodeId < 1 Then Return ""
    With ContractNodes(NodeId)
        If .ClassId <> 7 OrElse .BranchKind <> "unconditional" OrElse .BranchTargetId < 1 Then Return ""
        TargetId = EnumCanonicalSymbolId(.BranchTargetId)
    End With
    If TargetId < 1 OrElse TargetId > UBound(Bodies.LabelBlocks) Then
        Bodies.FailureText = "branch clone transfer target is missing": Return ""
    End If
    Dim As LongInt TargetBlock = Bodies.LabelBlocks(TargetId)
    If TargetBlock = 0 Then Return "target:" + LTrim(Str(TargetId))
    Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
    For Distance As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        Bodies.WorkLeft -= 1: If Bodies.WorkLeft < 0 Then Return ""
        If BlockRow = TargetBlock Then Return "ancestor:" + LTrim(Str(Distance)) + ":" + LTrim(Str(Bodies.LabelRoles(TargetId)))
        If BlockRow < 1 Then Exit For
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Next Distance
    Return "target:" + LTrim(Str(TargetId))
End Function

Private Function BranchCloneSite(ByVal StatementRow As LongInt, ByRef Site As FormalSpanFinding, _
    ByRef Bodies As BranchCloneBodies) As Integer
    Dim As LongInt LocationRow = Schema27Find("LOC", "statement", Schema27Value(StatementRow, 1), "opening-token")
    If Schema27Value(LocationRow, 11) <> "mapped" Then
        Dim As LongInt MacroRoot = SharedBranchMacroRoot(StatementRow, Bodies.WorkLeft, Bodies.FailureText)
        Dim As String MacroName
        If DeniedApiMacroSite(MacroRoot, LocationRow, MacroName, Bodies.WorkLeft, Bodies.FailureText) = 0 Then Return 0
    End If
    Dim As AssignmentStorage Storage
    Storage.LocationRow = LocationRow
    Return SelfAssignmentSite(Storage, Site, Bodies.WorkLeft, Bodies.FailureText)
End Function

Private Function BranchCloneArmSite(ByVal ArmSlot As LongInt, ByRef Site As FormalSpanFinding, _
    ByRef Bodies As BranchCloneBodies) As Integer
    If Bodies.Groups(Bodies.Arms(ArmSlot).GroupSlot).IsSelect Then _
        Return BranchCloneSite(Bodies.Arms(ArmSlot).HeaderRow, Site, Bodies)
    Dim As LongInt OriginalSlot = Bodies.OriginalSlots(ArmSlot)
    If OriginalSlot < 1 Then Bodies.FailureText = "branch clone original arm site is missing": Return 0
    ' Inline arms share an ST header. Their independent LOC arm markers keep
    ' the later ELSE site distinct from the opening IF token on that line.
    Return EquivalentBranchArmSite(Bodies.OriginalArms(OriginalSlot), Site, Bodies.WorkLeft, Bodies.FailureText)
End Function

Private Function BranchCloneLoopCondition(ByVal StatementRow As LongInt, ByRef Bodies As BranchCloneBodies) As String
    Dim As String OwnerText = Schema27Value(StatementRow, 4), StatementText = Schema27Value(StatementRow, 1)
    Dim As LongInt KindRow = Schema27Find("K", "symbol", OwnerText, "loop-condition-kind:" + StatementText)
    Dim As LongInt InputRow = Schema27Find("K", "symbol", OwnerText, "loop-condition-expression:" + StatementText)
    If KindRow < 1 OrElse InputRow < 1 Then Bodies.FailureText = "branch clone loop input is missing": Return ""
    Dim As String KeyText = Schema27Value(KindRow, 4)
    If Schema27Value(InputRow, 4) <> "0" Then
        Dim As String InputKey = BranchCloneExpression(Schema27Find("E", Schema27Value(InputRow, 4)), _
            Schema27Number(StatementRow, 4), Bodies)
        If BranchCloneAppend(KeyText, InputKey, Bodies) = 0 Then Return ""
    End If
    Return KeyText
End Function

Private Function BranchCloneBlock(ByVal BlockRow As LongInt, ByRef Bodies As BranchCloneBodies, _
    ByVal Depth As Integer) As String
    Bodies.WorkLeft -= 1
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse Bodies.WorkLeft < 0 Then Bodies.WorkLeft = -1: Return ""
    Dim As String KindText = Schema27Value(BlockRow, 5), KeyText = KindText
    Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(BlockRow, 3))
    Dim As LongInt OwnerId = Schema27Number(HeaderRow, 4), GroupSlot = Bodies.BlockSlots(BlockRow)
    Dim As LongInt WithSavedBindings
    If KindText = "if" OrElse KindText = "select" Then
        If GroupSlot < 1 Then Bodies.FailureText = "branch clone nested arm owner is missing": Return ""
        If KindText = "select" Then
            Dim As LongInt SelectSlot = Bodies.SelectSlots(BlockRow)
            If SelectSlot < 1 Then Bodies.FailureText = "branch clone selector is missing": Return ""
            Dim As String SelectorKey = BranchCloneExpression(Bodies.SelectGroups(SelectSlot).SelectorRow, OwnerId, Bodies)
            If BranchCloneAppend(KeyText, SelectorKey, Bodies) = 0 Then Return ""
            KeyText += ":constant:" + LTrim(Str(Bodies.SelectGroups(SelectSlot).IsConstant))
        End If
        Dim As LongInt ArmSlot = Bodies.Groups(GroupSlot).FirstArm
        Do While ArmSlot > 0
            Bodies.WorkLeft -= 1: If Bodies.WorkLeft < 0 Then Return ""
            Dim As LongInt ArmHeader = Bodies.Arms(ArmSlot).HeaderRow
            Dim As String HeaderKey
            If KindText = "if" Then
                If Bodies.ConditionRows(ArmHeader) Then
                    HeaderKey = BranchCloneExpression(Bodies.ConditionRows(ArmHeader), OwnerId, Bodies)
                Else
                    HeaderKey = "else"
                End If
            Else
                Dim As LongInt ClauseSlot = Bodies.ClauseSlots(ArmHeader)
                If ClauseSlot < 1 Then Bodies.FailureText = "branch clone case clause is missing": Return ""
                HeaderKey = "case:" + LTrim(Str(Bodies.Clauses(ClauseSlot).IsElse))
                Dim As LongInt AlternativeSlot = Bodies.FirstAlternative(ClauseSlot)
                Do While AlternativeSlot > 0
                    Bodies.WorkLeft -= 1: If Bodies.WorkLeft < 0 Then Return ""
                    With Bodies.Alternatives(AlternativeSlot)
                        Dim As String AlternativeKey = LTrim(Str(.Kind)) + ":" + LTrim(Str(.Operation))
                        Dim As String FirstKey = BranchCloneExpression(.FirstRow, OwnerId, Bodies)
                        If BranchCloneAppend(AlternativeKey, FirstKey, Bodies) = 0 Then Return ""
                        If .LastRow > 0 Then
                            Dim As String LastKey = BranchCloneExpression(.LastRow, OwnerId, Bodies)
                            If BranchCloneAppend(AlternativeKey, LastKey, Bodies) = 0 Then Return ""
                        End If
                        If BranchCloneAppend(HeaderKey, AlternativeKey, Bodies) = 0 Then Return ""
                    End With
                    AlternativeSlot = Bodies.NextAlternative(AlternativeSlot)
                Loop
            End If
            Dim As String ArmKey = BranchCloneArm(ArmSlot, Bodies, Depth + 1)
            If BranchCloneAppend(KeyText, HeaderKey, Bodies) = 0 OrElse _
               BranchCloneAppend(KeyText, ArmKey, Bodies) = 0 Then Return ""
            ArmSlot = Bodies.Arms(ArmSlot).NextArm
        Loop
        Return KeyText
    End If
    Select Case KindText
    Case "while", "do"
        Dim As String ConditionKey = BranchCloneLoopCondition(HeaderRow, Bodies)
        If BranchCloneAppend(KeyText, ConditionKey, Bodies) = 0 Then Return ""
    Case "with"
        Dim As String WithHeaderKey = BranchCloneWithHeaderKey(BlockRow, OwnerId, Bodies, WithSavedBindings)
        If BranchCloneAppend(KeyText, WithHeaderKey, Bodies) = 0 Then Return ""
    Case "scope"
    Case "for"
        Dim As LongInt CounterId = Bodies.ForCounters(HeaderRow)
        If CounterId < 1 Then Bodies.FailureText = "branch clone FOR counter is missing": Return ""
        Dim As String CounterText = LTrim(Str(CounterId)), HeaderText = Schema27Value(HeaderRow, 1)
        Dim As LongInt CounterRow = Schema27Find("K", "symbol", CounterText, "for-counter:" + HeaderText)
        If Schema27Value(CounterRow, 4) = "local" Then
            If BranchCloneBind(CounterId, Bodies.CurrentPath + ".counter", Bodies) = 0 Then Return ""
        End If
        Dim As String CounterKey = BranchCloneSymbol(CounterId, OwnerId, Bodies, Bodies.WorkLeft, Bodies.FailureText)
        If BranchCloneAppend(KeyText, CounterKey, Bodies) = 0 Then Return ""
        Dim As String Properties(0 To 2) = {"for-start-expression:", "for-limit-expression:", "for-step-selected-expression:"}
        For Slot As Integer = 0 To 2
            Dim As LongInt InputRow = Schema27Find("K", "symbol", CounterText, Properties(Slot) + HeaderText)
            Dim As String InputKey = BranchCloneExpression(Schema27Find("E", Schema27Value(InputRow, 4)), OwnerId, Bodies)
            If BranchCloneAppend(KeyText, InputKey, Bodies) = 0 Then Return ""
        Next Slot
    Case Else: Return ""
    End Select
    Dim As LongInt ClosingRow = Schema27Find("ST", Schema27Value(Schema27Find("BEND", Schema27Value(BlockRow, 1)), 2))
    If ClosingRow < 1 Then Bodies.FailureText = "branch clone block closure is missing": Return ""
    Dim As LongInt StatementRow = Bodies.FirstChild(BlockRow), ChildOrdinal
    Dim As String ParentPath = Bodies.CurrentPath
    Do While StatementRow > 0
        Bodies.WorkLeft -= 1: If Bodies.WorkLeft < 0 Then Return ""
        If StatementRow <> ClosingRow Then
            ChildOrdinal += 1: Bodies.CurrentPath = ParentPath + ".child" + LTrim(Str(ChildOrdinal))
            Dim As String StatementKey = BranchCloneStatement(StatementRow, Bodies, Depth + 1)
            If BranchCloneAppend(KeyText, StatementKey, Bodies) = 0 Then Return ""
        End If
        StatementRow = Bodies.NextChild(StatementRow)
    Loop
    Bodies.CurrentPath = ParentPath
    If KindText = "do" Then
        Dim As String ConditionKey = BranchCloneLoopCondition(ClosingRow, Bodies)
        If BranchCloneAppend(KeyText, ConditionKey, Bodies) = 0 Then Return ""
    End If
    If KindText = "with" Then BranchCloneRollback WithSavedBindings, Bodies
    Return KeyText
End Function

Function BranchCloneStatement(ByVal StatementRow As LongInt, ByRef Bodies As BranchCloneBodies, _
    ByVal Depth As Integer) As String
    Bodies.WorkLeft -= 1
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse Bodies.WorkLeft < 0 Then Bodies.WorkLeft = -1: Return ""
    If Bodies.OpenBlocks(StatementRow) Then Return BranchCloneBlock(Bodies.OpenBlocks(StatementRow), Bodies, Depth + 1)
    Dim As LongInt EndRow = Schema27Find("STE", Schema27Value(StatementRow, 1))
    If Schema27Value(EndRow, 3) <> "parsed" Then Bodies.FailureText = "branch clone statement is incomplete": Return ""
    Dim As LongInt DeclSlot = Bodies.DeclSlots(StatementRow)
    Dim As String KeyText = Schema27Value(EndRow, 2)
    If DeclSlot Then
        If Schema20Choice(Bodies.DeclGroups(DeclSlot).KindText, "|dim|var|") = 0 Then Return ""
        For Ordinal As LongInt = 1 To Bodies.DeclGroups(DeclSlot).Count
            Dim As LongInt SymbolId = Schema27Number(Bodies.DeclInputs(Bodies.DeclGroups(DeclSlot).Offset + Ordinal).SymbolRow, 1)
            If BranchCloneBind(SymbolId, Bodies.CurrentPath + ".decl" + LTrim(Str(Ordinal)), Bodies) = 0 Then Return ""
            Dim As String DeclKey = BranchCloneSymbol(SymbolId, Schema27Number(StatementRow, 4), Bodies, Bodies.WorkLeft, Bodies.FailureText)
            If BranchCloneAppend(KeyText, DeclKey, Bodies) = 0 Then Return ""
        Next Ordinal
    ElseIf Schema20Choice(Schema27Value(EndRow, 2), "|call-or-assignment|intrinsic|compound|declaration|") = 0 Then
        Return ""
    End If
    Dim As LongInt NodeId = Bodies.Heads(StatementRow)
    If NodeId = 0 Then
        If Schema20Choice(Schema27Value(EndRow, 2), "|call-or-assignment|declaration|") Then _
            Bodies.FailureText = "branch clone parsed statement ownership is missing"
        Return ""
    End If
    Do While NodeId > 0
        Bodies.WorkLeft -= 1: If Bodies.WorkLeft < 0 Then Return ""
        Dim As String NodeKey
        If ContractNodes(NodeId).ClassId = 7 Then
            NodeKey = BranchCloneTransfer(StatementRow, NodeId, Bodies)
            If Len(NodeKey) Then NodeKey = "transfer:" + Schema27Value(StatementRow, 9) + ":" + NodeKey
        Else
            NodeKey = BranchCloneNodeKey(NodeId, Schema27Number(StatementRow, 1), Schema27Number(StatementRow, 4), _
                Bodies, Bodies.WorkLeft, Bodies.FailureText)
        End If
        If BranchCloneAppend(KeyText, NodeKey, Bodies) = 0 Then Return ""
        NodeId = Bodies.Links(NodeId)
    Loop
    Return KeyText
End Function

Function BranchCloneArm(ByVal ArmSlot As LongInt, ByRef Bodies As BranchCloneBodies, ByVal Depth As Integer) As String
    Bodies.WorkLeft -= 1
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse Bodies.WorkLeft < 0 Then Bodies.WorkLeft = -1: Return ""
    If Bodies.ArmState(ArmSlot) Then Bodies.FailureText = "branch clone arm ownership is cyclic": Return ""
    Bodies.ArmState(ArmSlot) = 1
    Dim As LongInt SavedBindings = Bodies.BoundCount
    Dim As String ParentPath = Bodies.CurrentPath
    Dim As String KeyText = "body"
    Dim As LongInt StatementRow = Bodies.Arms(ArmSlot).FirstStatement, SeenCount
    Do While StatementRow > 0
        Bodies.WorkLeft -= 1: SeenCount += 1
        If Bodies.WorkLeft < 0 OrElse SeenCount > Bodies.Arms(ArmSlot).Count Then Bodies.WorkLeft = -1: Return ""
        Bodies.CurrentPath = ParentPath + ".member" + LTrim(Str(SeenCount))
        Dim As String StatementKey = BranchCloneStatement(StatementRow, Bodies, Depth + 1)
        If BranchCloneAppend(KeyText, StatementKey, Bodies) = 0 Then KeyText = "": Exit Do
        StatementRow = Bodies.NextStatement(StatementRow)
    Loop
    If Len(KeyText) AndAlso SeenCount <> Bodies.Arms(ArmSlot).Count Then
        Bodies.FailureText = "branch clone arm closure is incomplete": Return ""
    End If
    BranchCloneRollback SavedBindings, Bodies
    Bodies.CurrentPath = ParentPath: Bodies.ArmState(ArmSlot) = 0
    Return KeyText
End Function

' -------------------------------------------------------------------------
' One-pass ownership indexes
' -------------------------------------------------------------------------
Private Function BranchCloneNativeIndex(ByRef Bodies As BranchCloneBodies, Active() As UByte) As Integer
    ReDim Bodies.Heads(0 To Schema27RowCount), Bodies.Links(0 To UBound(ContractNodes))
    ReDim Active(0 To UBound(ContractNodes))
    Dim As Long Tails()
    Dim As UByte Seen()
    ReDim Tails(0 To Schema27RowCount), Seen(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("NP")
    Do While RowIndex > 0
        Bodies.WorkLeft -= 1: If Bodies.WorkLeft < 0 Then Return 0
        Dim As LongInt NodeId = Schema27Number(RowIndex, 1)
        If NodeId < 1 OrElse NodeId > UBound(Active) Then Bodies.FailureText = "branch clone phase identity is missing": Return 0
        If Schema27Value(Schema27Find("PH", Schema27Value(RowIndex, 2)), 3) = "pre-load" Then Active(NodeId) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        Bodies.WorkLeft -= 1: If Bodies.WorkLeft < 0 Then Return 0
        Dim As LongInt NodeId = Schema27Number(RowIndex, 1)
        If NodeId < 1 OrElse NodeId > UBound(Active) Then Bodies.FailureText = "branch clone native identity is missing": Return 0
        If Active(NodeId) AndAlso Seen(NodeId) = 0 Then
            Seen(NodeId) = 1
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
            If Schema27Value(RowIndex, 3) = "root" AndAlso StatementRow > 0 Then
                If Bodies.Heads(StatementRow) = 0 Then Bodies.Heads(StatementRow) = NodeId Else _
                    Bodies.Links(Tails(StatementRow)) = NodeId
                Tails(StatementRow) = CLng(NodeId)
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' No escape classification is needed for structural equivalence. In
    ' particular, a legitimate variadic RTL formal is not a missing ByRef mode.
    ' Selected ARG modes, values and conversions remain part of each node key.
    Return -1
End Function

Private Function BranchCloneArrayShape(ByVal RowIndex As LongInt, ByRef ShapeText As String, _
    ByRef Bodies As BranchCloneBodies) As Integer
    ' Runtime extents are empty until allocation. Encode those empty fields,
    ' and retain each dimension once even when another snapshot repeats it.
    ' A's validated numeric/enum fields contain no semicolon. Sorted entries
    ' make an equivalent dimension set independent of observation order.
    Dim As String EntryText
    For FieldIndex As Integer = 2 To 6
        Dim As String ValueText = Schema27Value(RowIndex, FieldIndex)
        EntryText += EquivalentBranchPart(ValueText)
    Next FieldIndex
    EntryText += ";"
    Dim As LongInt Position = 1
    Do While Position <= Len(ShapeText)
        Bodies.WorkLeft -= 1: If Bodies.WorkLeft < 0 Then Return 0
        Dim As LongInt Ending = Instr(Position, ShapeText, ";")
        If Ending = 0 Then Bodies.FailureText = "branch clone array shape index is invalid": Return 0
        Dim As String Existing = Mid(ShapeText, Position, Ending - Position + 1)
        If Existing = EntryText Then Return -1
        If EntryText < Existing Then Exit Do
        Position = Ending + 1
    Loop
    Bodies.WorkLeft -= Len(ShapeText) + Len(EntryText)
    If Bodies.WorkLeft < 0 OrElse Len(ShapeText) + Len(EntryText) > BRANCH_CLONE_BODY_KEY_LIMIT Then Return 0
    ShapeText = Left(ShapeText, Position - 1) + EntryText + Mid(ShapeText, Position)
    Return -1
End Function

Private Function BranchCloneIndex(ByRef Bodies As BranchCloneBodies) As Integer
    ' Include array/string descriptors and native/expression indexes in the
    ' scratch allowance before allocating row-sized tables. The expression
    ' index has its separate million-identity bound and work limit.
    If Schema27RowCount * 128 + (UBound(ContractSymbols) + 1) * 96 + _
       (UBound(ContractNodes) + 1) * 64 > SHARED_BRANCH_MEMORY_LIMIT - BRANCH_CLONE_WITH_MEMORY_LIMIT Then
        Bodies.FailureText = "branch clone ownership memory budget exceeded": Return 0
    End If
    If SharedBranchIndexArms(Bodies.Groups(), Bodies.GroupCount, Bodies.Arms(), Bodies.ArmCount, _
        Bodies.BlockSlots(), Bodies.Membership(), Bodies.NextStatement(), Bodies.PreviousStatement(), _
        Bodies.Conditions(), Bodies.ConditionCount, Bodies.SelectGroups(), Bodies.SelectCount, _
        Bodies.Alternatives(), Bodies.AlternativeCount, Bodies.Clauses(), Bodies.WorkLeft, Bodies.FailureText) = 0 Then Return 0
    Dim As LongInt OriginalCount
    If IndexIfArmInputs(Bodies.OriginalArms(), OriginalCount) = 0 Then Bodies.FailureText = "branch clone original arm closure is incomplete": Return 0
    ReDim Bodies.OriginalSlots(0 To Bodies.ArmCount)
    Dim As Long OriginalProperties()
    ReDim OriginalProperties(0 To Schema27RowCount)
    For Slot As LongInt = 1 To OriginalCount
        OriginalProperties(Bodies.OriginalArms(Slot).PropertyRow) = CLng(Slot)
    Next Slot
    For Slot As LongInt = 1 To Bodies.ArmCount
        Dim As LongInt GroupSlot = Bodies.Arms(Slot).GroupSlot
        If Bodies.Groups(GroupSlot).IsSelect Then Continue For
        Dim As LongInt HeaderRow = Bodies.Groups(GroupSlot).HeaderRow
        Dim As String ConstructText = Schema27Value(Bodies.Groups(GroupSlot).BlockRow, 1)
        Dim As LongInt PropertyRow = Schema27Find("K", "symbol", Schema27Value(HeaderRow, 4), _
            "if-arm:" + ConstructText + ":" + LTrim(Str(Bodies.Arms(Slot).Ordinal)))
        If PropertyRow < 1 OrElse OriginalProperties(PropertyRow) = 0 Then Bodies.FailureText = "branch clone original arm owner is missing": Return 0
        Bodies.OriginalSlots(Slot) = OriginalProperties(PropertyRow)
    Next Slot
    ReDim Bodies.OpenBlocks(0 To Schema27RowCount), Bodies.CloseBlocks(0 To Schema27RowCount)
    ReDim Bodies.FirstChild(0 To Schema27RowCount), Bodies.NextChild(0 To Schema27RowCount)
    ReDim Bodies.ConditionRows(0 To Schema27RowCount), Bodies.SelectSlots(0 To Schema27RowCount)
    ReDim Bodies.ClauseSlots(0 To Schema27RowCount)
    ReDim Bodies.FirstAlternative(0 To UBound(Bodies.Clauses)), Bodies.NextAlternative(0 To Bodies.AlternativeCount)
    ReDim Bodies.ArmKeys(0 To Bodies.ArmCount), Bodies.ArmState(0 To Bodies.ArmCount)
    ReDim Bodies.LabelBlocks(0 To UBound(ContractSymbols)), Bodies.LabelRoles(0 To UBound(ContractSymbols))
    ReDim Bodies.BindingKeys(0 To UBound(ContractSymbols)), Bodies.BoundSymbols(0 To UBound(ContractSymbols))
    ReDim Bodies.ArrayShapes(0 To UBound(ContractSymbols)), Bodies.DescriptorSymbols(0 To UBound(ContractSymbols))
    ReDim Bodies.DeclSlots(0 To Schema27RowCount)
    Dim As LongInt DeclGroupCount, DeclInputCount
    Dim As Integer MissingForCapabilities
    If IndexDeclarationTypes(Bodies.DeclGroups(), DeclGroupCount, Bodies.DeclInputs(), DeclInputCount) = 0 OrElse _
       SemanticForCounterBuild(Bodies.ForCounters(), Bodies.WorkLeft, Bodies.FailureText, MissingForCapabilities) = 0 Then Return 0
    For Slot As LongInt = 1 To DeclGroupCount
        Bodies.DeclSlots(Bodies.DeclGroups(Slot).StatementRow) = CLng(Slot)
    Next Slot
    Dim As Long LastChildren(), LastAlternatives()
    ReDim LastChildren(0 To Schema27RowCount), LastAlternatives(0 To UBound(Bodies.Clauses))
    Dim As LongInt RowIndex = Schema27First("A")
    Do While RowIndex > 0
        Bodies.WorkLeft -= 1: If Bodies.WorkLeft < 0 Then Return 0
        Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 1))
        If SymbolId < 1 OrElse SymbolId > UBound(Bodies.ArrayShapes) Then Bodies.FailureText = "branch clone array identity is missing": Return 0
        If BranchCloneArrayShape(RowIndex, Bodies.ArrayShapes(SymbolId), Bodies) = 0 Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        Bodies.WorkLeft -= 1: If Bodies.WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Schema27Value(RowIndex, 3) = "symbol" AndAlso Schema27Value(RowIndex, 5) = "array-descriptor" Then
            Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 2))
            Dim As LongInt DescriptorId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 4))
            If SymbolId < 1 OrElse SymbolId > UBound(Bodies.DescriptorSymbols) OrElse DescriptorId < 1 OrElse DescriptorId > UBound(Bodies.BindingKeys) Then
                Bodies.FailureText = "branch clone array descriptor is missing": Return 0
            End If
            Bodies.DescriptorSymbols(SymbolId) = CLng(DescriptorId)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        Bodies.WorkLeft -= 1: If Bodies.WorkLeft < 0 Then Return 0
        Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
        Dim As LongInt ClosingRow = Schema27Find("ST", Schema27Value(Schema27Find("BEND", Schema27Value(RowIndex, 1)), 2))
        If HeaderRow < 1 OrElse ClosingRow < 1 OrElse Bodies.OpenBlocks(HeaderRow) Then
            Bodies.FailureText = "branch clone block ownership is incomplete": Return 0
        End If
        Bodies.OpenBlocks(HeaderRow) = CLng(RowIndex): Bodies.CloseBlocks(ClosingRow) = CLng(RowIndex)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        Bodies.WorkLeft -= 1: If Bodies.WorkLeft < 0 Then Return 0
        Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(RowIndex, 3))
        If BlockRow > 0 Then
            If Bodies.FirstChild(BlockRow) = 0 Then Bodies.FirstChild(BlockRow) = CLng(RowIndex) Else _
                Bodies.NextChild(LastChildren(BlockRow)) = CLng(RowIndex)
            LastChildren(BlockRow) = CLng(RowIndex)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To Bodies.ConditionCount
        Bodies.ConditionRows(Bodies.Conditions(Slot).StatementRow) = CLng(Bodies.Conditions(Slot).ExpressionRow)
    Next Slot
    For Slot As LongInt = 1 To Bodies.SelectCount
        Bodies.SelectSlots(Bodies.SelectGroups(Slot).ConstructRow) = CLng(Slot)
    Next Slot
    For Slot As LongInt = 1 To UBound(Bodies.Clauses)
        If Bodies.Clauses(Slot).StatementRow Then Bodies.ClauseSlots(Bodies.Clauses(Slot).StatementRow) = CLng(Slot)
    Next Slot
    For Slot As LongInt = 1 To Bodies.AlternativeCount
        Dim As LongInt ClauseSlot = Bodies.Alternatives(Slot).ClauseSlot
        If Bodies.FirstAlternative(ClauseSlot) = 0 Then Bodies.FirstAlternative(ClauseSlot) = CLng(Slot) Else _
            Bodies.NextAlternative(LastAlternatives(ClauseSlot)) = CLng(Slot)
        LastAlternatives(ClauseSlot) = CLng(Slot)
    Next Slot
    Dim As UByte Active()
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins()
    If BranchCloneNativeIndex(Bodies, Active()) = 0 Then Return 0
    ExpressionProvenanceIndex MaxExpressionId, Bodies.Unevaluated(), OriginHeads(), NextOrigins(), Bodies.WorkLeft
    If PointerGuardIndex(Bodies.Graph, Bodies.Unevaluated(), Bodies.WorkLeft, Bodies.FailureText) = 0 Then Return 0
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        Bodies.WorkLeft -= 1: If Bodies.WorkLeft < 0 Then Return 0
        If Active(NodeId) AndAlso ContractNodes(NodeId).ClassId = 21 AndAlso ContractNodes(NodeId).ParentId = 0 Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
            Dim As LongInt SymbolId = EnumCanonicalSymbolId(ContractNodes(NodeId).SymbolId)
            If StatementRow > 0 AndAlso SymbolId > 0 AndAlso SymbolId <= UBound(Bodies.LabelBlocks) Then
                If Bodies.CloseBlocks(StatementRow) Then
                    Bodies.LabelBlocks(SymbolId) = Bodies.CloseBlocks(StatementRow): Bodies.LabelRoles(SymbolId) = 2
                ElseIf Bodies.OpenBlocks(StatementRow) Then
                    Bodies.LabelBlocks(SymbolId) = Bodies.OpenBlocks(StatementRow): Bodies.LabelRoles(SymbolId) = 1
                End If
            End If
        End If
    Next NodeId
    If BranchCloneWithInputIndex(Bodies) = 0 Then Return 0
    Return -1
End Function

Sub RunBranchCloneBodyChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-BOOL-009", "bool") = 0 Then Exit Sub
    Dim As BranchCloneBodies Bodies
    Bodies.WorkLeft = SHARED_BRANCH_WORK_LIMIT
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        Bodies.FailureText = "branch clone checks require complete current compiler facts"
    Else
        Dim As String Capabilities(0 To 10) = {"if-arm-inputs", "if-condition-inputs", "select-case-inputs", "loop-condition-inputs", "lowered-ast", _
            "original-iif-inputs", "parsed-iif-input-counts", "declaration-typing-inputs", "variable-cleanup-inputs", _
            "scalar-for-bound-inputs", "scalar-for-selected-steps"}
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            For Slot As Integer = 0 To UBound(Capabilities)
                If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), Capabilities(Slot)), 3) <> "available" Then
                    Bodies.FailureText = "branch clone compiler observations are unavailable": Exit For
                End If
            Next Slot
        Next ModuleOrdinal
    End If
    If Len(Bodies.FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then RecordAnalysisFailure "fb-linter: " + Bodies.FailureText + " for " + RootPath
        Exit Sub
    End If
    If BranchCloneIndex(Bodies) = 0 AndAlso Len(Bodies.FailureText) = 0 Then Bodies.FailureText = "branch clone ownership work budget exceeded"
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    For GroupSlot As LongInt = 1 To Bodies.GroupCount
        If Len(Bodies.FailureText) OrElse Bodies.WorkLeft < 0 Then Exit For
        Dim As LongInt ArmSlot = Bodies.Groups(GroupSlot).FirstArm, PreviousArm
        Do While ArmSlot > 0
            Bodies.CurrentPath = "body"
            Bodies.ArmKeys(ArmSlot) = BranchCloneArm(ArmSlot, Bodies, 0)
            ArmSlot = Bodies.Arms(ArmSlot).NextArm
        Loop
        ArmSlot = Bodies.Groups(GroupSlot).FirstArm
        ' The upstream inner-IF concern is limited to the first executable
        ' statement. Stable local scalar keys exclude calls and mutable aliases;
        ' a repeated call must not be assumed to return the earlier result.
        If Bodies.Groups(GroupSlot).IsSelect = 0 AndAlso ArmSlot > 0 Then
            Dim As LongInt FirstRow = Bodies.Arms(ArmSlot).FirstStatement
            Dim As LongInt OuterHeader = Bodies.Groups(GroupSlot).HeaderRow
            Dim As LongInt InnerBlock = Bodies.OpenBlocks(FirstRow)
            If InnerBlock > 0 AndAlso Schema27Value(InnerBlock, 5) = "if" Then
                Dim As Integer OuterBinding, InnerBinding
                Dim As LongInt OwnerId = Schema27Number(OuterHeader, 4)
                Dim As String OuterKey = IfChainValueKey(Bodies.ConditionRows(OuterHeader), OwnerId, Bodies.Graph, OuterBinding, Bodies.WorkLeft)
                Dim As String InnerKey = IfChainValueKey(Bodies.ConditionRows(FirstRow), OwnerId, Bodies.Graph, InnerBinding, Bodies.WorkLeft)
                If Len(OuterKey) AndAlso OuterBinding AndAlso InnerBinding AndAlso OuterKey = InnerKey Then
                    Dim As FormalSpanFinding Site
                    If BranchCloneSite(OuterHeader, Site, Bodies) = 0 Then Exit For
                    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                    Pending(PendingCount) = Site: PendingCount += 1
                End If
            End If
        End If
        Do While ArmSlot > 0
            Bodies.WorkLeft -= 1: If Bodies.WorkLeft < 0 OrElse Len(Bodies.FailureText) Then Exit Do
            Dim As String CurrentKey = Bodies.ArmKeys(ArmSlot)
            Dim As LongInt OtherSlot = Bodies.Groups(GroupSlot).FirstArm
            If Bodies.Groups(GroupSlot).IsSelect Then OtherSlot = PreviousArm
            Do While OtherSlot > 0 AndAlso OtherSlot <> ArmSlot AndAlso Len(CurrentKey)
                Bodies.WorkLeft -= 1: If Bodies.WorkLeft < 0 Then Exit Do
                If CurrentKey = Bodies.ArmKeys(OtherSlot) Then
                    Dim As FormalSpanFinding Site
                    If BranchCloneArmSite(ArmSlot, Site, Bodies) = 0 Then
                        Bodies.FailureText = "branch clone arm reporting site is unavailable": Exit Do
                    End If
                    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                    Pending(PendingCount) = Site: PendingCount += 1: Exit Do
                End If
                If Bodies.Groups(GroupSlot).IsSelect Then Exit Do
                OtherSlot = Bodies.Arms(OtherSlot).NextArm
            Loop
            PreviousArm = ArmSlot: ArmSlot = Bodies.Arms(ArmSlot).NextArm
        Loop
    Next GroupSlot
    Dim As IifExpressionInput IifInputs()
    Dim As LongInt IifCount
    If Len(Bodies.FailureText) = 0 AndAlso IndexIifExpressionInputs(IifInputs(), IifCount) = 0 Then _
        Bodies.FailureText = "branch clone conditional input coverage is incomplete"
    For Slot As LongInt = 1 To IifCount
        Bodies.WorkLeft -= 1: If Bodies.WorkLeft < 0 OrElse Len(Bodies.FailureText) Then Exit For
        With IifInputs(Slot)
            Dim As LongInt Identity = Schema27Number(.ExpressionRow, 1)
            If Identity < 1 OrElse Identity > UBound(Bodies.Unevaluated) Then Bodies.FailureText = "branch clone conditional identity is invalid": Exit For
            If Bodies.Unevaluated(Identity) Then Continue For
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "expression", LTrim(Str(Identity)), "statement"), 3))
            If StatementRow = 0 Then StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "expression", LTrim(Str(Identity))), 3))
            If StatementRow = 0 Then Continue For
            Dim As String TrueKey = BranchCloneExpression(.TrueRow, Schema27Number(StatementRow, 4), Bodies)
            Dim As String FalseKey = BranchCloneExpression(.FalseRow, Schema27Number(StatementRow, 4), Bodies)
            If Len(TrueKey) = 0 OrElse TrueKey <> FalseKey Then Continue For
            Dim As FormalSpanFinding Site
            Dim As String DomainText = "expression"
            If ConditionalMappedSite(RootPath, DomainText, .ExpressionRow, Site.Path, Site.LineNumber, Site.ColumnNumber) = 0 Then
                Bodies.FailureText = "branch clone conditional reporting site is unavailable": Exit For
            End If
            If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
            Pending(PendingCount) = Site: PendingCount += 1
        End With
    Next Slot
    If BranchCloneSort(Pending(), PendingCount, Bodies.WorkLeft) = 0 Then Bodies.FailureText = "branch clone report order budget exceeded"
    If Bodies.WorkLeft < 0 Then Bodies.FailureText = "branch clone traversal work budget exceeded"
    SemanticVerifySourceInputs Bodies.WorkLeft, Bodies.FailureText
    If Len(Bodies.FailureText) Then RecordAnalysisFailure "fb-linter: " + Bodies.FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-BOOL-009"
    Dim As String MessageText = "Conditional arms contain the same compiler-selected body; preserve condition evaluation, scope and cleanup when simplifying."
    BeginFindingPublicationPlan Bodies.WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: branch clone publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "bool"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_branch_clone_bodies.bi
