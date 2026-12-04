' Project: fb-linter native call queries
' File: fb_linter_semantic_native_calls.bi
' Purpose: Connect selected direct calls to original source arguments.
' Responsibilities: Bounded AST links, formal identities, C aliases and mapped bindings.
' This file intentionally does NOT infer indirect targets or external call effects.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_NATIVE_CALLS_BI
#Define FB_LINTER_SEMANTIC_NATIVE_CALLS_BI

' Scratch arrays stay below the accepted model's global row bound. The node
' projection remains capped separately so large models do not imply unbounded
' AST-index growth.
Const SEMANTIC_CALL_NODE_LIMIT As LongInt = 1048576
Const SEMANTIC_CALL_ROW_LIMIT As LongInt = SCHEMA27_ROW_LIMIT

' The caller owns this projection for one synchronous accepted-model query.
' Arrays are sized by observed rows, not by potentially sparse native IDs.
#Include Once "fb_linter_semantic_call_cache.bi"

Private Function SemanticCallObservedReturn(ByRef Fact As SemanticExpressionFact, ByVal NodeRow As LongInt) As Integer
    If Fact.Dtype = Schema27Number(NodeRow, 8) Then Return -1
    ' The compiler can lower a call to a void node after recording its
    ' source expression. The selected procedure must independently confirm
    ' the original return type before that source location can be reused.
    If Schema27Number(NodeRow, 8) = 0 Then
        Dim As LongInt SelectedType = Schema27Find("T", LTrim(Str(Fact.SymbolId)))
        If Schema27Value(SelectedType, 3) = "procedure" AndAlso _
           Fact.Dtype <> 0 AndAlso Schema27Number(SelectedType, 6) = Fact.Dtype AndAlso _
           Schema27Number(SelectedType, 7) = Fact.SubtypeId Then
            Dim As String NodeOwner = Schema27Value(Schema27Find("OWN", "node", _
                Schema27Value(NodeRow, 1)), 3)
            Dim As String ExpressionOwner = Schema27Value(Schema27Find("OWN", "expression", _
                LTrim(Str(Fact.Identity))), 3)
            If Len(NodeOwner) > 0 AndAlso NodeOwner = ExpressionOwner Then Return -1
        End If
    End If
    If Fact.Primitive <> "wstring" OrElse Fact.PointerDepth <> 0 OrElse Fact.SubtypeId <> 0 Then Return 0
    Dim As String ProcedureText = LTrim(Str(Fact.SymbolId)), NodeText = Schema27Value(NodeRow, 1)
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
    Dim As LongInt ReturnType = Schema27Find("NT", "symbol", ProcedureText, "value")
    Dim As LongInt NodeType = Schema27Find("NT", "node", NodeText, "value")
    ' WSTRING functions expose a logical scalar source value while the native
    ' CALL returns a temporary character pointer. F records that physical ABI.
    ' Require both typed views and the exact recorded return dtype; an arbitrary
    ' scalar/pointer mismatch must never acquire a source-call observation.
    Return Schema27Number(ProcedureRow, 6) = 0 AndAlso _
        Schema27Number(ProcedureRow, 7) = Schema27Number(NodeRow, 8) AndAlso _
        Schema27Number(Schema27Find("T", ProcedureText), 6) = Fact.Dtype AndAlso _
        Schema27Value(ReturnType, 4) = "wstring" AndAlso Schema27Number(ReturnType, 5) = 0 AndAlso _
        Schema27Number(ReturnType, 6) = 0 AndAlso Schema27Value(NodeType, 4) = "wstring" AndAlso _
        Schema27Number(NodeType, 5) = 0 AndAlso Schema27Number(NodeType, 6) = 1
End Function

Function SemanticCallIndexBuild(ByRef Snapshot As SemanticCallIndex, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Snapshot.Epoch = 0
    If Schema27FactsComplete = 0 OrElse Schema27Epoch = 0 OrElse _
       Schema27RowCount > SEMANTIC_CALL_ROW_LIMIT OrElse Schema27Count("N") > SEMANTIC_CALL_NODE_LIMIT Then
        FailureText = "native calls require a live bounded model": Return 0
    End If
    If SemanticCallCacheRestore(Snapshot, WorkLeft) Then Return -1
    Dim As LongInt StartingWork = WorkLeft
    Snapshot.ModelRows = Schema27RowCount: Snapshot.NodeCount = Schema27Count("N")
    ReDim Snapshot.RowToNode(0 To Snapshot.ModelRows)
    ReDim Snapshot.Nodes(0 To Snapshot.NodeCount)
    Dim As LongInt RowIndex = Schema27First("N"), Slot
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "native call index budget exceeded", FailureText) = 0 Then Return 0
        Slot += 1: Snapshot.RowToNode(RowIndex) = Slot: Snapshot.Nodes(Slot).RowIndex = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot = 1 To Snapshot.NodeCount
        If SemanticValueSpendWork(WorkLeft, "native call edge budget exceeded", FailureText) = 0 Then Return 0
        RowIndex = Snapshot.Nodes(Slot).RowIndex
        Dim As String EdgeText = Schema27Value(RowIndex, 3)
        If EdgeText <> "left" AndAlso EdgeText <> "right" Then Continue For
        Dim As LongInt ParentRow = Schema27Find("N", Schema27Value(RowIndex, 2)), ParentSlot = Snapshot.RowToNode(ParentRow)
        If ParentSlot = 0 OrElse Schema27Number(ParentRow, 1) >= Schema27Number(RowIndex, 1) Then
            FailureText = "native call operand ownership is inconsistent": Return 0
        End If
        If EdgeText = "left" Then
            If Snapshot.Nodes(ParentSlot).LeftSlot Then FailureText = "native call operand is duplicated": Return 0
            Snapshot.Nodes(ParentSlot).LeftSlot = Slot
        Else
            If Snapshot.Nodes(ParentSlot).RightSlot Then FailureText = "native call operand is duplicated": Return 0
            Snapshot.Nodes(ParentSlot).RightSlot = Slot
        End If
    Next Slot
    ' Selected numeric operands are fresh typed snapshots at the operator
    ' anchor. They can reuse a CALL without representing another source call.
    ' Accept that distinction only with its original operand, predecessor and
    ' same-node observation; unrelated provenance remains ambiguous.
    Dim As LongInt SelectedOriginalRows(), ObservationHeads(), ObservationNext()
    ReDim SelectedOriginalRows(0 To Snapshot.ModelRows)
    ReDim ObservationHeads(0 To Snapshot.NodeCount)
    ReDim ObservationNext(0 To Snapshot.ModelRows)
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "native selected operand budget exceeded", FailureText) = 0 Then Return 0
        Dim As String PropertyText = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 1) = "expression" AndAlso _
           (PropertyText = "numeric-selected-left-expression" OrElse PropertyText = "numeric-selected-right-expression") Then
            Dim As LongInt OperationRow = Schema27Find("EX", Schema27Value(RowIndex, 2))
            Dim As Integer OperandField = 4
            If PropertyText = "numeric-selected-right-expression" Then OperandField = 5
            Dim As SemanticExpressionFact SelectedFact, OriginalFact, PreviousFact
            If Schema27Value(OperationRow, 2) = "binary" AndAlso _
               SemanticExpressionRead(Schema27Number(RowIndex, 4), SelectedFact) AndAlso _
               SemanticExpressionRead(Schema27Number(OperationRow, OperandField), OriginalFact) AndAlso _
               SelectedFact.Identity <> OriginalFact.Identity AndAlso _
               SelectedFact.ClassId = 9 AndAlso OriginalFact.ClassId = 9 AndAlso _
               SelectedFact.OperatorRow = 0 AndAlso OriginalFact.OperatorRow = 0 AndAlso _
               SelectedFact.SymbolId = OriginalFact.SymbolId AndAlso _
               SemanticExpressionSameType(SelectedFact, OriginalFact) AndAlso _
               SemanticExpressionPredecessor(SelectedFact, PreviousFact) AndAlso _
               PreviousFact.Identity = OriginalFact.Identity AndAlso _
               SelectedFact.StatementRow > 0 AndAlso _
               SelectedFact.StatementRow = OriginalFact.StatementRow Then
                If SelectedOriginalRows(SelectedFact.RowIndex) <> 0 AndAlso _
                   SelectedOriginalRows(SelectedFact.RowIndex) <> OriginalFact.RowIndex Then
                    FailureText = "native selected operand has conflicting origins": Return 0
                End If
                SelectedOriginalRows(SelectedFact.RowIndex) = OriginalFact.RowIndex
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "native call observation budget exceeded", FailureText) = 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Slot = Snapshot.RowToNode(Schema27Find("N", Schema27Value(RowIndex, 2)))
            If Slot > 0 Then
                ObservationNext(RowIndex) = ObservationHeads(Slot)
                ObservationHeads(Slot) = RowIndex
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "native call provenance budget exceeded", FailureText) = 0 Then Return 0
        ' A source-binding edge identifies the physical callee even when an
        ' operand expands a macro, or the statement calls that callee twice.
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "binding" AndAlso _
           Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt BoundNodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            Dim As LongInt BoundSlot = Snapshot.RowToNode(BoundNodeRow)
            Dim As LongInt Location = Schema27Find("LOC", "binding", Schema27Value(RowIndex, 4), "range")
            If BoundSlot > 0 AndAlso Schema27Number(BoundNodeRow, 4) = 9 AndAlso Schema27Value(Location, 11) = "mapped" Then
                If Snapshot.Nodes(BoundSlot).TargetLocationRow > 0 AndAlso _
                   Snapshot.Nodes(BoundSlot).TargetLocationRow <> Location Then
                    FailureText = "native call has conflicting source bindings": Return 0
                End If
                Snapshot.Nodes(BoundSlot).TargetLocationRow = Location
            End If
        End If
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            Slot = Snapshot.RowToNode(NodeRow)
            Dim As SemanticExpressionFact Fact
            If Slot > 0 AndAlso Schema27Number(NodeRow, 4) = 9 AndAlso _
               SemanticExpressionRead(Schema27Number(RowIndex, 4), Fact) Then
                If Fact.ClassId = 9 AndAlso Fact.OperatorRow = 0 AndAlso Fact.SymbolId = Schema27Number(NodeRow, 9) AndAlso _
                   SemanticCallObservedReturn(Fact, NodeRow) Then
                    Dim As LongInt OriginalRow = SelectedOriginalRows(Fact.RowIndex)
                    Dim As LongInt ObservationRow = ObservationHeads(Slot)
                    Dim As Integer HasOriginal
                    If OriginalRow > 0 Then
                        Do While ObservationRow > 0
                            If SemanticValueSpendWork(WorkLeft, "native original call budget exceeded", FailureText) = 0 Then Return 0
                            If Schema27Find("E", Schema27Value(ObservationRow, 4)) = OriginalRow Then
                                HasOriginal = -1: Exit Do
                            End If
                            ObservationRow = ObservationNext(ObservationRow)
                        Loop
                        If HasOriginal = 0 Then
                            FailureText = "native selected operand has no original call observation": Return 0
                        End If
                    End If
                    If HasOriginal Then
                        RowIndex = Schema27Rows(RowIndex).NextTag
                        Continue Do
                    End If
                    Dim As LongInt PreviousRow = Schema27Find("E", LTrim(Str(Snapshot.Nodes(Slot).ExpressionId)))
                    If PreviousRow > 0 Then
                        ' Grouping and no-op result casts can keep the same CALL
                        ' node but have their own EX and source range. Only an
                        ' original call observation, not a wrapper, owns its site.
                        ' Remaining observations must agree on call and owner.
                        ' Ambiguity belongs to this call, not the whole model.
                        ' Unrelated runtime helpers must not prevent checking
                        ' a different API. Consumers refuse selected ambiguous
                        ' calls before interpreting arguments or reporting sites.
                        For FieldNumber As Integer = 3 To 7
                            If Schema27Value(PreviousRow, FieldNumber) <> Schema27Value(Fact.RowIndex, FieldNumber) Then
                                Snapshot.Nodes(Slot).SourceAmbiguous = -1
                            End If
                        Next FieldNumber
                        If Schema27Value(Schema27Find("OWN", "expression", Schema27Value(PreviousRow, 1)), 3) <> _
                           Schema27Value(Schema27Find("OWN", "expression", LTrim(Str(Fact.Identity))), 3) Then
                            Snapshot.Nodes(Slot).SourceAmbiguous = -1
                        End If
                    End If
                    If Snapshot.Nodes(Slot).SourceAmbiguous = 0 Then Snapshot.Nodes(Slot).ExpressionId = Fact.Identity
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Snapshot.Epoch = Schema27Epoch
    SemanticCallCacheStore Snapshot, StartingWork - WorkLeft
    Return -1
End Function

Function SemanticCallIndexLive(ByRef Snapshot As SemanticCallIndex) As Integer
    Return (Schema27FactsComplete <> 0 AndAlso Snapshot.Epoch <> 0 AndAlso Snapshot.Epoch = Schema27Epoch AndAlso _
        Snapshot.ModelRows = Schema27RowCount AndAlso Snapshot.NodeCount = Schema27Count("N"))
End Function

Function SemanticCallExternalAlias(ByRef Snapshot As SemanticCallIndex, ByVal Slot As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal AllowSub As Integer = 0, ByVal AllowWin32Stdcall As Integer = 0, _
    ByVal AllowDirectCalleeNode As Integer = 0) As String
    If SemanticCallIndexLive(Snapshot) = 0 OrElse Slot < 1 OrElse Slot > Snapshot.NodeCount Then Return ""
    Dim As LongInt RowIndex = Snapshot.Nodes(Slot).RowIndex
    Dim As String IdentityText = Schema27Value(RowIndex, 1), SymbolText = Schema27Value(RowIndex, 9)
    Dim As LongInt SymbolRow = Schema27Find("T", SymbolText), ProcedureRow = Schema27Find("F", SymbolText)
    If Schema27Number(RowIndex, 4) <> 9 OrElse _
       Schema27Property(IdentityText, "call-kind") <> "direct" OrElse _
       (Snapshot.Nodes(Slot).LeftSlot <> 0 AndAlso AllowDirectCalleeNode = 0) OrElse _
       Schema27Value(SymbolRow, 3) <> "procedure" OrElse _
       (Schema27Value(ProcedureRow, 2) <> "function" AndAlso _
        (AllowSub = 0 OrElse Schema27Value(ProcedureRow, 2) <> "sub")) OrElse _
       Schema27Find("G", SymbolText, "-1") <> 0 OrElse Schema27Number(ProcedureRow, 6) <> 0 OrElse _
       Schema27FactsComplete = 0 Then Return ""
    ' Read the accepted P inventory rather than optional legacy captures or
    ' mutable symbol snapshots. A later T refresh must not erase body evidence.
    Dim As LongInt BodyRow = Schema27First("P")
    Do While BodyRow > 0
        If SemanticValueSpendWork(WorkLeft, "native procedure body budget exceeded", FailureText) = 0 Then Return ""
        If Schema27Value(BodyRow, 1) = SymbolText Then Return ""
        BodyRow = Schema27Rows(BodyRow).NextTag
    Loop
    If Schema27Value(ProcedureRow, 3) <> "cdecl" Then
        Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)))
        ' Win64 uses one register ABI for CDECL and STDCALL. On Win32 the
        ' latter instead changes stack cleanup, so it is not a C prototype.
        If Schema27Value(ProcedureRow, 3) <> "stdcall" Then Return ""
        If Schema27Value(TargetRow, 2) = "win64" AndAlso Schema27Number(TargetRow, 6) = 8 Then
            ' Win64 shares its register ABI for CDECL and STDCALL.
        ElseIf AllowWin32Stdcall AndAlso Schema27Value(TargetRow, 2) = "win32" AndAlso Schema27Number(TargetRow, 6) = 4 Then
            ' The caller independently validates the Win32 API prototype.
        Else
            Return ""
        End If
    End If
    Dim As String LinkageText = Schema27Value(Schema27Find("K", "symbol", SymbolText, "procedure-linkage"), 4)
    ' Basic prototypes with explicit C aliases are common in translated FB
    ' headers. C++ aliases remain mangled and are not evidence of this C API.
    If LinkageText <> "c" AndAlso LinkageText <> "basic" Then Return ""
    Return Schema27Value(SymbolRow, 15)
End Function

Function SemanticCallMappedTargetLocation(ByRef Snapshot As SemanticCallIndex, ByVal Slot As LongInt, _
    ByRef LocationRow As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    LocationRow = 0
    If SemanticCallIndexLive(Snapshot) = 0 OrElse Slot < 1 OrElse Slot > Snapshot.NodeCount Then
        FailureText = "native call target snapshot is stale": Return 0
    End If
    If Snapshot.Nodes(Slot).SourceAmbiguous Then
        FailureText = "selected native call has ambiguous source observations": Return 0
    End If
    If Snapshot.Nodes(Slot).TargetLocationRow > 0 Then
        LocationRow = Snapshot.Nodes(Slot).TargetLocationRow
        Return -1
    End If
    Dim As LongInt CallRow = Snapshot.Nodes(Slot).RowIndex
    Dim As String ProcedureText = Schema27Value(CallRow, 9)
    Dim As String StatementText = Schema27Value(Schema27Find("OWN", "expression", _
        LTrim(Str(Snapshot.Nodes(Slot).ExpressionId))), 3)
    If Len(StatementText) = 0 Then Return -1
    Dim As LongInt StatementLocation = Schema27Find("LOC", "statement", StatementText, "range")
    If Schema27Value(StatementLocation, 11) <> "mapped" Then Return -1
    Dim As LongInt RowIndex = Schema27First("B"), BindingOrdinal
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "native call target budget exceeded", FailureText) = 0 Then Return 0
        BindingOrdinal += 1
        ' B's first field is the referenced symbol. OWN and LOC instead use
        ' the accepted binding ordinal assigned by Schema27Add, not that ID.
        If Schema27Rows(RowIndex).ModuleOrdinal = Schema27Rows(CallRow).ModuleOrdinal AndAlso _
           Schema27Value(RowIndex, 1) = ProcedureText AndAlso Schema27Value(RowIndex, 2) = "reference" Then
            Dim As String BindingText = LTrim(Str(BindingOrdinal))
            If Schema27Value(Schema27Find("OWN", "binding", BindingText), 3) = StatementText Then
                Dim As LongInt BindingLocation = Schema27Find("LOC", "binding", BindingText, "range")
                If Schema27Value(BindingLocation, 11) = "mapped" AndAlso _
                   Schema27Value(BindingLocation, 4) = Schema27Value(StatementLocation, 4) AndAlso _
                   Schema27Number(BindingLocation, 9) >= Schema27Number(StatementLocation, 9) AndAlso _
                   Schema27Number(BindingLocation, 10) <= Schema27Number(StatementLocation, 10) Then
                    ' Several references to the same procedure in one statement
                    ' do not identify which call owns an inherited macro range.
                    ' Keep its original provenance rather than guessing by order.
                    If LocationRow > 0 Then LocationRow = 0: Return -1
                    LocationRow = BindingLocation
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function SemanticCallFormal(ByVal ProcedureId As LongInt, ByVal Ordinal As Integer, _
    ByVal KindText As String) As Integer
    Dim As LongInt RowIndex = Schema27Find("G", LTrim(Str(ProcedureId)), LTrim(Str(Ordinal)))
    If RowIndex = 0 Then Return 0
    Dim As String PassingMode = Schema27Value(RowIndex, 4)
    If PassingMode <> "byval" AndAlso PassingMode <> "byref" Then Return 0
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", Schema27Value(RowIndex, 2), "value")
    Dim As String PrimitiveText = Schema27Value(TypeRow, 4)
    Dim As LongInt Depth = Schema27Number(TypeRow, 6), Subtype = Schema27Number(TypeRow, 5)
    ' The CRT headers express char* as ByRef Const ZString. That is the same
    ' C ABI address, not an FB descriptor or a pointer-to-pointer argument.
    If PassingMode = "byref" Then Depth += 1
    Select Case KindText
    Case "char": Return (Depth = 1 AndAlso Subtype = 0 AndAlso _
        (PrimitiveText = "zstring" OrElse PrimitiveText = "byte" OrElse PrimitiveText = "ubyte"))
    Case "wide": Return (Depth = 1 AndAlso Subtype = 0 AndAlso PrimitiveText = "wstring")
    Case "size"
        Return (PassingMode = "byval" AndAlso Depth = 0 AndAlso Subtype = 0 AndAlso _
            Schema27Number(TypeRow, 9) = Schema27Number(Schema27Find("Q", LTrim(Str(Schema27Rows(TypeRow).ModuleOrdinal))), 6) AndAlso _
            Schema20Choice(PrimitiveText, "|ubyte|ushort|ulong|uinteger|ulongint|"))
    Case "ptr": Return (Depth = 1)
    Case "intptr": Return (Depth = 1 AndAlso Subtype = 0 AndAlso (PrimitiveText = "long" OrElse PrimitiveText = "ulong" OrElse _
        ((PrimitiveText = "integer" OrElse PrimitiveText = "uinteger") AndAlso _
         Schema27Number(Schema27Find("Y", LTrim(Str(Schema27Rows(TypeRow).ModuleOrdinal)), "8"), 4) = 4)))
    Case "int", "mode"
        Return (PassingMode = "byval" AndAlso Depth = 0 AndAlso Subtype = 0 AndAlso Schema27Number(TypeRow, 9) = 4 AndAlso _
            (PrimitiveText = "long" OrElse PrimitiveText = "integer" OrElse _
             (KindText = "mode" AndAlso (PrimitiveText = "ulong" OrElse PrimitiveText = "uinteger"))))
    End Select
    Return 0
End Function

Function SemanticCallSelectedArgument(ByRef Snapshot As SemanticCallIndex, ByVal CallSlot As LongInt, _
    ByVal Ordinal As Integer, ByRef ArgumentSlot As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ArgumentSlot = 0
    If SemanticCallIndexLive(Snapshot) = 0 OrElse CallSlot < 1 OrElse CallSlot > Snapshot.NodeCount Then
        FailureText = "native call argument snapshot is stale": Return 0
    End If
    Dim As LongInt CallRow = Snapshot.Nodes(CallSlot).RowIndex
    Dim As LongInt FormalRow = Schema27Find("G", Schema27Value(CallRow, 9), LTrim(Str(Ordinal)))
    Dim As LongInt FormalId = Schema27Number(FormalRow, 2), Current = Snapshot.Nodes(CallSlot).RightSlot
    Do While Current > 0
        If SemanticValueSpendWork(WorkLeft, "native call argument budget exceeded", FailureText) = 0 Then Return 0
        Dim As LongInt RowIndex = Snapshot.Nodes(Current).RowIndex
        If Schema27Number(RowIndex, 4) <> 22 Then FailureText = "native call argument chain is inconsistent": Return 0
        ' CDECL serializes arguments in reverse load order. Formal symbol
        ' identity, not arrival order or source commas, selects the argument.
        If FormalId > 0 AndAlso Schema27Number(RowIndex, 9) = FormalId Then
            If ArgumentSlot > 0 Then FailureText = "native call formal is bound twice": Return 0
            ArgumentSlot = Current
        End If
        Current = Snapshot.Nodes(Current).RightSlot
    Loop
    If ArgumentSlot = 0 OrElse Snapshot.Nodes(ArgumentSlot).LeftSlot = 0 Then
        FailureText = "native call selected argument is unavailable": Return 0
    End If
    Return -1
End Function

Function SemanticCallArgument(ByRef Snapshot As SemanticCallIndex, ByVal CallSlot As LongInt, _
    ByVal Ordinal As Integer, ByRef ArgumentSlot As LongInt, ByRef Fact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SemanticCallSelectedArgument(Snapshot, CallSlot, Ordinal, ArgumentSlot, WorkLeft, FailureText) = 0 Then Return 0
    If SemanticCallArgumentInput(Schema27Number(Snapshot.Nodes(ArgumentSlot).RowIndex, 1), Fact) = 0 Then
        FailureText = "native call original argument is unavailable": Return 0
    End If
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_native_calls.bi
