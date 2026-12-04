' Project: fb-linter compiler integration
' File: fb_linter_reachability.bi
' Purpose: Derive runtime statement reachability and possible loop re-entry.
' Responsibilities: Procedure entries, source ownership and bounded graph queries.
' This file intentionally does NOT infer aliases or conditions from source text.
' External calls may return; unknown transfers remain unknown.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_REACHABILITY_BI
#Define FB_LINTER_REACHABILITY_BI
#Include Once "fb_linter_control_flow.bi"

' All derived arrays belong to one accepted root and one single-threaded pass.
' Every procedure is an entry, including unused private routines. Whether a
' caller invokes a routine is a different, interprocedural question.
Const REACHABILITY_STATEMENT_LIMIT As LongInt = 250000

' -------------------------------------------------------------------------
' Procedure entry and conservative reachability
' -------------------------------------------------------------------------

Function CollectCompilerReachability(Blocks() As CompilerControlBlock, ByVal BlockCount As LongInt, _
    Reachable() As LongInt, UnknownPhases() As UByte, ByRef WorkLeft As LongInt) As Integer
    ReDim Reachable(0 To BlockCount)
    ReDim UnknownPhases(0 To Schema27RowCount)
    Dim As UByte OpaqueProcedures()
    ReDim OpaqueProcedures(0 To Schema27RowCount)
    Dim As String KeywordNames()
    If EmptyBodyKeywordNames(KeywordNames()) = 0 Then Return 0
    Dim As Integer HasOnKeyword, HasResumeKeyword, HasGosubKeyword
    For KeywordSlot As Integer = 1 To UBound(KeywordNames)
        If KeywordNames(KeywordSlot) = "ON" Then HasOnKeyword = -1
        If KeywordNames(KeywordSlot) = "RESUME" Then HasResumeKeyword = -1
        If KeywordNames(KeywordSlot) = "GOSUB" Then HasGosubKeyword = -1
    Next KeywordSlot
    If HasOnKeyword = 0 OrElse HasResumeKeyword = 0 OrElse HasGosubKeyword = 0 Then Return 0
    Dim As LongInt StatementRow = Schema27First("ST")
    Do While StatementRow > 0
        ' Runtime-managed error and GOSUB labels are outside ordinary CE flow.
        ' The GCC backend lowers GOSUB through runtime/setjmp calls, while GAS
        ' exposes a subroutine edge. Neither establishes ordinary call/return
        ' behavior, so the accepted source keyword invalidates both proofs.
        If Schema20Choice(EmptyBodyKeyword(StatementRow, KeywordNames()), "|ON|RESUME|GOSUB|") <> 0 Then _
            OpaqueProcedures(Schema27Find("T", Schema27Value(StatementRow, 4))) = 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        StatementRow = Schema27Rows(StatementRow).NextTag
    Loop
    Dim As LongInt Queue(), PhaseRow, EntryRow, EntrySlot, Count, ReadIndex, Slot
    ReDim Queue(0 To BlockCount)
    PhaseRow = Schema27First("PH")
    Do While PhaseRow > 0
        If Schema27Number(PhaseRow, 4) = 1 Then
            EntryRow = Schema27Alias(Schema27Key("block-ordinal", Schema27Value(PhaseRow, 1), "0"))
            EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
            ' A genuinely empty phase has no CB. A nonempty one must start
            ' at ordinal zero, as required by the accepted model validator.
            If EntrySlot > 0 Then
                Count = 0: ReadIndex = 0
                Dim As Integer HasUnknown
                HasUnknown = 0
                ControlFlowQueue EntrySlot, Queue(), Reachable(), 1, Count, WorkLeft
                Do While ReadIndex < Count AndAlso WorkLeft >= 0
                    Slot = Queue(ReadIndex): ReadIndex += 1
                    If Blocks(Slot).PhaseRow <> PhaseRow Then Return 0
                    If QueueCompilerControlSuccessors(Blocks(), Slot, Queue(), Reachable(), 1, _
                       Count, HasUnknown, WorkLeft) = 0 Then Return 0
                Loop
                If HasUnknown <> 0 OrElse OpaqueProcedures(Schema27Find("T", Schema27Value(PhaseRow, 2))) <> 0 Then _
                    UnknownPhases(PhaseRow) = 1
            End If
        Else
            ' Observed-only bodies have no emitted entry traversal. Their
            ' unvisited blocks cannot establish runtime unreachability.
            UnknownPhases(PhaseRow) = 1
        End If
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        PhaseRow = Schema27Rows(PhaseRow).NextTag
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Observed local no-return bodies and guaranteed evaluation
' -------------------------------------------------------------------------

Function MarkAlwaysNoReturnRoots(Blocks() As CompilerControlBlock, NoReturnProcedures() As UByte, _
    ByRef AddedStops As Integer, ByRef WorkLeft As LongInt) As Integer
    If Schema27Count("EV") > CONTROL_FLOW_NODE_LIMIT * 4 Then WorkLeft = -1: Return 0
    Dim As LongInt Incoming(), NextEdges(), Queue(), Count, ReadIndex, RowIndex, ParentRow, ChildRow, EdgeRow, Slot
    Dim As UByte Guaranteed()
    ReDim Incoming(0 To Schema27RowCount)
    ReDim NextEdges(0 To Schema27RowCount)
    ReDim Guaranteed(0 To Schema27RowCount)
    ReDim Queue(0 To Schema27Count("N"))
    RowIndex = Schema27First("EV")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema20Choice(Schema27Value(RowIndex, 4), _
           "|always|argument|condition|result|call-target|profile-begin|profile-end|copyback|") <> 0 Then
            ChildRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            NextEdges(RowIndex) = Incoming(ChildRow)
            Incoming(ChildRow) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Property(Schema27Value(RowIndex, 1), "kind") = "call" AndAlso _
           Schema27Property(Schema27Value(RowIndex, 1), "call-kind") = "direct" AndAlso _
           NoReturnProcedures(Schema27Find("T", Schema27Value(RowIndex, 9))) <> 0 Then
            If Count > UBound(Queue) Then Return 0
            Guaranteed(RowIndex) = 1
            Queue(Count) = RowIndex: Count += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    AddedStops = 0
    Do While ReadIndex < Count
        RowIndex = Queue(ReadIndex): ReadIndex += 1
        Slot = Schema27Rows(RowIndex).WorkOrdinal
        If Slot > 0 AndAlso Blocks(Slot).NodeRow = RowIndex AndAlso Blocks(Slot).Terminates = 0 Then
            Blocks(Slot).Terminates = -1
            AddedStops = -1
        End If
        EdgeRow = Incoming(RowIndex)
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            ParentRow = Schema27Find("N", Schema27Value(EdgeRow, 1))
            If Guaranteed(ParentRow) = 0 Then
                If ParentRow = 0 OrElse Count > UBound(Queue) Then Return 0
                Guaranteed(ParentRow) = 1
                Queue(Count) = ParentRow: Count += 1
            End If
            EdgeRow = NextEdges(EdgeRow)
        Loop
    Loop
    Return -1
End Function

' A local body proves no-return only when its observed graph cannot reach a
' procedure-exit receipt and has no unresolved flow. The fixed point begins
' with real END/infinite-loop evidence; recursion alone is not a proof.
' Always-evaluated calls to those bodies can stop their enclosing root. EV
' receipts prevent a conditional argument from becoming an unconditional stop.
' Imported routines and declarations without observed bodies stay unknown.
Function ApplyCompilerNoReturnCalls(Blocks() As CompilerControlBlock, ByVal BlockCount As LongInt, _
    Reachable() As LongInt, UnknownPhases() As UByte, NoReturnProcedures() As UByte, _
    ByRef WorkLeft As LongInt) As Integer
    If Schema27Count("ST") > REACHABILITY_STATEMENT_LIMIT OrElse _
       Schema27Count("PH") > REACHABILITY_STATEMENT_LIMIT OrElse _
       Schema27Count("BLK") > REACHABILITY_STATEMENT_LIMIT Then
        WorkLeft = -1
        Return 0
    End If
    ReDim NoReturnProcedures(0 To Schema27RowCount)
    Dim As UByte MayReturn(), UnknownProcedures(), Observed()
    ReDim MayReturn(0 To Schema27RowCount)
    ReDim UnknownProcedures(0 To Schema27RowCount)
    ReDim Observed(0 To Schema27RowCount)
    Dim As LongInt PhaseRow, ProcedureRow, EdgeRow, RowIndex, Slot
    Dim As Integer AddedStops
    Do
        If CollectCompilerReachability(Blocks(), BlockCount, Reachable(), UnknownPhases(), WorkLeft) = 0 Then Return 0
        For RowIndex = 0 To Schema27RowCount
            MayReturn(RowIndex) = 0: UnknownProcedures(RowIndex) = 0: Observed(RowIndex) = 0
        Next RowIndex
        PhaseRow = Schema27First("PH")
        Do While PhaseRow > 0
            ProcedureRow = Schema27Find("T", Schema27Value(PhaseRow, 2))
            If Schema27Number(PhaseRow, 4) = 1 Then
                Observed(ProcedureRow) = 1
                If UnknownPhases(PhaseRow) <> 0 Then UnknownProcedures(ProcedureRow) = 1
            Else
                UnknownProcedures(ProcedureRow) = 1
            End If
            PhaseRow = Schema27Rows(PhaseRow).NextTag
        Loop
        For Slot = 1 To BlockCount
            If Reachable(Slot) = 0 OrElse Blocks(Slot).Terminates <> 0 Then Continue For
            ProcedureRow = Schema27Find("T", Schema27Value(Blocks(Slot).PhaseRow, 2))
            EdgeRow = Blocks(Slot).FirstEdge
            Do While EdgeRow > 0
                WorkLeft -= 1
                If WorkLeft < 0 Then Return 0
                If Schema27Value(EdgeRow, 4) = "procedure-exit" Then MayReturn(ProcedureRow) = 1
                EdgeRow = Schema27Rows(EdgeRow).WorkCount
            Loop
        Next Slot
        PhaseRow = Schema27First("PH")
        Do While PhaseRow > 0
            ProcedureRow = Schema27Find("T", Schema27Value(PhaseRow, 2))
            If Observed(ProcedureRow) <> 0 AndAlso MayReturn(ProcedureRow) = 0 AndAlso _
               UnknownProcedures(ProcedureRow) = 0 Then NoReturnProcedures(ProcedureRow) = 1
            PhaseRow = Schema27Rows(PhaseRow).NextTag
        Loop
        If MarkAlwaysNoReturnRoots(Blocks(), NoReturnProcedures(), AddedStops, WorkLeft) = 0 Then Return 0
    Loop While AddedStops <> 0
    Return -1
End Function

' -------------------------------------------------------------------------
' Source-owned runtime statements
' -------------------------------------------------------------------------

Function ReachabilityRuntimeRoot(ByVal Slot As LongInt, Blocks() As CompilerControlBlock) As Integer
    Select Case Blocks(Slot).KindText
    Case "label", "scope-begin", "scope-end", "scope-exit", "debug", "nop", "declaration", "jump-table"
        Return 0
    End Select
    Return -1
End Function

' Only actual runtime roots establish a dead statement. Hoisted storage and
' compile-only declarations do not establish when their written declaration
' executes. All roots owned by a statement must be dead before reporting it.
Function CollectUnreachableStatements(Blocks() As CompilerControlBlock, ByVal BlockCount As LongInt, _
    Reachable() As LongInt, UnknownPhases() As UByte, DeadStatements() As LongInt, _
    ByRef DeadCount As LongInt, ByRef WorkLeft As LongInt) As Integer
    DeadCount = 0
    If Schema27Count("ST") > REACHABILITY_STATEMENT_LIMIT Then Return 0
    ReDim DeadStatements(0 To Schema27Count("ST"))
    Dim As UByte States(), Closers()
    ReDim States(0 To Schema27RowCount)
    ReDim Closers(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("BEND")
    Dim As LongInt OwnerRow, BlockRow
    Do While RowIndex > 0
        OwnerRow = Schema27Find("ST", Schema27Value(RowIndex, 2))
        BlockRow = Schema27Find("BLK", Schema27Value(RowIndex, 1))
        If Schema27Value(BlockRow, 3) <> Schema27Value(RowIndex, 2) Then Closers(OwnerRow) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As String KeywordNames()
    If EmptyBodyKeywordNames(KeywordNames()) = 0 Then Return 0
    For Slot As LongInt = 1 To BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        OwnerRow = Blocks(Slot).OwnerRow
        If OwnerRow = 0 OrElse Closers(OwnerRow) <> 0 OrElse ReachabilityRuntimeRoot(Slot, Blocks()) = 0 Then Continue For
        ' The parser owns its previous-arm skip branch at ELSE/CASE. That
        ' generated branch can be dead while the new body remains reachable.
        If Schema20Choice(EmptyBodyKeyword(OwnerRow, KeywordNames()), "|ELSE|CASE|") <> 0 Then Continue For
        If Reachable(Slot) <> 0 OrElse UnknownPhases(Blocks(Slot).PhaseRow) <> 0 Then
            States(OwnerRow) = 2
        ElseIf States(OwnerRow) = 0 Then
            States(OwnerRow) = 1
        End If
    Next Slot
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If States(RowIndex) = 1 Then
            If DeadCount >= UBound(DeadStatements) Then Return 0
            DeadCount += 1
            DeadStatements(DeadCount) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Re-entry before leaving the current loop
' -------------------------------------------------------------------------

' FOR owns an outer counter scope and an inner iteration scope. DO/WHILE
' own one iteration scope. The last scope-begin owned by the opening ST is
' therefore the body entry. Its matching scope-end must be owned by BEND.
' Re-entry starts after that marker, so the zero-length path is not evidence
' of another iteration. Actual GOTO and multi-level transfers keep their
' resolved targets rather than being classified from their written spelling.
Function CollectNonrepeatingLoops(Blocks() As CompilerControlBlock, ByVal BlockCount As LongInt, _
    Reachable() As LongInt, UnknownPhases() As UByte, LoopHeaders() As LongInt, ByRef LoopCount As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    LoopCount = 0
    If Schema27Count("BLK") > REACHABILITY_STATEMENT_LIMIT Then Return 0
    ReDim LoopHeaders(0 To Schema27Count("BLK"))
    Dim As LongInt Starts(), Ends(), ScopeEntries(), Queue(), Marks(), FirstRoots(), LastRoots(), FirstScopes(), ScopeCounts()
    Dim As UByte ObservedProcedures()
    ReDim Starts(0 To Schema27RowCount)
    ReDim Ends(0 To BlockCount)
    ReDim ScopeEntries(0 To Schema27RowCount)
    ReDim Queue(0 To BlockCount)
    ReDim Marks(0 To BlockCount)
    ReDim FirstRoots(0 To Schema27RowCount)
    ReDim LastRoots(0 To Schema27RowCount)
    ReDim ScopeCounts(0 To Schema27RowCount)
    ReDim FirstScopes(0 To Schema27RowCount)
    ReDim ObservedProcedures(0 To Schema27RowCount)
    Dim As LongInt OwnerRow, BlockRow, ScopeRow, StartSlot, EndingRow, Stamp, RangeEnd
    Dim As LongInt PhaseRow = Schema27First("PH")
    Do While PhaseRow > 0
        If Schema27Number(PhaseRow, 4) = 1 Then _
            ObservedProcedures(Schema27Find("T", Schema27Value(PhaseRow, 2))) = 1
        PhaseRow = Schema27Rows(PhaseRow).NextTag
    Loop
    For Slot As LongInt = 1 To BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        OwnerRow = Blocks(Slot).OwnerRow
        If FirstRoots(OwnerRow) = 0 Then FirstRoots(OwnerRow) = Slot
        LastRoots(OwnerRow) = Slot
        ScopeRow = Schema27Find("T", Schema27Value(Blocks(Slot).NodeRow, 9))
        If Blocks(Slot).KindText = "scope-begin" Then
            ScopeEntries(ScopeRow) = Slot
            If FirstScopes(OwnerRow) = 0 Then FirstScopes(OwnerRow) = Slot
            ScopeCounts(OwnerRow) += 1
        ElseIf Blocks(Slot).KindText = "scope-end" Then
            StartSlot = ScopeEntries(ScopeRow)
            If StartSlot > 0 Then Ends(StartSlot) = Slot
        End If
    Next Slot
    Dim As LongInt RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        If Schema20Choice(Schema27Value(RowIndex, 5), "|for|do|while|") <> 0 Then
            OwnerRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
            Starts(OwnerRow) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To BlockCount
        If Blocks(Slot).KindText <> "scope-begin" Then Continue For
        OwnerRow = Blocks(Slot).OwnerRow
        BlockRow = Starts(OwnerRow)
        If BlockRow > 0 Then Starts(BlockRow) = Slot
    Next Slot
    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        If Schema20Choice(Schema27Value(RowIndex, 5), "|for|do|while|") <> 0 Then
            StartSlot = Starts(RowIndex)
            EndingRow = Schema27Find("BEND", Schema27Value(RowIndex, 1))
            OwnerRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
            Dim As LongInt WantedScopes = 1
            If Schema27Value(RowIndex, 5) = "for" Then WantedScopes = 2
            ' Observed loop bodies must carry their real scope ownership.
            ' Otherwise a dropped FOR body owner could make its counter scope
            ' look like a single-iteration body. Unobserved procedures instead
            ' have no runtime graph and cannot support a proof.
            If ObservedProcedures(Schema27Find("T", Schema27Value(OwnerRow, 4))) <> 0 AndAlso _
               ScopeCounts(OwnerRow) <> WantedScopes Then Return 0
            If StartSlot > 0 Then
                If Ends(StartSlot) = 0 OrElse Schema27Value(Blocks(Ends(StartSlot)).OwnerRow, 1) <> _
                   Schema27Value(EndingRow, 2) Then Return 0
                If Reachable(StartSlot) <> 0 AndAlso UnknownPhases(Blocks(StartSlot).PhaseRow) = 0 Then
                    RangeEnd = LastRoots(Schema27Find("ST", Schema27Value(EndingRow, 2)))
                    If WantedScopes = 2 Then RangeEnd = Ends(FirstScopes(OwnerRow))
                    If RangeEnd < StartSlot Then Return 0
                    Stamp += 1
                    Dim As Integer CanRepeat = CompilerControlReaches(Blocks(), Blocks(StartSlot).NextBlock, _
                        StartSlot, Queue(), Marks(), Stamp, WorkLeft, FirstRoots(OwnerRow), _
                        RangeEnd)
                    If WorkLeft < 0 Then Return 0
                    If CanRepeat = 0 Then
                        If LoopCount >= UBound(LoopHeaders) Then Return 0
                        LoopCount += 1
                        LoopHeaders(LoopCount) = OwnerRow
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_reachability.bi
