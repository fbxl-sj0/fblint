' Project: fb-linter common branch statements
' File: fb_linter_shared_branch_proofs.bi
' Purpose: Prove condition stability and explicit moved-local correspondence.
' Responsibilities: Quiet predicates, address escapes, declaration lifetimes.
' This file intentionally does NOT assume arbitrary calls have no effects.
#Ifndef FB_LINTER_SHARED_BRANCH_PROOFS_BI
#Define FB_LINTER_SHARED_BRANCH_PROOFS_BI

Private Function SharedBranchPlainLocal(ByVal SymbolId As LongInt, Escaped() As UByte) As Integer
    If SymbolId < 1 OrElse Escaped(SymbolId) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> 1 OrElse .OriginText <> "source" OrElse .ArrayRank <> 0 OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 OrElse _
           (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC)) Then Return 0
        If (.DataTypeId And &H1E0) <> 0 Then Return -1
        Select Case .DataTypeId And 31
        Case 1 To 3, 5, 6, 8 To 16: Return -1
        End Select
    End With
    Return 0
End Function

' A prefix crosses evaluation of every possible branch-selection predicate.
' Permit built-in comparisons and bitwise/logical operations on unescaped
' local integer/pointer values. Calls, dereferences, floating flags and traps
' need ordering that cannot be inferred from identical branch bodies.
Private Function SharedBranchCondition(ByRef Fact As SemanticExpressionFact, ByVal StatementRow As LongInt, _
    Reads() As UByte, Escaped() As UByte, ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If Fact.StatementRow <> StatementRow Then FailureText = "shared branch condition ownership is unavailable": Return 0
    If (Fact.Dtype And &H1E0) = 0 Then
        Select Case Fact.Dtype And 31
        Case 1 To 3, 5, 6, 8 To 14
        Case Else: Return 0
        End Select
    End If
    Dim As SemanticExpressionOperation Operation
    If Fact.OperatorRow > 0 Then
        If SemanticExpressionGetOperation(Fact, Operation) = 0 Then FailureText = "shared branch original condition is unavailable": Return 0
        If Operation.Family = "group" OrElse Operation.Family = "cast" Then _
            Return SharedBranchCondition(Operation.OriginalLeft, StatementRow, Reads(), Escaped(), WorkLeft, FailureText, Depth + 1)
        If Operation.Family = "binary" OrElse Operation.Family = "unary" Then
            If Schema27Value(Fact.RowIndex, 11) <> "builtin" Then Return 0
            If Schema20Choice(Operation.OperatorText, "|equal|not-equal|less-than|less-or-equal|greater-than|greater-or-equal|and|or|xor|not|logical-and|logical-or|") = 0 Then Return 0
            If SharedBranchCondition(Operation.OriginalLeft, StatementRow, Reads(), Escaped(), WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
            If Operation.Family = "binary" Then _
                Return SharedBranchCondition(Operation.OriginalRight, StatementRow, Reads(), Escaped(), WorkLeft, FailureText, Depth + 1)
            Return -1
        End If
    End If
    If Schema27Number(Fact.RowIndex, 8) = 16 Then Return (NumericSemanticValue(Fact.RowIndex) > 0)
    If Schema27Number(Fact.RowIndex, 8) <> 17 Then Return 0
    Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(Fact.RowIndex, 13))
    If SharedBranchPlainLocal(SymbolId, Escaped()) = 0 OrElse BooleanPredicateStableSymbol(SymbolId) = 0 Then Return 0
    Reads(SymbolId) = 1
    Return -1
End Function

Private Function SharedBranchWritesCondition(ByVal NodeId As LongInt, Reads() As UByte, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return -1
    If NodeId = 0 Then Return 0
    With ContractNodes(NodeId)
        If .ClassId = 2 AndAlso .LeftId > 0 Then
            Dim As LongInt SymbolId = EnumCanonicalSymbolId(ContractNodes(.LeftId).SymbolId)
            If SymbolId > 0 AndAlso Reads(SymbolId) Then Return -1
        End If
        If SharedBranchWritesCondition(.LeftId, Reads(), WorkLeft, Depth + 1) Then Return -1
        Return SharedBranchWritesCondition(.RightId, Reads(), WorkLeft, Depth + 1)
    End With
End Function

Private Function SharedBranchIndexDeclarations(DeclGroups() As DeclarationInputGroup, DeclInputs() As DeclarationTypeInput, _
    DeclSlots() As Long, Membership() As Long, Arms() As SharedBranchArm, Groups() As SharedBranchGroup, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt GroupCount, InputCount
    If IndexDeclarationTypes(DeclGroups(), GroupCount, DeclInputs(), InputCount) = 0 Then
        FailureText = "shared branch declaration observations are unavailable": Return 0
    End If
    ReDim DeclSlots(0 To Schema27RowCount)
    For Slot As LongInt = 1 To GroupCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt StatementRow = DeclGroups(Slot).StatementRow
        DeclSlots(StatementRow) = CLng(Slot)
        Dim As LongInt ArmSlot = Membership(StatementRow)
        If ArmSlot = 0 Then Continue For
        For Ordinal As LongInt = 1 To DeclGroups(Slot).Count
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(DeclInputs(DeclGroups(Slot).Offset + Ordinal).SymbolRow, 1))
            If SymbolId < 1 Then FailureText = "shared branch declaration binding is unavailable": Return 0
            With ContractSymbols(SymbolId)
                ' Cleanup originally runs at the arm boundary. Moving a tail
                ' after IF/SELECT would move it after this cleanup instead.
                If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR Then
                    Dim As LongInt CleanupRow = Schema27Find("K", "symbol", LTrim(Str(SymbolId)), "automatic-cleanup")
                    Dim As String CleanupText = Schema27Value(CleanupRow, 4)
                    If CleanupRow = 0 OrElse Schema20Flag(CleanupText) = 0 Then
                        FailureText = "shared branch variable cleanup is unavailable": Return 0
                    End If
                    If CleanupText = "1" Then Groups(Arms(ArmSlot).GroupSlot).TailSafe = 0
                End If
            End With
        Next Ordinal
    Next Slot
    Return -1
End Function

Private Sub SharedBranchRollback(ByVal SavedCount As LongInt, Bindings() As Long, Touched() As Long, ByRef TouchedCount As LongInt)
    Do While TouchedCount > SavedCount
        Bindings(Touched(TouchedCount)) = 0: TouchedCount -= 1
    Loop
End Sub

Private Function SharedBranchSetBinding(ByVal SymbolId As LongInt, ByVal TargetId As LongInt, Bindings() As Long, _
    Touched() As Long, ByRef TouchedCount As LongInt) As Integer
    If Bindings(SymbolId) > 0 Then Return (Bindings(SymbolId) = TargetId)
    If TouchedCount >= UBound(Touched) Then Return 0
    TouchedCount += 1
    Bindings(SymbolId) = CLng(TargetId): Touched(TouchedCount) = CLng(SymbolId)
    Return -1
End Function

Private Function SharedBranchBindRows(ByVal FirstRow As LongInt, ByVal OtherRow As LongInt, _
    DeclSlots() As Long, DeclGroups() As DeclarationInputGroup, DeclInputs() As DeclarationTypeInput, Escaped() As UByte, _
    Bindings() As Long, Touched() As Long, ByRef TouchedCount As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt FirstSlot = DeclSlots(FirstRow), OtherSlot = DeclSlots(OtherRow)
    If FirstSlot = 0 AndAlso OtherSlot = 0 Then Return -1
    If FirstSlot = 0 OrElse OtherSlot = 0 Then Return 0
    If DeclGroups(FirstSlot).Count <> DeclGroups(OtherSlot).Count OrElse _
       Schema20Choice(DeclGroups(FirstSlot).KindText, "|dim|var|") = 0 OrElse _
       Schema20Choice(DeclGroups(OtherSlot).KindText, "|dim|var|") = 0 Then Return 0
    For Ordinal As LongInt = 1 To DeclGroups(FirstSlot).Count
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt FirstId = EnumCanonicalSymbolId(Schema27Number(DeclInputs(DeclGroups(FirstSlot).Offset + Ordinal).SymbolRow, 1))
        Dim As LongInt OtherId = EnumCanonicalSymbolId(Schema27Number(DeclInputs(DeclGroups(OtherSlot).Offset + Ordinal).SymbolRow, 1))
        If SharedBranchPlainLocal(FirstId, Escaped()) = 0 OrElse SharedBranchPlainLocal(OtherId, Escaped()) = 0 Then Return 0
        If ContractSymbols(FirstId).NameText <> ContractSymbols(OtherId).NameText OrElse _
           ContractSymbols(FirstId).DataTypeId <> ContractSymbols(OtherId).DataTypeId OrElse _
           ContractSymbols(FirstId).SubTypeId <> ContractSymbols(OtherId).SubTypeId OrElse _
           ContractSymbols(FirstId).ElementBytes <> ContractSymbols(OtherId).ElementBytes Then Return 0
        If SharedBranchSetBinding(FirstId, FirstId, Bindings(), Touched(), TouchedCount) = 0 OrElse _
           SharedBranchSetBinding(OtherId, FirstId, Bindings(), Touched(), TouchedCount) = 0 Then Return 0
    Next Ordinal
    Return -1
End Function

Private Function SharedBranchMatchRows(ByVal FirstRow As LongInt, ByVal OtherRow As LongInt, Heads() As LongInt, Links() As LongInt, _
    DeclSlots() As Long, DeclGroups() As DeclarationInputGroup, DeclInputs() As DeclarationTypeInput, Escaped() As UByte, _
    Bindings() As Long, Touched() As Long, ByRef TouchedCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SharedBranchBindRows(FirstRow, OtherRow, DeclSlots(), DeclGroups(), DeclInputs(), Escaped(), Bindings(), Touched(), TouchedCount, WorkLeft) = 0 Then Return 0
    Dim As String FirstKey = SharedBranchStatementKey(FirstRow, Heads(), Links(), Bindings(), WorkLeft, FailureText)
    If Len(FirstKey) = 0 Then Return 0
    Dim As String OtherKey = SharedBranchStatementKey(OtherRow, Heads(), Links(), Bindings(), WorkLeft, FailureText)
    Return (Len(OtherKey) > 0 AndAlso FirstKey = OtherKey)
End Function

#EndIf
' end of fb_linter_shared_branch_proofs.bi
