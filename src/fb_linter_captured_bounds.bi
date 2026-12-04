' Project: fb-linter captured FOR ranges
' File: fb_linter_captured_bounds.bi
' Purpose: Review mutation of the original start and end storage of a FOR.
' Responsibilities: Selected writes/borrows, body ancestry and native exit paths.
' This file intentionally does NOT predict callee writes or rewrite loop ranges.
#Ifndef FB_LINTER_CAPTURED_BOUNDS_BI
#Define FB_LINTER_CAPTURED_BOUNDS_BI

Private Function CapturedBoundVariable(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_DEREF Then
            ' A ByRef scalar's native value is an implicit dereference of
            ' its source parameter slot. An arbitrary pointer is different.
            Dim As LongInt ChildId = .LeftId
            If ChildId < 1 OrElse ChildId > UBound(ContractNodes) Then Return 0
            Dim As LongInt ParameterId = ContractNodes(ChildId).SymbolId
            If ContractNodes(ChildId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
               ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) Then Return 0
            If (ContractSymbols(ParameterId).Attributes And _
                (FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF)) = 0 Then Return 0
            Return ParameterId
        End If
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse .ByteOffset <> 0 Then Return 0
        If .SymbolId < 1 OrElse .SymbolId > UBound(ContractSymbols) Then Return 0
        If ContractSymbols(.SymbolId).ArrayRank <> 0 Then Return 0
        Return .SymbolId
    End With
End Function

Private Function CapturedBoundFlowSlot(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To FOR_OWNERSHIP_DEPTH_LIMIT - 1
        WorkLeft -= 1: If WorkLeft < 0 OrElse NodeId < 1 Then Return 0
        Dim As LongInt NodeRow = Schema27Find("N", LTrim(Str(NodeId)))
        If Schema27Rows(NodeRow).WorkOrdinal > 0 Then Return Schema27Rows(NodeRow).WorkOrdinal
        If Schema27Value(NodeRow, 3) = "root" Then Return 0
        NodeId = Schema27Number(NodeRow, 2)
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function CapturedBoundMutableAddress(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As Integer
    For Depth As Integer = 0 To FOR_OWNERSHIP_DEPTH_LIMIT - 1
        WorkLeft -= 1: If WorkLeft < 0 OrElse NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
        Dim As LongInt NodeRow = Schema27Find("N", LTrim(Str(NodeId)))
        If Schema27Value(NodeRow, 3) = "root" Then Return 0
        NodeId = Schema27Number(NodeRow, 2)
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
                If .LeftId < 1 OrElse .LeftId > UBound(ContractNodes) Then Return 0
                ' FreeBASIC encodes pointee Const one level above value
                ' Const. A selected pointer-to-Const destination only borrows
                ' read access, even if @ initially produced a mutable pointer.
                Dim As LongInt TargetType = ContractNodes(.LeftId).DataTypeId
                Return ((TargetType And &H1E0) <> 0 AndAlso (TargetType And &H400) = 0)
            ElseIf .ClassId = 22 Then
                If .SymbolId < 1 OrElse .SymbolId > UBound(ContractSymbols) Then Return 0
                Dim As LongInt FormalType = ContractSymbols(.SymbolId).DataTypeId
                Return ((FormalType And &H1E0) <> 0 AndAlso (FormalType And &H400) = 0)
            ElseIf .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONV Then
                Return 0
            End If
        End With
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function CapturedBoundContains(ByVal StatementRow As LongInt, ByVal LoopRow As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
    For Depth As Integer = 0 To FOR_OWNERSHIP_DEPTH_LIMIT - 1
        WorkLeft -= 1: If WorkLeft < 0 OrElse BlockRow = 0 Then Return 0
        If BlockRow = LoopRow Then Return -1
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function CapturedBoundContinues(ByVal StartSlot As LongInt, ByVal LoopRow As LongInt, _
    Blocks() As CompilerControlBlock, NextHeads() As LongInt, NextLinks() As LongInt, _
    Queue() As LongInt, Marks() As LongInt, ByVal Stamp As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt Count, ReadIndex
    Dim As Integer HasUnknown
    If QueueCompilerControlSuccessors(Blocks(), StartSlot, Queue(), Marks(), Stamp, Count, HasUnknown, WorkLeft) = 0 Then Return 0
    Do While ReadIndex < Count
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt Slot = Queue(ReadIndex): ReadIndex += 1
        Dim As LongInt Target = NextHeads(LoopRow)
        Do While Target > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            If Slot = Target Then Return -1
            Target = NextLinks(Target)
        Loop
        ' A later invocation of the same FOR captures a new range. Do not
        ' cross its header or an outer block to manufacture continuation.
        If CapturedBoundContains(Blocks(Slot).OwnerRow, LoopRow, WorkLeft) = 0 Then Continue Do
        If QueueCompilerControlSuccessors(Blocks(), Slot, Queue(), Marks(), Stamp, Count, HasUnknown, WorkLeft) = 0 Then Return 0
    Loop
    Return 0
End Function

Private Sub CapturedBoundObserve(ByVal StatementRow As LongInt, ByVal SymbolId As LongInt, ByVal FlowSlot As LongInt, _
    ByVal Borrowed As Integer, Blocks() As CompilerControlBlock, LowSymbols() As LongInt, HighSymbols() As LongInt, _
    NextHeads() As LongInt, NextLinks() As LongInt, Queue() As LongInt, Marks() As LongInt, _
    ByRef Stamp As LongInt, Pending() As UByte, ByRef WorkLeft As LongInt)
    If StatementRow < 1 OrElse SymbolId < 1 OrElse FlowSlot < 1 Then Exit Sub
    Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
    For Depth As Integer = 0 To FOR_OWNERSHIP_DEPTH_LIMIT - 1
        WorkLeft -= 1: If WorkLeft < 0 OrElse BlockRow = 0 Then Exit Sub
        Dim As UByte Kind
        If LowSymbols(BlockRow) = SymbolId Then Kind Or= 1
        If HighSymbols(BlockRow) = SymbolId Then Kind Or= 2
        If Kind Then
            Stamp += 1
            If CapturedBoundContinues(FlowSlot, BlockRow, Blocks(), NextHeads(), NextLinks(), Queue(), Marks(), Stamp, WorkLeft) Then
                Pending(StatementRow) Or= Kind
                If Borrowed Then Pending(StatementRow) Or= 4
            End If
        End If
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Next Depth
    If BlockRow > 0 Then WorkLeft = -1
End Sub

Sub RunCapturedBoundChecks(ByRef RootPath As String)
    Dim As String Required(0 To 7) = {"scalar-for-bound-inputs", "for-counter-identities", "lowered-ast", _
        "selected-call-argument-inputs", "formal-passing-modes", "statement-control-operations", _
        "parsed-pointer-addresses", "bound-expression-symbols"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Index As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Index)) = 0 Then
                RecordAnalysisFailure "fb-linter: captured FOR bounds need " + Required(Index) + " for " + RootPath: Exit Sub
            End If
        Next Index
    Next ModuleOrdinal
    Dim As CompilerControlBlock Blocks()
    Dim As LongInt BlockCount, NativeWork, WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As String FailureText
    If IndexCompilerControlFlow(Blocks(), BlockCount, NativeWork, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    PointerFlowConditionalBlocks Blocks(), BlockCount, NativeWork
    Dim As LongInt Reachable()
    Dim As UByte UnknownPhases(), NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Blocks(), BlockCount, Reachable(), UnknownPhases(), NoReturnProcedures(), NativeWork) = 0 Then
        RecordAnalysisFailure "fb-linter: captured FOR reachability is unavailable for " + RootPath: Exit Sub
    End If
    Dim As LongInt NativeCost = CONTROL_FLOW_WORK_LIMIT - NativeWork
    If NativeCost < 0 OrElse NativeCost > WorkLeft Then
        RecordAnalysisFailure "fb-linter: captured FOR flow budget exceeded for " + RootPath: Exit Sub
    End If
    WorkLeft -= NativeCost
    Dim As LongInt LowSymbols(0 To Schema27RowCount), HighSymbols(0 To Schema27RowCount), HeaderCounters(0 To Schema27RowCount)
    Dim As LongInt NextHeads(0 To Schema27RowCount), NextLinks(0 To BlockCount)
    Dim As LongInt Queue(0 To BlockCount), Marks(0 To BlockCount), Stamp
    Dim As UByte Pending(0 To Schema27RowCount), MutableFormals(0 To UBound(ContractSymbols))
    Dim As UByte BoundSymbols(0 To UBound(ContractSymbols)), WrittenAddresses(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 3), 12) = "for-counter:" Then
            Dim As LongInt HeaderRow = Schema27Find("ST", Mid(Schema27Value(RowIndex, 3), 13))
            HeaderCounters(HeaderRow) = Schema27Number(RowIndex, 2)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 5) = "for" Then
            Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
            Dim As LongInt CounterId = HeaderCounters(HeaderRow)
            If CounterId > 0 Then
                LowSymbols(RowIndex) = ForOwnershipLimitSymbol(HeaderRow, CounterId, WorkLeft, "start")
                HighSymbols(RowIndex) = ForOwnershipLimitSymbol(HeaderRow, CounterId, WorkLeft)
                If LowSymbols(RowIndex) > 0 Then BoundSymbols(LowSymbols(RowIndex)) = 1
                If HighSymbols(RowIndex) > 0 Then BoundSymbols(HighSymbols(RowIndex)) = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To BlockCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt StatementRow = Blocks(Slot).OwnerRow
        Dim As LongInt EndingRow = Schema27Find("BEND", Schema27Value(StatementRow, 3))
        If StatementRow > 0 AndAlso Schema27Value(EndingRow, 2) = Schema27Value(StatementRow, 1) Then
            Dim As LongInt LoopRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
            If Schema27Value(LoopRow, 5) = "for" Then
                Dim As LongInt NodeId = Schema27Number(Blocks(Slot).NodeRow, 1), TargetId
                With ContractNodes(NodeId)
                    If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN OrElse _
                       (.ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso .OperatorOptionsKnown AndAlso _
                        (.OperatorOptions And 1) = 0 AndAlso .BranchTargetId = 0) Then TargetId = .LeftId
                End With
                ' NEXT also owns its exit label. Only the actual induction
                ' update proves continuation; Exit For jumps past this update.
                If TargetId > 0 AndAlso CapturedBoundVariable(TargetId, WorkLeft) = _
                   HeaderCounters(Schema27Find("ST", Schema27Value(LoopRow, 3))) Then
                    NextLinks(Slot) = NextHeads(LoopRow): NextHeads(LoopRow) = Slot
                End If
            End If
        End If
    Next Slot
    RowIndex = Schema27First("G")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt FormalId = Schema27Number(RowIndex, 2)
        If FormalId > 0 AndAlso FormalId <= UBound(MutableFormals) AndAlso Schema27Value(RowIndex, 4) = "byref" Then
            If (ContractSymbols(FormalId).DataTypeId And &H200) = 0 Then MutableFormals(FormalId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" Then
            Dim As String KindText = Schema27Value(Schema27Find("K", "expression", Schema27Value(RowIndex, 4), "pointer-address-kind"), 4)
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            If (KindText = "address-of" OrElse KindText = "varptr") AndAlso NodeId > 0 AndAlso NodeId <= UBound(WrittenAddresses) Then _
                WrittenAddresses(NodeId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt TargetId, SymbolId, Borrowed
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
                TargetId = .LeftId
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso .OperatorOptionsKnown AndAlso _
                   (.OperatorOptions And 1) = 0 AndAlso .BranchTargetId = 0 Then
                TargetId = .LeftId
            ElseIf .ClassId = 22 AndAlso .SymbolId > 0 AndAlso .SymbolId <= UBound(MutableFormals) Then
                If MutableFormals(.SymbolId) Then
                    TargetId = MemorySemanticUnwrap(.LeftId, WorkLeft)
                    If TargetId > 0 AndAlso ContractNodes(TargetId).ClassId = 6 Then
                        TargetId = ContractNodes(TargetId).LeftId
                    ElseIf TargetId > 0 Then
                        Dim As LongInt InputId = ContractNodes(TargetId).SymbolId
                        If InputId < 1 OrElse InputId > UBound(ContractSymbols) OrElse _
                           (ContractSymbols(InputId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF) = 0 Then TargetId = 0
                    End If
                    Borrowed = -1
                End If
            ElseIf .ClassId = 6 AndAlso WrittenAddresses(NodeId) Then
                If CapturedBoundMutableAddress(NodeId, WorkLeft) Then TargetId = .LeftId: Borrowed = -1
            End If
        End With
        If TargetId = 0 Then Continue For
        SymbolId = CapturedBoundVariable(TargetId, WorkLeft)
        If SymbolId < 1 OrElse BoundSymbols(SymbolId) = 0 Then Continue For
        If ContractNodes(NodeId).ClassId = 22 Then
            Dim As SemanticExpressionFact InputFact
            If SemanticCallArgumentInput(NodeId, InputFact) = 0 Then
                FailureText = "captured FOR mutable argument input is unavailable": Exit For
            End If
        End If
        Dim As LongInt FlowSlot = CapturedBoundFlowSlot(NodeId, WorkLeft)
        If FlowSlot < 1 OrElse FlowSlot > BlockCount Then Continue For
        If Reachable(FlowSlot) = 0 OrElse UnknownPhases(Blocks(FlowSlot).PhaseRow) Then Continue For
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
        If Schema27Number(StatementRow, 9) = 283 Then Continue For
        CapturedBoundObserve StatementRow, SymbolId, FlowSlot, Borrowed, Blocks(), LowSymbols(), HighSymbols(), _
            NextHeads(), NextLinks(), Queue(), Marks(), Stamp, Pending(), WorkLeft
    Next NodeId
    Dim As LongInt Locations(0 To Schema27RowCount)
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Pending(RowIndex) Then
            Locations(RowIndex) = ForBoundLocation(RowIndex, WorkLeft)
            If Locations(RowIndex) = 0 Then FailureText = "captured FOR physical site is unavailable"
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "captured FOR mutation work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ConstantInitializeReporting
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        If Pending(RowIndex) Then
            Dim As LongInt LocationRow = Locations(RowIndex)
            Dim As String SitePath = Schema27Value(Schema27Find("FILE", Schema27Value(Schema27Find("SRC", Schema27Value(LocationRow, 4)), 3)), 2)
            Dim As String Endpoints = "start/end"
            If (Pending(RowIndex) And 3) = 1 Then Endpoints = "start"
            If (Pending(RowIndex) And 3) = 2 Then Endpoints = "end"
            Dim As String ActionText = "write to"
            If Pending(RowIndex) And 4 Then ActionText = "mutable borrow of"
            ConstantReportAt SitePath, CInt(Schema27Number(LocationRow, 5)), CInt(Schema27Number(LocationRow, 6) + 1), _
                "FBL-LOOP-018", "compiler-selected " + ActionText + " the original FOR " + Endpoints + _
                " variable does not change its captured range; a native path still reaches NEXT.", "loop"
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

#EndIf
' end of fb_linter_captured_bounds.bi
