' Project: fb-linter common branch statements
' File: fb_linter_shared_branch_ranges.bi
' Purpose: Find maximal shared prefixes and independently movable suffixes.
' Responsibilities: Ordered comparison, local mapping transactions, macro limits.
' This file intentionally does NOT publish findings or perform source rewrites.
#Ifndef FB_LINTER_SHARED_BRANCH_RANGES_BI
#Define FB_LINTER_SHARED_BRANCH_RANGES_BI

Private Function SharedBranchStartsMacro(ByVal StatementRow As LongInt, ByVal PreviousRow As LongInt, _
    ByVal HeaderRow As LongInt, MacroRoots() As Long) As Integer
    Dim As LongInt RootId = MacroRoots(StatementRow)
    Return (RootId = 0 OrElse (RootId <> MacroRoots(PreviousRow) AndAlso RootId <> MacroRoots(HeaderRow)))
End Function

Private Function SharedBranchRanges(ByVal GroupSlot As LongInt, Groups() As SharedBranchGroup, Arms() As SharedBranchArm, _
    NextStatement() As Long, PreviousStatement() As Long, Heads() As LongInt, Links() As LongInt, _
    DeclSlots() As Long, DeclGroups() As DeclarationInputGroup, DeclInputs() As DeclarationTypeInput, _
    Escaped() As UByte, MacroRoots() As Long, Predicates() As SharedBranchPredicate, PredicateHeads() As Long, _
    ByRef PrefixCount As LongInt, ByRef TailCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    PrefixCount = 0: TailCount = 0
    Dim As Long Bindings(), Touched(), Rough(), RoughTouched(), Cursors(), Starts()
    Dim As UByte Reads()
    ReDim Bindings(0 To UBound(ContractSymbols)): ReDim Touched(0 To UBound(ContractSymbols))
    ReDim Rough(0 To UBound(ContractSymbols)): ReDim RoughTouched(0 To UBound(ContractSymbols))
    ReDim Reads(0 To UBound(ContractSymbols))
    ReDim Cursors(0 To UBound(Arms)): ReDim Starts(0 To UBound(Arms))
    Dim As LongInt FirstArm = Groups(GroupSlot).FirstArm, ArmSlot = FirstArm, MinimumCount = Schema27RowCount
    Do While ArmSlot > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Arms(ArmSlot).Count < MinimumCount Then MinimumCount = Arms(ArmSlot).Count
        Cursors(ArmSlot) = CLng(Arms(ArmSlot).FirstStatement)
        ArmSlot = Arms(ArmSlot).NextArm
    Loop
    If MinimumCount = 0 Then Return -1
    Dim As Integer PrefixSafe = Groups(GroupSlot).PrefixSafe
    Dim As LongInt PredicateSlot = PredicateHeads(GroupSlot)
    If PrefixSafe AndAlso PredicateSlot = 0 Then FailureText = "shared branch selection predicate is missing": Return 0
    Do While PrefixSafe AndAlso PredicateSlot > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As SemanticExpressionFact Fact
        If SemanticExpressionRead(Schema27Number(Predicates(PredicateSlot).ExpressionRow, 1), Fact) = 0 Then
            FailureText = "shared branch selection expression is missing": Return 0
        End If
        PrefixSafe = SharedBranchCondition(Fact, Predicates(PredicateSlot).StatementRow, Reads(), Escaped(), WorkLeft, FailureText)
        PredicateSlot = Predicates(PredicateSlot).NextPredicate
    Loop
    Dim As LongInt TouchedCount, LastCompleteTouched
    If PrefixSafe Then
        For Position As LongInt = 1 To MinimumCount
            WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Return 0
            Dim As LongInt SavedCount = TouchedCount, FirstRow = Cursors(FirstArm)
            Dim As Integer Same = -1, WholeMacro = -1
            ArmSlot = FirstArm
            Do While ArmSlot > 0
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                Dim As LongInt OtherRow = Cursors(ArmSlot)
                If SharedBranchMatchRows(FirstRow, OtherRow, Heads(), Links(), DeclSlots(), DeclGroups(), DeclInputs(), Escaped(), _
                    Bindings(), Touched(), TouchedCount, WorkLeft, FailureText) = 0 Then Same = 0: Exit Do
                Dim As LongInt RootId = Heads(OtherRow)
                Do While RootId > 0
                    WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                    If SharedBranchWritesCondition(RootId, Reads(), WorkLeft) Then Same = 0: Exit Do
                    RootId = Links(RootId)
                Loop
                If Same = 0 Then Exit Do
                Dim As LongInt MacroId = MacroRoots(OtherRow)
                If MacroId > 0 AndAlso (MacroId = MacroRoots(NextStatement(OtherRow)) OrElse _
                    MacroId = MacroRoots(Groups(GroupSlot).HeaderRow)) Then WholeMacro = 0
                ArmSlot = Arms(ArmSlot).NextArm
            Loop
            If Same = 0 Then
                SharedBranchRollback SavedCount, Bindings(), Touched(), TouchedCount
                Exit For
            End If
            If WholeMacro Then PrefixCount = Position: LastCompleteTouched = TouchedCount
            ArmSlot = FirstArm
            Do While ArmSlot > 0
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                Cursors(ArmSlot) = NextStatement(Cursors(ArmSlot)): ArmSlot = Arms(ArmSlot).NextArm
            Loop
        Next Position
    End If
    SharedBranchRollback LastCompleteTouched, Bindings(), Touched(), TouchedCount
    If Groups(GroupSlot).TailSafe = 0 OrElse MinimumCount <= PrefixCount Then Return -1

    ' The first pass may map all compatible arm-local names only to locate a
    ' candidate suffix. That is not proof that their earlier values agree.
    ' The second pass rebuilds mappings from declarations actually being moved.
    Dim As LongInt RoughCount
    For Slot As LongInt = 1 To TouchedCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If SharedBranchSetBinding(Touched(Slot), Bindings(Touched(Slot)), Rough(), RoughTouched(), RoughCount) = 0 Then Return 0
    Next Slot
    Dim As LongInt FirstRow = Arms(FirstArm).FirstStatement
    Do While FirstRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If DeclSlots(FirstRow) > 0 Then
            ArmSlot = FirstArm
            Do While ArmSlot > 0
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                Dim As LongInt OtherRow = Arms(ArmSlot).FirstStatement
                Do While OtherRow > 0
                    WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                    If DeclSlots(OtherRow) > 0 Then
                        Dim As LongInt SavedCount = RoughCount
                        If SharedBranchBindRows(FirstRow, OtherRow, DeclSlots(), DeclGroups(), DeclInputs(), Escaped(), _
                            Rough(), RoughTouched(), RoughCount, WorkLeft) = 0 Then SharedBranchRollback SavedCount, Rough(), RoughTouched(), RoughCount
                    End If
                    OtherRow = NextStatement(OtherRow)
                Loop
                ArmSlot = Arms(ArmSlot).NextArm
            Loop
        End If
        FirstRow = NextStatement(FirstRow)
    Loop
    ArmSlot = FirstArm
    Do While ArmSlot > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Cursors(ArmSlot) = CLng(Arms(ArmSlot).LastStatement): ArmSlot = Arms(ArmSlot).NextArm
    Loop
    Dim As LongInt CandidateCount
    For Position As LongInt = 1 To MinimumCount - PrefixCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String FirstKey = SharedBranchStatementKey(Cursors(FirstArm), Heads(), Links(), Rough(), WorkLeft, FailureText)
        If Len(FirstKey) = 0 Then Exit For
        Dim As Integer Same = -1
        ArmSlot = Arms(FirstArm).NextArm
        Do While ArmSlot > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Dim As String OtherKey = SharedBranchStatementKey(Cursors(ArmSlot), Heads(), Links(), Rough(), WorkLeft, FailureText)
            If Len(OtherKey) = 0 OrElse FirstKey <> OtherKey Then Same = 0: Exit Do
            ArmSlot = Arms(ArmSlot).NextArm
        Loop
        If Same = 0 Then Exit For
        CandidateCount = Position
        ArmSlot = FirstArm
        Do While ArmSlot > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Starts(ArmSlot) = Cursors(ArmSlot): Cursors(ArmSlot) = PreviousStatement(Cursors(ArmSlot))
            ArmSlot = Arms(ArmSlot).NextArm
        Loop
    Next Position
    Dim As LongInt PrefixBindings = TouchedCount
    For Position As LongInt = 1 To CandidateCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Return 0
        Dim As Integer Same = -1
        FirstRow = Starts(FirstArm)
        ArmSlot = FirstArm
        Do While ArmSlot > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Dim As LongInt OtherRow = Starts(ArmSlot)
            If TailCount = 0 AndAlso SharedBranchStartsMacro(OtherRow, PreviousStatement(OtherRow), _
                Groups(GroupSlot).HeaderRow, MacroRoots()) = 0 Then Same = 0: Exit Do
            If SharedBranchMatchRows(FirstRow, OtherRow, Heads(), Links(), DeclSlots(), DeclGroups(), DeclInputs(), Escaped(), _
                Bindings(), Touched(), TouchedCount, WorkLeft, FailureText) = 0 Then Same = 0: Exit Do
            ArmSlot = Arms(ArmSlot).NextArm
        Loop
        If Same Then
            TailCount += 1
        Else
            SharedBranchRollback PrefixBindings, Bindings(), Touched(), TouchedCount
            TailCount = 0
        End If
        ArmSlot = FirstArm
        Do While ArmSlot > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Starts(ArmSlot) = NextStatement(Starts(ArmSlot)): ArmSlot = Arms(ArmSlot).NextArm
        Loop
    Next Position
    Return -1
End Function

#EndIf
' end of fb_linter_shared_branch_ranges.bi
