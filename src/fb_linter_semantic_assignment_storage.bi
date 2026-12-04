' Project: fb-linter compiler integration
' File: fb_linter_semantic_assignment_storage.bi
' Purpose: Validate original assignment storage before compiler lowering.
' Responsibilities: Complete private forests, typed roots and destination origins.
' This file intentionally does NOT add executable nodes or infer source syntax.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_ASSIGNMENT_STORAGE_BI
#Define FB_LINTER_SEMANTIC_ASSIGNMENT_STORAGE_BI

' -------------------------------------------------------------------------
' Assignment storage records and loading-thread cache
' -------------------------------------------------------------------------

Type AssignmentStorage
    Input As AssignmentInput
    PropertyRow As LongInt
    NodeBase As LongInt
    NodeCount As LongInt
    LeftRoot As LongInt
    RightRoot As LongInt
    LocationRow As LongInt
    MacroOriginRow As LongInt
End Type

' The loading thread owns this cache, as it owns the immutable schema rows.
' Every stored field is a LongInt row identity or slot, with no managed String
' or borrowed pointer. Returned arrays belong to the caller. Custom work
' budgets always use the original builder, including its failure outputs.
Const ASSIGNMENT_STORAGE_WORK_BUDGET As LongInt = 16 * SCHEMA27_ROW_LIMIT
Const ASSIGNMENT_STORAGE_CACHE_BYTES As LongInt = 8 * 1024 * 1024

Type AssignmentStorageCacheState
    Stores As AssignmentStorage Ptr
    Nodes As Long Ptr
    Owner As LongInt
    ModelRows As LongInt
    StoreCount As LongInt
    NodeCount As LongInt
    OwnerBudget As LongInt
    FieldBudget As LongInt
    Bytes As LongInt
    Declare Destructor()
End Type

Destructor AssignmentStorageCacheState()
    If Stores <> 0 Then Deallocate Stores
    If Nodes <> 0 Then Deallocate Nodes
End Destructor

Dim Shared AssignmentStorageCache As AssignmentStorageCacheState
Dim Shared As LongInt AssignmentStorageCacheBudget = ASSIGNMENT_STORAGE_CACHE_BYTES
Dim Shared As LongInt AssignmentStorageCacheBuilds, AssignmentStorageCacheHits
Dim Shared As String AssignmentStorageFailureDetail

Sub ResetAssignmentStorageCache()
    With AssignmentStorageCache
        .Owner = 0
        If .Stores <> 0 Then Deallocate .Stores
        If .Nodes <> 0 Then Deallocate .Nodes
        .Stores = 0: .Nodes = 0
        .ModelRows = 0: .StoreCount = 0: .NodeCount = 0: .Bytes = 0
        .OwnerBudget = 0: .FieldBudget = 0
    End With
End Sub

Private Function AssignmentStorageCacheAllowed() As Integer
    Return (Schema27IndexNonce > 0 AndAlso Schema27IndexLoaded <> 0 AndAlso _
        Schema27FieldCacheBudget > 0 AndAlso AssignmentStorageCacheBudget > 0 AndAlso _
        AssignmentStorageCacheBudget <= ASSIGNMENT_STORAGE_CACHE_BYTES)
End Function

Private Function ReplayAssignmentStorageCache(Stores() As AssignmentStorage, _
    ByRef StoreCount As LongInt, NodeRows() As Long, ByRef NodeCount As LongInt) As Integer
    If AssignmentStorageCacheAllowed() = 0 OrElse Schema27FactsComplete = 0 Then Return 0
    With AssignmentStorageCache
        If .Owner <> Schema27IndexNonce OrElse .ModelRows <> Schema27RowCount OrElse _
           .OwnerBudget <> AssignmentStorageCacheBudget OrElse _
           .FieldBudget <> Schema27FieldCacheBudget OrElse .Stores = 0 OrElse .Nodes = 0 Then Return 0
        ReDim Stores(0 To .StoreCount), NodeRows(0 To .NodeCount)
        For Slot As LongInt = 0 To .StoreCount
            Stores(Slot) = .Stores[Slot]
        Next Slot
        For Slot As LongInt = 0 To .NodeCount
            NodeRows(Slot) = .Nodes[Slot]
        Next Slot
        StoreCount = .StoreCount: NodeCount = .NodeCount
    End With
    AssignmentStorageCacheHits += 1
    Return -1
End Function

Private Sub CaptureAssignmentStorageCache(Stores() As AssignmentStorage, _
    ByVal StoreCount As LongInt, NodeRows() As Long, ByVal NodeCount As LongInt, _
    ByVal PendingModel As Integer = 0)
    ResetAssignmentStorageCache
    If AssignmentStorageCacheAllowed() = 0 OrElse _
       (Schema27FactsComplete = 0 AndAlso PendingModel = 0) Then Exit Sub
    If StoreCount < 0 OrElse StoreCount > Schema27RowCount OrElse _
       NodeCount < 0 OrElse NodeCount > Schema27RowCount Then Exit Sub
    ' The raw cache owns only the current eighteen 64-bit input/storage fields.
    ' A layout extension must review this ownership contract before caching it.
    If Sizeof(AssignmentStorage) <> 18 * Sizeof(LongInt) Then Exit Sub
    Dim As LongInt StoreBytes = (StoreCount + 1) * Sizeof(AssignmentStorage)
    Dim As LongInt NodeBytes = (NodeCount + 1) * Sizeof(Long)
    Dim As LongInt Available = AssignmentStorageCacheBudget - Sizeof(AssignmentStorageCacheState)
    If Available < 0 OrElse StoreBytes > Available OrElse NodeBytes > Available - StoreBytes Then Exit Sub
    With AssignmentStorageCache
        .Stores = Callocate(StoreBytes)
        If .Stores = 0 Then Exit Sub
        .Nodes = Callocate(NodeBytes)
        If .Nodes = 0 Then ResetAssignmentStorageCache: Exit Sub
        For Slot As LongInt = 0 To StoreCount
            .Stores[Slot] = Stores(Slot)
        Next Slot
        For Slot As LongInt = 0 To NodeCount
            .Nodes[Slot] = NodeRows(Slot)
        Next Slot
        .StoreCount = StoreCount: .NodeCount = NodeCount
        .ModelRows = Schema27RowCount
        .OwnerBudget = AssignmentStorageCacheBudget
        .FieldBudget = Schema27FieldCacheBudget
        .Bytes = StoreBytes + NodeBytes + Sizeof(AssignmentStorageCacheState)
        ' Validation may prepare an index before the full model passes. Replay
        ' still requires FactsComplete, and a rejected load changes the nonce.
        .Owner = Schema27IndexNonce
    End With
    AssignmentStorageCacheBuilds += 1
End Sub

' -------------------------------------------------------------------------
' Private forest payload validation
' -------------------------------------------------------------------------

Private Function AssignmentStorageKey(ByVal Text As String, ByRef Kind As String, _
    ByRef Statement As LongInt, ByRef Ordinal As LongInt, ByRef NodeId As LongInt) As Integer
    Kind = "": Statement = 0: Ordinal = 0: NodeId = 0
    If Left(Text, 19) = "assignment-storage:" Then
        Kind = "assignment-storage"
    ElseIf Left(Text, 16) = "assignment-tree:" Then
        Kind = "assignment-tree"
    Else
        Return 0
    End If
    If Len(Text) > 96 Then Return -1
    For Position As Integer = 1 To Len(Text)
        If Mid(Text, Position, 1) = ":" Then Mid(Text, Position, 1) = Chr(9)
    Next Position
    If FblintTsvFieldCount(Text) <> IIf(Kind = "assignment-storage", 3, 4) OrElse _
       AssignmentInputDecimal(FblintTsvField(Text, 1), 1, Statement) = 0 OrElse _
       AssignmentInputDecimal(FblintTsvField(Text, 2), 1, Ordinal) = 0 Then Return -1
    If Kind = "assignment-tree" AndAlso AssignmentInputDecimal(FblintTsvField(Text, 3), 1, NodeId) = 0 Then Return -1
    Return 1
End Function

Private Function AssignmentStorageSigned(ByRef Text As String, ByRef Value As LongInt) As Integer
    ' The shared ID parser deliberately stops at 32 bits. Native offsets and
    ' constant snapshots instead carry signed 64-bit values; validate their
    ' decimal bound before converting, without widening any allocation counts.
    If Text = "-9223372036854775808" Then
        Value = &H8000000000000000ll
        Return -1
    End If
    If Schema20Decimal(Text, -1) = 0 Then Return 0
    Dim As String DigitsText = Text
    If Left(DigitsText, 1) = "-" Then DigitsText = Mid(DigitsText, 2)
    If Len(DigitsText) > 19 OrElse (Len(DigitsText) = 19 AndAlso DigitsText > "9223372036854775807") Then Return 0
    Value = ValLng(Text)
    Return Text = LTrim(Str(Value))
End Function

Private Function AssignmentStorageUnsigned(ByRef Text As String) As Integer
    If Schema20Decimal(Text, 0) = 0 OrElse Len(Text) > 20 Then Return 0
    If Len(Text) = 20 AndAlso Text > "18446744073709551615" Then Return 0
    Return -1
End Function

Private Function AssignmentStorageNode(ByRef Payload As String, ByVal Identity As LongInt, _
    ByVal ModuleOrdinal As LongInt, ByRef LeftId As LongInt, ByRef RightId As LongInt) As Integer
    If FblintTsvFieldCount(Payload) <> 16 Then Return 0
    Dim As LongInt ClassId, Dtype, SubtypeId, SymbolId, OptionsValue, OffsetValue, Scale
    If AssignmentInputDecimal(FblintTsvField(Payload, 0), 0, ClassId) = 0 OrElse _
       AssignmentInputDecimal(FblintTsvField(Payload, 1), 0, Dtype) = 0 OrElse _
       AssignmentInputDecimal(FblintTsvField(Payload, 2), 0, SubtypeId) = 0 OrElse _
       AssignmentInputDecimal(FblintTsvField(Payload, 3), 0, SymbolId) = 0 OrElse _
       AssignmentInputDecimal(FblintTsvField(Payload, 5), 0, OptionsValue) = 0 OrElse _
       AssignmentStorageSigned(FblintTsvField(Payload, 6), OffsetValue) = 0 OrElse _
       AssignmentStorageSigned(FblintTsvField(Payload, 7), Scale) = 0 OrElse _
       AssignmentInputDecimal(FblintTsvField(Payload, 13), 0, LeftId) = 0 OrElse _
       AssignmentInputDecimal(FblintTsvField(Payload, 14), 0, RightId) = 0 Then Return 0
    ' These class and primitive bounds belong to the pinned AST-code contract.
    ' Pointer depth is separately encoded in bits 5 through 8 of the raw type.
    ' Addressing an eight-level pointer produces a native ninth-level temporary.
    If ClassId > 45 OrElse Dtype > &HFFFFFFFFll OrElse (Dtype And 31) > 28 OrElse _
       ((Dtype And &H1E0ll) Shr 5) > SCHEMA27_NATIVE_POINTER_DEPTH_LIMIT OrElse OptionsValue > 255 OrElse _
       (LeftId <> 0 AndAlso LeftId <= Identity) OrElse (RightId <> 0 AndAlso RightId <= Identity) Then Return 0
    For FieldIndex As Integer = 2 To 3
        Dim As LongInt SubjectId = IIf(FieldIndex = 2, SubtypeId, SymbolId)
        If SubjectId Then
            Dim As LongInt SubjectRow = Schema27Find("S", LTrim(Str(SubjectId)))
            If SubjectRow = 0 OrElse Schema27Rows(SubjectRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
        End If
    Next FieldIndex
    For FieldIndex As Integer = 8 To 10
        Dim As LongInt FlagValue
        If AssignmentInputDecimal(FblintTsvField(Payload, FieldIndex), 0, FlagValue) = 0 OrElse _
           FlagValue > 1 OrElse (ClassId <> 5 AndAlso FlagValue <> 0) Then Return 0
    Next FieldIndex
    Dim As String Coverage = FblintTsvField(Payload, 15), Code = FblintTsvField(Payload, 4)
    If Coverage = "opaque" Then
        If LeftId OrElse RightId Then Return 0
    ElseIf Coverage = "complete" Then
        Select Case ClassId
        Case 3, 9: If LeftId = 0 OrElse RightId = 0 Then Return 0
        Case 4, 5, 6, 19: If LeftId = 0 OrElse RightId <> 0 Then Return 0
        Case 16, 17, 23: If LeftId OrElse RightId Then Return 0
        Case 18: If LeftId = 0 Then Return 0
        Case 20: If RightId Then Return 0
        Case Else: Return 0
        End Select
    Else
        Return 0
    End If
    Select Case ClassId
    Case 3
        If (Len(Code) OrElse Coverage = "complete") AndAlso Schema20Choice(Code, _
           "|add|subtract|multiply|divide|integer-divide|modulo|and|or|logical-and|logical-or|xor|equivalence|implication|shift-left|shift-right|power|concatenate|equal|greater-than|less-than|not-equal|greater-or-equal|less-or-equal|identity-test|arctangent2|") = 0 Then Return 0
    Case 4
        If (Len(Code) OrElse Coverage = "complete") AndAlso Schema20Choice(Code, _
           "|negate|unary-plus|not|logical-not|length|absolute-value|sign|sine|arcsine|cosine|arccosine|tangent|arctangent|square-root|reciprocal-square-root|reciprocal|logarithm|exponential|floor|truncate|fractional-part|") = 0 Then Return 0
    Case 9
        If Len(Code) OrElse Coverage = "complete" Then
            If Code <> "power" OrElse OptionsValue OrElse _
               Schema27Value(Schema27Find("F", LTrim(Str(SymbolId))), 2) <> "function" Then Return 0
        End If
    Case Else
        If Len(Code) OrElse OptionsValue Then Return 0
    End Select
    If ClassId <> 18 AndAlso Scale <> 0 Then Return 0
    Dim As String ConstantKind = FblintTsvField(Payload, 11), ConstantValue = FblintTsvField(Payload, 12)
    Select Case ConstantKind
    Case "none": If Len(ConstantValue) Then Return 0
    Case "signed": If AssignmentStorageSigned(ConstantValue, OffsetValue) = 0 Then Return 0
    Case "unsigned": If AssignmentStorageUnsigned(ConstantValue) = 0 Then Return 0
    Case "float64-bits"
        If Len(ConstantValue) <> 18 OrElse Left(ConstantValue, 2) <> "0x" OrElse _
           Schema20Hex(Mid(ConstantValue, 3), 16) = 0 Then Return 0
    Case Else: Return 0
    End Select
    If (ClassId <> 16 AndAlso ConstantKind <> "none") OrElse _
       (ClassId = 16 AndAlso Coverage = "complete" AndAlso ConstantKind = "none") Then Return 0
    Return -1
End Function

' -------------------------------------------------------------------------
' Original and native root identity
' -------------------------------------------------------------------------

Private Function AssignmentStorageRootSymbolMatches(ByVal ExpressionRow As LongInt, _
    ByRef Payload As String, ByVal NodeBase As LongInt, ByVal Count As LongInt, _
    NodeRows() As Long) As Integer

    Dim As String SymbolText = Schema27Value(ExpressionRow, 13)
    If FblintTsvField(Payload, 3) = SymbolText Then Return -1

    ' An original overloaded index binds OPERATOR [] on its dereference E.
    ' Native storage instead puts that procedure on the opaque CALL child.
    ' Match only this exact BYREF-return shape. The call remains opaque, so
    ' accepting the model does not make state-changing accessors pure storage.
    ' Native classes 20 and 9 are DEREF and CALL in the pinned AST contract.
    If Schema27Value(ExpressionRow, 8) <> "20" OrElse _
       Schema27Value(ExpressionRow, 10) <> "index" OrElse _
       Schema27Value(ExpressionRow, 11) <> "overloaded" OrElse SymbolText = "0" OrElse _
       FblintTsvField(Payload, 3) <> "0" OrElse FblintTsvField(Payload, 6) <> "0" OrElse _
       FblintTsvField(Payload, 14) <> "0" OrElse FblintTsvField(Payload, 15) <> "complete" Then Return 0
    Dim As LongInt ChildId = ValLng(FblintTsvField(Payload, 13))
    If ChildId < 1 OrElse ChildId > Count OrElse NodeBase < 0 OrElse _
       NodeBase > UBound(NodeRows) - ChildId Then Return 0
    Dim As LongInt ChildRow = NodeRows(NodeBase + ChildId)
    If ChildRow < 1 Then Return 0
    Dim As String Child = Schema27Value(ChildRow, 4)
    If FblintTsvField(Child, 0) <> "9" OrElse _
       FblintTsvField(Child, 3) <> SymbolText OrElse _
       Len(FblintTsvField(Child, 4)) OrElse FblintTsvField(Child, 5) <> "0" OrElse _
       FblintTsvField(Child, 6) <> "0" OrElse _
       FblintTsvField(Child, 15) <> "opaque" Then Return 0
    Dim As LongInt ProcedureRow = Schema27Find("F", SymbolText)
    Dim As LongInt TypeRow = Schema27Find("T", SymbolText)
    If ProcedureRow = 0 OrElse TypeRow = 0 Then Return 0
    If Schema27Rows(ProcedureRow).ModuleOrdinal <> Schema27Rows(ExpressionRow).ModuleOrdinal OrElse _
       Schema27Value(ProcedureRow, 2) <> "operator" OrElse _
       Schema27Value(ProcedureRow, 6) <> "1" OrElse _
       Schema27Value(ProcedureRow, 10) <> "index" OrElse _
       Schema27Value(TypeRow, 3) <> "procedure" OrElse _
       Schema27Value(TypeRow, 6) <> Schema27Value(ExpressionRow, 12) OrElse _
       Schema27Value(TypeRow, 7) <> Schema27Value(ExpressionRow, 14) OrElse _
       Schema27Value(ProcedureRow, 7) <> FblintTsvField(Child, 1) OrElse _
       Schema27Value(ProcedureRow, 8) <> FblintTsvField(Child, 2) Then Return 0
    Return -1
End Function

' -------------------------------------------------------------------------
' Complete storage and relationship indexing
' -------------------------------------------------------------------------

Private Function BuildAssignmentStorage(Stores() As AssignmentStorage, ByRef StoreCount As LongInt, _
    NodeRows() As Long, ByRef NodeCount As LongInt, ByVal WorkBudget As LongInt) As Integer
    StoreCount = 0: NodeCount = 0
    AssignmentStorageFailureDetail = "assignment input index"
    ReDim Stores(0 To 31), NodeRows(0 To 31)
    If WorkBudget < Schema27RowCount Then Return 0
    Dim As AssignmentInput Inputs()
    Dim As LongInt InputCount, WorkLeft = WorkBudget
    If IndexAssignmentInputs(Inputs(), InputCount, WorkLeft) = 0 Then Return 0
    ' Every index belongs to this call. Shared row work fields and aliases
    ' remain available to unrelated consumers, including executable AST walks.
    Dim As Long InputSlots(), StoreSlots()
    Dim As UByte Related(), Marked()
    ReDim InputSlots(0 To Schema27RowCount), StoreSlots(0 To Schema27RowCount)
    ReDim Related(0 To Schema27RowCount), Marked(0 To Schema27RowCount)
    AssignmentStorageFailureDetail = "assignment input ownership"
    For Slot As LongInt = 1 To InputCount
        AssignmentStorageFailureDetail = "assignment input " + LTrim(Str(Slot))
        InputSlots(Inputs(Slot).PropertyRow) = CLng(Slot)
    Next Slot
    For Phase As Integer = 0 To 1
        AssignmentStorageFailureDetail = IIf(Phase = 0, _
            "assignment storage records", "assignment tree records")
        Dim As LongInt RowIndex = Schema27First("K")
        Do While RowIndex > 0
            AssignmentStorageFailureDetail = IIf(Phase = 0, _
                "assignment storage row " + LTrim(Str(RowIndex)), _
                "assignment tree row " + LTrim(Str(RowIndex)))
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Dim As String Key = Schema27Value(RowIndex, 3), Kind
            Dim As LongInt Statement, Ordinal, NodeId
            Dim As Integer KeyResult = AssignmentStorageKey(Key, Kind, Statement, Ordinal, NodeId)
            If KeyResult < 0 Then Return 0
            If KeyResult Then
                Dim As String Owner = Schema27Value(RowIndex, 2), Payload = Schema27Value(RowIndex, 4)
                WorkLeft -= Len(Key) + Len(Payload): If WorkLeft < 0 Then Return 0
                Dim As LongInt InputRow = Schema27Find("K", "symbol", Owner, _
                    "assignment-input:" + LTrim(Str(Statement)) + ":" + LTrim(Str(Ordinal)))
                If Schema27Value(RowIndex, 1) <> "symbol" OrElse InputRow = 0 OrElse InputSlots(InputRow) = 0 Then Return 0
                Dim As LongInt InputSlot = InputSlots(InputRow), ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
                If Schema27Rows(Inputs(InputSlot).StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                   Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "assignment-storage-trees"), 3) <> "available" Then Return 0
                Related(RowIndex) = 1
                If Phase = 0 AndAlso Kind = "assignment-storage" Then
                    Dim As LongInt LeftRoot, RightRoot, Count
                    If StoreSlots(InputRow) OrElse FblintTsvFieldCount(Payload) <> 3 OrElse _
                       AssignmentInputDecimal(FblintTsvField(Payload, 0), 1, LeftRoot) = 0 OrElse _
                       AssignmentInputDecimal(FblintTsvField(Payload, 1), 1, RightRoot) = 0 OrElse _
                       AssignmentInputDecimal(FblintTsvField(Payload, 2), 1, Count) = 0 Then Return 0
                    If LeftRoot <> 1 OrElse RightRoot <= LeftRoot OrElse RightRoot > Count OrElse _
                       Count < 2 OrElse Count > 65536 OrElse Count > Schema27RowCount - NodeCount Then Return 0
                    StoreCount += 1
                    If StoreCount > UBound(Stores) Then ReDim Preserve Stores(0 To (UBound(Stores) + 1) * 2 - 1)
                    StoreSlots(InputRow) = CLng(StoreCount)
                    With Stores(StoreCount)
                        .Input = Inputs(InputSlot): .PropertyRow = RowIndex
                        .NodeBase = NodeCount: .NodeCount = Count: .LeftRoot = LeftRoot: .RightRoot = RightRoot
                    End With
                    NodeCount += Count
                    Do While NodeCount > UBound(NodeRows)
                        ReDim Preserve NodeRows(0 To (UBound(NodeRows) + 1) * 2 - 1)
                    Loop
                ElseIf Phase = 1 AndAlso Kind = "assignment-tree" Then
                    Dim As LongInt StoreSlot = StoreSlots(InputRow), LeftId, RightId
                    If StoreSlot = 0 Then Return 0
                    With Stores(StoreSlot)
                        If NodeId > .NodeCount OrElse NodeRows(.NodeBase + NodeId) Then Return 0
                        If AssignmentStorageNode(Payload, NodeId, ModuleOrdinal, LeftId, RightId) = 0 Then Return 0
                        If LeftId > .NodeCount OrElse RightId > .NodeCount Then Return 0
                        NodeRows(.NodeBase + NodeId) = CLng(RowIndex)
                    End With
                End If
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    Next Phase
    AssignmentStorageFailureDetail = "assignment storage relationship markers"
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        AssignmentStorageFailureDetail = "assignment relationship row " + LTrim(Str(RowIndex))
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String Role = Schema27Value(RowIndex, 5), Kind
        Dim As LongInt Statement, Ordinal, NodeId
        ' H roles omit the statement because their detail column supplies it.
        If Left(Role, 19) = "assignment-storage:" OrElse Left(Role, 16) = "assignment-tree:" Then
            Dim As Integer Separator = Instr(Role, ":")
            Dim As String Key = Left(Role, Separator) + Schema27Value(RowIndex, 6) + ":" + Mid(Role, Separator + 1)
            WorkLeft -= Len(Key): If WorkLeft < 0 Then Return 0
            If AssignmentStorageKey(Key, Kind, Statement, Ordinal, NodeId) <> 1 Then Return 0
            Dim As String Owner = Schema27Value(RowIndex, 2)
            Dim As LongInt PropertyRow = Schema27Find("K", "symbol", Owner, Key)
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 3) <> "symbol" OrElse _
               Schema27Value(RowIndex, 4) <> Owner OrElse PropertyRow = 0 OrElse Related(PropertyRow) = 0 OrElse _
               Marked(PropertyRow) OrElse Schema27Rows(PropertyRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
            Marked(PropertyRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    AssignmentStorageFailureDetail = "assignment storage relationship coverage"
    For RowIndex = 1 To Schema27RowCount
        AssignmentStorageFailureDetail = "assignment relationship coverage row " + LTrim(Str(RowIndex))
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Related(RowIndex) AndAlso Marked(RowIndex) = 0 Then Return 0
    Next RowIndex
    For Phase As Integer = 0 To 1
        AssignmentStorageFailureDetail = IIf(Phase = 0, _
            "assignment destination locations", "assignment destination macro origins")
        Dim As String Tag = IIf(Phase = 0, "LOC", "MR")
        Dim As Integer RoleField = IIf(Phase = 0, 3, 4)
        RowIndex = Schema27First(Tag)
        Do While RowIndex > 0
            AssignmentStorageFailureDetail = "assignment destination origin row " + LTrim(Str(RowIndex))
            Dim As String Role = Schema27Value(RowIndex, RoleField)
            WorkLeft -= 1 + Len(Role): If WorkLeft < 0 Then Return 0
            If Left(Role, 23) = "assignment-destination:" Then
                Dim As LongInt Ordinal, StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 2))
                If Schema27Value(RowIndex, 1) <> "statement" OrElse StatementRow = 0 OrElse _
                   AssignmentInputDecimal(Mid(Role, 24), 1, Ordinal) = 0 Then Return 0
                Dim As LongInt InputRow = Schema27Find("K", "symbol", Schema27Value(StatementRow, 4), _
                    "assignment-input:" + Schema27Value(RowIndex, 2) + ":" + LTrim(Str(Ordinal)))
                If InputRow = 0 OrElse StoreSlots(InputRow) = 0 Then Return 0
                Dim As LongInt Slot = StoreSlots(InputRow), SourceRow
                If Phase = 0 Then
                    SourceRow = Schema27Find("SRC", Schema27Value(RowIndex, 4))
                    If Stores(Slot).LocationRow Then Return 0
                    Stores(Slot).LocationRow = RowIndex
                Else
                    Dim As LongInt InvocationRow = Schema27Find("MI", Schema27Value(RowIndex, 3))
                    If InvocationRow = 0 OrElse Stores(Slot).MacroOriginRow Then Return 0
                    SourceRow = Schema27Find("SRC", Schema27Value(InvocationRow, 4))
                    Stores(Slot).MacroOriginRow = RowIndex
                End If
                If Schema27Number(SourceRow, 4) <> Schema27Rows(StatementRow).ModuleOrdinal OrElse _
                   Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(StatementRow).ModuleOrdinal Then Return 0
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    Next Phase
    AssignmentStorageFailureDetail = "assignment tree coverage"
    For Slot As LongInt = 1 To InputCount
        AssignmentStorageFailureDetail = "assignment input coverage " + LTrim(Str(Slot))
        If Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(Inputs(Slot).StatementRow).ModuleOrdinal)), _
           "assignment-storage-trees"), 3) = "available" AndAlso StoreSlots(Inputs(Slot).PropertyRow) = 0 Then Return 0
    Next Slot
    AssignmentStorageFailureDetail = "assignment tree forests"
    For Slot As LongInt = 1 To StoreCount
        AssignmentStorageFailureDetail = "assignment forest " + LTrim(Str(Slot))
        With Stores(Slot)
            If .LocationRow = 0 AndAlso .MacroOriginRow = 0 Then Return 0
            Dim As Long Depths()
            ReDim Depths(0 To .NodeCount)
            For Identity As LongInt = 1 To .NodeCount
                Depths(Identity) = -1
            Next Identity
            Depths(.LeftRoot) = 0: Depths(.RightRoot) = 0
            For Identity As LongInt = 1 To .NodeCount
                AssignmentStorageFailureDetail = "assignment forest " + LTrim(Str(Slot)) + _
                    " node " + LTrim(Str(Identity))
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                Dim As LongInt NodeRow = NodeRows(.NodeBase + Identity)
                If NodeRow = 0 OrElse Depths(Identity) < 0 OrElse Depths(Identity) > 64 Then Return 0
                Dim As String Payload = Schema27Value(NodeRow, 4)
                If Depths(Identity) = 64 AndAlso FblintTsvField(Payload, 15) <> "opaque" Then Return 0
                If Identity = .LeftRoot OrElse Identity = .RightRoot Then
                    Dim As LongInt ExpressionRow = IIf(Identity = .LeftRoot, .Input.LeftRow, .Input.RightRow)
                    If FblintTsvField(Payload, 0) <> Schema27Value(ExpressionRow, 8) OrElse _
                       FblintTsvField(Payload, 1) <> Schema27Value(ExpressionRow, 12) OrElse _
                       FblintTsvField(Payload, 2) <> Schema27Value(ExpressionRow, 14) OrElse _
                       AssignmentStorageRootSymbolMatches(ExpressionRow, Payload, .NodeBase, _
                           .NodeCount, NodeRows()) = 0 Then Return 0
                End If
                For FieldIndex As Integer = 13 To 14
                    Dim As LongInt Child = ValLng(FblintTsvField(Payload, FieldIndex))
                    If Child Then
                        If Depths(Child) >= 0 Then Return 0
                        Depths(Child) = Depths(Identity) + 1
                    End If
                Next FieldIndex
            Next Identity
        End With
    Next Slot
    Return -1
End Function

Function IndexAssignmentStorage(Stores() As AssignmentStorage, ByRef StoreCount As LongInt, _
    NodeRows() As Long, ByRef NodeCount As LongInt, _
    ByVal WorkBudget As LongInt = ASSIGNMENT_STORAGE_WORK_BUDGET) As Integer
    If WorkBudget = ASSIGNMENT_STORAGE_WORK_BUDGET Then
        If ReplayAssignmentStorageCache(Stores(), StoreCount, NodeRows(), NodeCount) Then Return -1
    End If
    ResetAssignmentStorageCache
    If BuildAssignmentStorage(Stores(), StoreCount, NodeRows(), NodeCount, WorkBudget) = 0 Then Return 0
    If WorkBudget = ASSIGNMENT_STORAGE_WORK_BUDGET Then _
        CaptureAssignmentStorageCache Stores(), StoreCount, NodeRows(), NodeCount
    Return -1
End Function

Function Schema27ValidateAssignmentStorage() As Integer
    Dim As AssignmentStorage Stores()
    Dim As Long NodeRows()
    Dim As LongInt StoreCount, NodeCount
    ' Full validation always rebuilds this forest. Its successful result can
    ' be reused only after the remaining graph and identity checks also pass.
    ResetAssignmentStorageCache
    If BuildAssignmentStorage(Stores(), StoreCount, NodeRows(), NodeCount, _
        ASSIGNMENT_STORAGE_WORK_BUDGET) = 0 Then
        If Len(AssignmentStorageFailureDetail) > 0 Then _
            TraceLog "schema 27 assignment storage rejected at " + AssignmentStorageFailureDetail
        Return 0
    End If
    CaptureAssignmentStorageCache Stores(), StoreCount, NodeRows(), NodeCount, -1
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_assignment_storage.bi
