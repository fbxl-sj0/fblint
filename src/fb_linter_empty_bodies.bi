' Project: fb-linter
' File: fb_linter_empty_bodies.bi
' Purpose: Identify empty accepted control bodies without reparsing source.
' Responsibilities: Statement ownership, inline scope evidence and bounded work.
' This file intentionally does NOT prove dead code or recommend deleting tests,
' declarations, loop controls or side effects.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_EMPTY_BODIES_BI
#Define FB_LINTER_EMPTY_BODIES_BI
#Include Once "fb_linter_semantic_keywords.bi"

Const EMPTY_BODY_STATEMENT_LIMIT As LongInt = 1000000
Const EMPTY_BODY_NODE_LIMIT As LongInt = 1000000
Const EMPTY_BODY_IF As Integer = 1
Const EMPTY_BODY_ELSE As Integer = 2
Const EMPTY_BODY_CASE As Integer = 3
Const EMPTY_BODY_LOOP As Integer = 4
Const EMPTY_BODY_FOR As Integer = 5

Type EmptyControlBody
    HeaderRow As LongInt
    BlockRow As LongInt
    Kind As Integer
    HasBody As Integer
    ScopeCount As Integer
    ScopeClosed As Integer
    HasTransfer As Integer
End Type

' -------------------------------------------------------------------------
' Compiler-selected statements and control-body ownership
' -------------------------------------------------------------------------

Function AddEmptyControlBody(Bodies() As EmptyControlBody, ByRef BodyCount As LongInt, _
    ByVal BlockRow As LongInt, ByVal HeaderRow As LongInt, ByVal Kind As Integer) As LongInt
    If BodyCount >= UBound(Bodies) Then Return 0
    BodyCount += 1
    Bodies(BodyCount).BlockRow = BlockRow
    Bodies(BodyCount).HeaderRow = HeaderRow
    Bodies(BodyCount).Kind = Kind
    Return BodyCount
End Function

Function IndexEmptyBodyBlocks(Bodies() As EmptyControlBody, ByRef BodyCount As LongInt) As Integer
    Dim As LongInt RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        Schema27Rows(RowIndex).WorkCount = 0
        Schema27Rows(RowIndex).WorkValue = 0
        Schema27Rows(RowIndex).WorkOrdinal = 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("BLK")
    Dim As LongInt HeaderRow, ParentRow, EndingRow, KindValue
    Dim As String KindText
    Do While RowIndex > 0
        Schema27Rows(RowIndex).WorkCount = 0
        Schema27Rows(RowIndex).WorkValue = 0
        Schema27Rows(RowIndex).WorkOrdinal = 0
        HeaderRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
        EndingRow = Schema27Find("BEND", Schema27Value(RowIndex, 1))
        If HeaderRow = 0 OrElse EndingRow = 0 Then Return 0
        Schema27Rows(HeaderRow).WorkValue = RowIndex
        KindText = Schema27Value(RowIndex, 5)
        KindValue = 0
        Select Case KindText
        Case "if": KindValue = EMPTY_BODY_IF
        Case "for": KindValue = EMPTY_BODY_FOR
        Case "do", "while": KindValue = EMPTY_BODY_LOOP
        End Select
        If KindValue > 0 OrElse KindText = "select" Then
            Schema27Rows(RowIndex).WorkOrdinal = RowIndex
            If KindValue > 0 Then
                Schema27Rows(RowIndex).WorkCount = AddEmptyControlBody( _
                    Bodies(), BodyCount, RowIndex, HeaderRow, KindValue)
                If Schema27Rows(RowIndex).WorkCount = 0 Then Return 0
            End If
            If KindText = "if" AndAlso Schema27Value(EndingRow, 2) = Schema27Value(RowIndex, 3) Then _
                Schema27Rows(RowIndex).WorkValue = 1
        ElseIf Schema20Choice(KindText, "|procedure|type|union|enum|extern|namespace|") = 0 Then
            ParentRow = Schema27Find("BLK", Schema27Value(RowIndex, 2))
            Schema27Rows(RowIndex).WorkOrdinal = Schema27Rows(ParentRow).WorkOrdinal
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("BEND")
    Do While RowIndex > 0
        HeaderRow = Schema27Find("ST", Schema27Value(RowIndex, 2))
        ParentRow = Schema27Find("BLK", Schema27Value(RowIndex, 1))
        ' Inline IF's BEND repeats its opening statement. It is still a
        ' real statement in the enclosing arm, not a closing dispatch.
        If Schema27Value(ParentRow, 3) <> Schema27Value(RowIndex, 2) Then _
            Schema27Rows(HeaderRow).WorkCount = -1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function EmptyBodyStatementHasContent(ByVal RowIndex As LongInt, Names() As String) As Integer
    Dim As LongInt EndingRow = Schema27Find("STE", Schema27Value(RowIndex, 1))
    If Schema27Value(EndingRow, 3) <> "parsed" OrElse Schema27Rows(RowIndex).WorkCount < 0 Then Return 0
    Dim As String RouteText = Schema27Value(EndingRow, 2)
    If RouteText = "label" Then Return 0
    If RouteText = "assembly" Then
        ' The ASM container dispatch has no node of its own. Its accepted
        ' instruction dispatches supply content; a bare empty container does
        ' not. This also keeps inline ASM ownership at the actual instruction.
        Return (EmptyBodyKeyword(RowIndex, Names()) <> "ASM")
    End If
    If RouteText = "declaration" Then
        ' Unlike VBA declarations, FB storage declarations can initialize
        ' storage, evaluate bounds or call constructors. Keep them as body
        ' content even when a trivial initializer is optimized away.
        Return Schema20Choice(EmptyBodyKeyword(RowIndex, Names()), "|DIM|VAR|STATIC|REDIM|")
    End If
    Return Schema20Choice(RouteText, "|compound|call-or-assignment|intrinsic|pointer-or-assignment|assembly-line|")
End Function

Function CountEmptyBodyStatements(Bodies() As EmptyControlBody, ByRef BodyCount As LongInt, _
    Names() As String) As Integer
    Dim As LongInt RowIndex = Schema27First("ST")
    Dim As LongInt BlockRow, ControlRow, KindValue, Slot
    Dim As String KeywordText, KindText
    Do While RowIndex > 0
        BlockRow = Schema27Find("BLK", Schema27Value(RowIndex, 3))
        ControlRow = Schema27Rows(BlockRow).WorkOrdinal
        KeywordText = EmptyBodyKeyword(RowIndex, Names())
        KindText = Schema27Value(ControlRow, 5)
        KindValue = 0
        If Schema27Rows(RowIndex).WorkCount >= 0 Then
            If KindText = "if" Then
                If KeywordText = "ELSEIF" Then KindValue = EMPTY_BODY_IF
                If KeywordText = "ELSE" Then KindValue = EMPTY_BODY_ELSE
            ElseIf KindText = "select" AndAlso KeywordText = "CASE" Then
                KindValue = EMPTY_BODY_CASE
            End If
        End If
        If KindValue > 0 Then
            Slot = AddEmptyControlBody(Bodies(), BodyCount, ControlRow, RowIndex, KindValue)
            If Slot = 0 Then Return 0
            Schema27Rows(ControlRow).WorkCount = Slot
        ElseIf ControlRow > 0 AndAlso EmptyBodyStatementHasContent(RowIndex, Names()) <> 0 Then
            Schema27Rows(RowIndex).WorkCount = 1
            If Schema27Rows(ControlRow).WorkValue = 1 Then
                ' An inline ELSE has no ST record. Actual scope/node owners
                ' below partition its children; physical columns cannot.
                Schema27Rows(RowIndex).WorkOrdinal = -ControlRow
            Else
                Slot = Schema27Rows(ControlRow).WorkCount
                If Slot > 0 Then Bodies(Slot).HasBody = -1
                Schema27Rows(RowIndex).WorkOrdinal = Slot
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Inline bodies: ordered pre-load roots, scopes and resolved transfers
' -------------------------------------------------------------------------

Function CountEmptyInlineBodies(Bodies() As EmptyControlBody, ByRef BodyCount As LongInt, _
    Names() As String) As Integer
    ReDim As LongInt ScopeIds(0 To FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES)
    ReDim As LongInt ScopeSlots(0 To FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES)
    ReDim As LongInt ScopeBodies(0 To FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES)
    Dim As LongInt RowIndex = Schema27First("N")
    Dim As LongInt PhaseRow, PreviousPhase, OwnerRow, BlockRow, Slot, TargetRow
    Dim As LongInt Depth, ActiveSlot, ScopeId, ParentRow
    Dim As String NodeId, KindText
    ' H records have ordinal wire keys, not domain/subject/relation keys.
    ' Build a node-local target index once, preserving all existing aliases.
    Do While RowIndex > 0
        Schema27Rows(RowIndex).WorkValue = 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "symbol" AndAlso _
           Schema27Value(RowIndex, 5) = "branch-target" Then
            TargetRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            Schema27Rows(TargetRow).WorkValue = Schema27Find("T", Schema27Value(RowIndex, 4))
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 3) = "root" Then
            NodeId = Schema27Value(RowIndex, 1)
            PhaseRow = Schema27Find("PH", Schema27Value(Schema27Find("NP", NodeId), 2))
            If Schema27Value(PhaseRow, 3) = "pre-load" Then
                ' Symbol serialization can export initializer trees between
                ' procedure roots. Those phases do not change body scopes.
                If PhaseRow <> PreviousPhase Then
                    If Depth <> 0 Then Return 0
                    ActiveSlot = 0
                End If
                PreviousPhase = PhaseRow
                OwnerRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", NodeId), 3))
                KindText = Schema27Value(Schema27Find("K", "node", NodeId, "kind"), 4)
                If OwnerRow = 0 AndAlso ActiveSlot > 0 AndAlso KindText = "branch" Then
                    TargetRow = Schema27Rows(RowIndex).WorkValue
                    If Schema27Value(TargetRow, 18) = "source" Then Return 0
                End If
                If OwnerRow > 0 AndAlso Schema27Rows(OwnerRow).WorkOrdinal < 0 Then
                    BlockRow = -Schema27Rows(OwnerRow).WorkOrdinal
                    Slot = ActiveSlot
                    If Slot = 0 Then
                        ParentRow = Schema27Find("ST", Schema27Value(OwnerRow, 2))
                        If Schema27Value(BlockRow, 3) = Schema27Value(ParentRow, 1) AndAlso KindText = "branch" Then _
                            Slot = Schema27Rows(BlockRow).WorkCount
                    End If
                    If Slot = 0 OrElse Bodies(Slot).BlockRow <> BlockRow Then Return 0
                    Bodies(Slot).HasBody = -1
                    If KindText = "branch" Then Bodies(Slot).HasTransfer = -1
                    Schema27Rows(OwnerRow).WorkOrdinal = Slot
                End If

                BlockRow = Schema27Rows(OwnerRow).WorkValue
                If Schema27Rows(BlockRow).WorkValue <> 1 Then BlockRow = 0
                If KindText = "scope-begin" Then
                    If Depth >= UBound(ScopeIds) Then Return 0
                    ScopeId = Schema27Number(RowIndex, 9)
                    If ScopeId < 1 OrElse ScopeId > UBound(ScopeBodies) Then Return 0
                    Depth += 1
                    ScopeIds(Depth) = ScopeId
                    ScopeSlots(Depth) = ActiveSlot
                    If BlockRow > 0 Then
                        Slot = Schema27Rows(BlockRow).WorkCount
                        If Bodies(Slot).ScopeCount <> 0 Then Return 0
                        Bodies(Slot).ScopeCount = 1
                        ScopeBodies(ScopeId) = Slot
                        ActiveSlot = Slot
                    End If
                ElseIf KindText = "scope-end" Then
                    ScopeId = Schema27Number(RowIndex, 9)
                    If Depth < 1 OrElse ScopeIds(Depth) <> ScopeId Then Return 0
                    Slot = ScopeBodies(ScopeId)
                    If BlockRow > 0 AndAlso (Slot = 0 OrElse Bodies(Slot).BlockRow <> BlockRow) Then Return 0
                    If Slot > 0 Then
                        If OwnerRow <> Bodies(Slot).HeaderRow Then Return 0
                        Bodies(Slot).ScopeClosed = -1
                    End If
                    ActiveSlot = ScopeSlots(Depth)
                    Depth -= 1
                ElseIf KindText = "branch" AndAlso BlockRow > 0 AndAlso _
                    Schema27Value(Schema27Find("K", "node", NodeId, "branch-kind"), 4) = "unconditional" Then
                    Slot = Schema27Rows(BlockRow).WorkCount
                    TargetRow = Schema27Rows(RowIndex).WorkValue
                    If TargetRow = 0 Then Return 0
                    If Schema27Value(TargetRow, 18) = "source" Then
                        If Bodies(Slot).Kind = EMPTY_BODY_IF AndAlso Bodies(Slot).ScopeClosed <> 0 Then Return 0
                        Bodies(Slot).HasBody = -1
                        Bodies(Slot).HasTransfer = -1
                    ElseIf Bodies(Slot).Kind = EMPTY_BODY_IF AndAlso _
                        (Bodies(Slot).ScopeClosed <> 0 OrElse Bodies(Slot).HasTransfer <> 0) Then
                        Slot = AddEmptyControlBody(Bodies(), BodyCount, BlockRow, OwnerRow, EMPTY_BODY_ELSE)
                        If Slot = 0 Then Return 0
                        Schema27Rows(BlockRow).WorkCount = Slot
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Depth <> 0 Then Return 0

    ' A storage definition need not retain an executable initializer. Its
    ' declaration and lexical table owner still place it in the actual arm.
    RowIndex = Schema27First("DCL")
    Do While RowIndex > 0
        OwnerRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "declaration", _
            Schema27Value(RowIndex, 1)), 3))
        If Schema27Rows(OwnerRow).WorkOrdinal < 0 Then
            BlockRow = -Schema27Rows(OwnerRow).WorkOrdinal
            TargetRow = Schema27Find("T", Schema27Value(RowIndex, 2))
            ScopeId = Schema27Number(TargetRow, 8)
            If ScopeId > 0 AndAlso ScopeId <= UBound(ScopeBodies) Then
                Slot = ScopeBodies(ScopeId)
                If Slot > 0 AndAlso Bodies(Slot).BlockRow = BlockRow Then
                    Bodies(Slot).HasBody = -1
                    Schema27Rows(OwnerRow).WorkOrdinal = Slot
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        If Schema27Rows(RowIndex).WorkOrdinal < 0 Then
            BlockRow = -Schema27Rows(RowIndex).WorkOrdinal
            Slot = Schema27Rows(BlockRow).WorkCount
            ' END can retain a compound dispatch after an inline body,
            ' without an executable node. Accepted executable content and
            ' scope closure or a transfer already prove this body nonempty.
            ' Keep every other unresolved owner fatal.
            If Slot < 1 OrElse EmptyBodyKeyword(RowIndex, Names()) <> "END" OrElse _
               Schema27Value(RowIndex, 2) <> Schema27Value(BlockRow, 3) OrElse _
               Bodies(Slot).BlockRow <> BlockRow OrElse Bodies(Slot).HasBody = 0 OrElse _
               (Bodies(Slot).ScopeClosed = 0 AndAlso Bodies(Slot).HasTransfer = 0) Then Return 0
            Schema27Rows(RowIndex).WorkOrdinal = 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot = 1 To BodyCount
        BlockRow = Bodies(Slot).BlockRow
        If Schema27Rows(BlockRow).WorkValue = 1 AndAlso _
           Bodies(Slot).ScopeClosed = 0 AndAlso Bodies(Slot).HasTransfer = 0 Then Return 0
    Next Slot
    Return -1
End Function

Function CollectEmptyControlBodies(Bodies() As EmptyControlBody, _
    ByRef BodyCount As LongInt, ByRef FailureText As String) As Integer
    BodyCount = 0: FailureText = ""
    If Schema27FactsComplete = 0 Then
        FailureText = "compiler empty-body facts are unavailable"
        Return 0
    End If
    If Schema27Count("ST") > EMPTY_BODY_STATEMENT_LIMIT OrElse _
       Schema27Count("BLK") > EMPTY_BODY_STATEMENT_LIMIT OrElse _
       Schema27Count("N") > EMPTY_BODY_NODE_LIMIT OrElse _
       Schema27Count("H") > EMPTY_BODY_NODE_LIMIT * 4 Then
        FailureText = "compiler empty-body budget exceeded"
        Return 0
    End If
    ReDim Bodies(0 To Schema27Count("ST") * 2 + 1)
    Dim As String Names()
    If EmptyBodyKeywordNames(Names()) = 0 Then
        FailureText = "compiler empty-body keyword reflections are incomplete"
        Return 0
    End If
    If IndexEmptyBodyBlocks(Bodies(), BodyCount) = 0 OrElse _
       CountEmptyBodyStatements(Bodies(), BodyCount, Names()) = 0 OrElse _
       CountEmptyInlineBodies(Bodies(), BodyCount, Names()) = 0 Then
        FailureText = "compiler empty-body ownership is incomplete"
        Return 0
    End If
    Return -1
End Function

#EndIf
' end of fb_linter_empty_bodies.bi
