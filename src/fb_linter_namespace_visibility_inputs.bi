' Project: fb-linter namespace lookup contracts
' File: fb_linter_namespace_visibility_inputs.bi
' Purpose: Validate applied native chains and ordered namespace import lifetimes.
' Responsibilities: Counted closure, independent lookup links and bounded indexes.
' This file intentionally does NOT parse BASIC or choose diagnostic source sites.
#Ifndef FB_LINTER_NAMESPACE_VISIBILITY_INPUTS_BI
#Define FB_LINTER_NAMESPACE_VISIBILITY_INPUTS_BI

' The native symbol-chain pool contains 4096 slots.
Const UNUSED_NAMESPACE_CHAIN_LIMIT As LongInt = 4096
' These are schema-27 native FB_SYMBCLASS values, not normalized type codes.
Const UNUSED_NAMESPACE_RAW_NAMESPACE As LongInt = 8
Const UNUSED_NAMESPACE_RAW_IMPORT As LongInt = 17
Const UNUSED_NAMESPACE_FAMILY_STRIDE As Integer = 18
Const UNUSED_NAMESPACE_COUNT_LIMIT As LongInt = 1000000
Const UNUSED_NAMESPACE_SCRATCH_LIMIT As LongInt = 128 * 1024 * 1024
Const UNUSED_NAMESPACE_WORK_LIMIT As LongInt = 64000000

Type UnusedNamespaceLookup
    FirstResult As Long
    ResultCount As Long
    StepCount As Long
    State As Long
    Kind As Long
    ReceiverId As Long
End Type

Type UnusedNamespaceImport
    NamespaceId As Long
    ReceiverId As Long
    NextReceiver As Long
    PreviousReceiver As Long
    UsingId As Long
    Following As Long
    Previous As Long
    Active As Long
    PropertyRow As Long
End Type

Type UnusedNamespaceUsing
    PropertyRow As Long
    StatementRow As Long
    SourceRow As Long
    NamespaceId As Long
    CreatedCount As Long
    State As Long
    WasUsed As Long
End Type

' These exact keys are immutable observations. Other namespace properties,
' such as declaration inputs, belong to their existing independent readers.
' -------------------------------------------------------------------------
' Observation vocabulary and primitive checks
' -------------------------------------------------------------------------

Private Function UnusedNamespaceKey(ByVal KeyText As String, ByRef FirstId As LongInt, _
    ByRef SecondId As LongInt) As Integer
    FirstId = 0: SecondId = 0
    Dim As Integer Colon = InStr(KeyText, ":"), Kind
    If Colon < 1 Then
        If Left(KeyText, 18) = "namespace-applied-" OrElse Left(KeyText, 15) = "namespace-event" Then Return -1
        Return 0
    End If
    Select Case Left(KeyText, Colon - 1)
    Case "namespace-using": Kind = 1
    Case "namespace-using-result": Kind = 2
    Case "namespace-import": Kind = 3
    Case "namespace-import-remove": Kind = 4
    Case "namespace-import-state": Kind = 5
    Case "namespace-refresh": Kind = 6
    Case "namespace-refresh-result": Kind = 7
    Case "namespace-binding": Kind = 8
    Case "namespace-visibility-counts": Kind = 9
    Case "namespace-binding-count": Kind = 10
    Case "namespace-applied-chain": Kind = 11
    Case "namespace-applied-candidate": Kind = 12
    Case "namespace-applied-count": Kind = 13
    Case "namespace-event": Kind = 14
    Case "namespace-event-count": Kind = 15
    Case Else
        If Left(KeyText, 18) = "namespace-applied-" OrElse Left(KeyText, 15) = "namespace-event" Then Return -1
        Return 0
    End Select
    If Len(KeyText) > 96 Then Return -1
    Dim As String TailText = Mid(KeyText, Colon + 1)
    Colon = InStr(TailText, ":")
    If Kind = 12 Then
        If Colon < 1 OrElse InStr(Colon + 1, TailText, ":") > 0 Then Return -1
        If AssignmentInputDecimal(Mid(TailText, Colon + 1), 1, SecondId) = 0 OrElse SecondId > UNUSED_NAMESPACE_CHAIN_LIMIT Then Return -1
        TailText = Left(TailText, Colon - 1)
    ElseIf Colon > 0 Then
        Return -1
    End If
    If AssignmentInputDecimal(TailText, 1, FirstId) = 0 OrElse FirstId > SCHEMA27_ROW_LIMIT Then Return -1
    Return Kind
End Function

Private Function UnusedNamespaceNumbers(ByRef Payload As String, Values() As LongInt, _
    ByVal FirstField As Integer, ByVal LastField As Integer) As Integer
    For Slot As Integer = FirstField To LastField
        If AssignmentInputDecimal(FblintTsvField(Payload, Slot), 0, Values(Slot)) = 0 Then Return 0
    Next Slot
    Return -1
End Function

Private Function UnusedNamespaceSubject(ByVal Identity As LongInt, ByVal ModuleOrdinal As LongInt, _
    ByVal AllowZero As Integer = 0) As Integer
    If Identity = 0 Then Return AllowZero
    Dim As LongInt SubjectRow = Schema27Find("S", LTrim(Str(Identity)))
    Return SubjectRow > 0 AndAlso Schema27Rows(SubjectRow).ModuleOrdinal = ModuleOrdinal
End Function

Private Function UnusedNamespaceContext(Values() As LongInt, ByVal Offset As Integer, _
    ByVal ModuleOrdinal As LongInt) As Integer
    Dim As String Tags(0 To 2) = {"ST", "SRC", "BLK"}
    For Slot As Integer = 0 To 2
        If Values(Offset + Slot) = 0 Then Continue For
        Dim As LongInt TargetRow = Schema27Find(Tags(Slot), LTrim(Str(Values(Offset + Slot))))
        If TargetRow = 0 OrElse Schema27Rows(TargetRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
    Next Slot
    Return -1
End Function

Private Function UnusedNamespaceSnapshot(ByRef Payload As String, ByVal Offset As Integer, _
    ByVal ModuleOrdinal As LongInt) As Integer
    Dim As LongInt Values(0 To 20)
    If UnusedNamespaceNumbers(Payload, Values(), Offset, Offset + 4) = 0 OrElse Values(Offset) > 1 OrElse _
       AssignmentInputDecimal(FblintTsvField(Payload, Offset + 7), 0, Values(Offset + 7)) = 0 Then Return 0
    If Values(Offset) = 0 Then Return Values(Offset + 7) = 0
    ' Lookup snapshots precede final type/attribute changes. The immutable
    ' symbol identity must exist, but mutable flags need not equal final S/T.
    Return UnusedNamespaceSubject(Values(Offset + 7), ModuleOrdinal)
End Function

' -------------------------------------------------------------------------
' Independent native lookup closure
' -------------------------------------------------------------------------

Private Function UnusedNamespaceNativeLookups(ByVal ModuleOrdinal As LongInt, _
    Lookups() As UnusedNamespaceLookup, ByRef ScratchBytes As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
    Dim As LongInt CountRow = Schema27Find("K", "module", ModuleText, "native-lookup-counts")
    Dim As String Payload = Schema27Value(CountRow, 4)
    Dim As LongInt Counts(0 To 6), Totals(0 To 6)
    If CountRow = 0 OrElse FblintTsvFieldCount(Payload) <> 7 OrElse _
       UnusedNamespaceNumbers(Payload, Counts(), 0, 6) = 0 Then Return 0
    For Slot As Integer = 0 To 6
        If Counts(Slot) > UNUSED_NAMESPACE_COUNT_LIMIT Then Return 0
    Next Slot
    If Counts(6) <> 0 OrElse Counts(1) <> Counts(2) OrElse _
       Counts(0) <> Counts(1) + Counts(2) + Counts(3) + Counts(4) + Counts(5) Then Return 0
    ScratchBytes += (Counts(1) + 1) * SizeOf(UnusedNamespaceLookup)
    If ScratchBytes > UNUSED_NAMESPACE_SCRATCH_LIMIT Then Return 0
    ReDim Lookups(0 To Counts(1))
    Dim As Long Stack(0 To 1023), Depth
    For EventId As LongInt = 1 To Counts(0)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt RowIndex = Schema27Find("K", "module", ModuleText, "native-lookup:" + LTrim(Str(EventId)))
        If RowIndex = 0 OrElse Schema27Rows(RowIndex).ModuleOrdinal <> ModuleOrdinal Then Return 0
        Payload = Schema27Value(RowIndex, 4): WorkLeft -= Len(Payload)
        If Len(Payload) > 262144 OrElse WorkLeft < 0 Then Return 0
        Dim As String KindText = FblintTsvField(Payload, 0)
        Dim As LongInt LookupId, Values(0 To 20)
        If AssignmentInputDecimal(FblintTsvField(Payload, 1), 1, LookupId) = 0 OrElse LookupId > Counts(1) Then Return 0
        Select Case KindText
        Case "begin"
            Totals(1) += 1
            If LookupId <> Totals(1) OrElse Depth > UBound(Stack) OrElse FblintTsvFieldCount(Payload) <> 21 Then Return 0
            If UnusedNamespaceNumbers(Payload, Values(), 5, 9) = 0 OrElse Values(5) > 1 OrElse Values(6) > 1 OrElse _
               AssignmentInputDecimal(FblintTsvField(Payload, 2), 0, Values(2)) = 0 Then Return 0
            If (Depth = 0 AndAlso Values(2) <> 0) OrElse (Depth > 0 AndAlso Values(2) <> Stack(Depth - 1)) Then Return 0
            If Values(7) > 0 Then
                Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(Values(7))))
                If StatementRow = 0 OrElse Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
            End If
            If Values(8) > 0 Then
                Dim As LongInt ContextRow = Schema27Find("CTX", LTrim(Str(Values(8))))
                If ContextRow = 0 OrElse Schema27Rows(ContextRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
            End If
            If Values(9) > 0 Then
                Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(Values(9))))
                If SourceRow = 0 OrElse Schema27Rows(SourceRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
            End If
            If UnusedNamespaceSnapshot(Payload, 13, ModuleOrdinal) = 0 OrElse Lookups(LookupId).State <> 0 Then Return 0
            If AssignmentInputDecimal(FblintTsvField(Payload, 20), 0, Values(20)) = 0 Then Return 0
            Lookups(LookupId).ReceiverId = CLng(Values(20))
            Select Case FblintTsvField(Payload, 3)
            Case "unqualified": Lookups(LookupId).Kind = 1
            Case "qualified": Lookups(LookupId).Kind = 2
            Case Else: Return 0
            End Select
            Lookups(LookupId).State = 1: Stack(Depth) = CLng(LookupId): Depth += 1
        Case "probe", "decision"
            If Depth < 1 OrElse Stack(Depth - 1) <> LookupId OrElse Lookups(LookupId).FirstResult > 0 OrElse _
               FblintTsvFieldCount(Payload) <> 20 Then Return 0
            Lookups(LookupId).StepCount += 1
            If FblintTsvField(Payload, 2) <> LTrim(Str(Lookups(LookupId).StepCount)) OrElse _
               UnusedNamespaceSnapshot(Payload, 4, ModuleOrdinal) = 0 OrElse _
               UnusedNamespaceSnapshot(Payload, 12, ModuleOrdinal) = 0 Then Return 0
            If KindText = "probe" Then Totals(3) += 1 Else Totals(4) += 1
        Case "result"
            If Depth < 1 OrElse Stack(Depth - 1) <> LookupId OrElse FblintTsvFieldCount(Payload) <> 12 OrElse _
               Schema20Choice(FblintTsvField(Payload, 3), "|0|1|") = 0 OrElse _
               UnusedNamespaceSnapshot(Payload, 4, ModuleOrdinal) = 0 Then Return 0
            If Lookups(LookupId).ResultCount = 0 Then Lookups(LookupId).FirstResult = CLng(EventId)
            Lookups(LookupId).ResultCount += 1: Totals(5) += 1
            If FblintTsvField(Payload, 2) <> LTrim(Str(Lookups(LookupId).ResultCount)) OrElse _
               Lookups(LookupId).FirstResult + Lookups(LookupId).ResultCount - 1 <> EventId OrElse _
               FblintTsvField(Payload, 4) <> "1" Then Return 0
        Case "end"
            If Depth < 1 OrElse Stack(Depth - 1) <> LookupId OrElse FblintTsvFieldCount(Payload) <> 6 OrElse _
               FblintTsvField(Payload, 4) <> LTrim(Str(Lookups(LookupId).ResultCount)) Then Return 0
            Depth -= 1: Totals(2) += 1: Lookups(LookupId).State = 2
        Case Else: Return 0
        End Select
    Next EventId
    If Depth <> 0 Then Return 0
    For Slot As Integer = 1 To 6
        If Counts(Slot) <> Totals(Slot) Then Return 0
    Next Slot
    Return -1
End Function

' An enum or UDT is a native namespace too. Keep the immediate owner:
' flattening an inherited method to its enclosing BASIC namespace would credit
' an unrelated USING. Nested namespace names likewise belong to their parent.
Private Function UnusedNamespaceOwner(ByVal SymbolId As LongInt, ByVal ModuleOrdinal As LongInt, _
    Cache() As Long, ByRef WorkLeft As LongInt, ByRef Valid As Integer) As LongInt
    WorkLeft -= 1
    If WorkLeft < 0 OrElse SymbolId < 1 OrElse SymbolId > UBound(Cache) Then Valid = 0: Return 0
    If Cache(SymbolId) <> 0 Then Return IIf(Cache(SymbolId) < 0, 0, Cache(SymbolId))
    Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(SymbolId)))
    If SymbolRow = 0 OrElse Schema27Rows(SymbolRow).ModuleOrdinal <> ModuleOrdinal Then Valid = 0: Return 0
    Dim As LongInt OwnerId = Schema27Number(SymbolRow, 11)
    If OwnerId = 0 Then Cache(SymbolId) = -1: Return 0
    If OwnerId > UBound(Cache) OrElse UnusedNamespaceSubject(OwnerId, ModuleOrdinal) = 0 Then Valid = 0: Return 0
    Cache(SymbolId) = CLng(OwnerId): Return OwnerId
End Function

' -------------------------------------------------------------------------
' Module observation inventory and source operations
' -------------------------------------------------------------------------

Private Function UnusedNamespaceIndex(Owners() As Long, Families() As Long, Marks() As UByte, _
    Targets() As Long, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt RowIndex = Schema27First("K"), FirstId, SecondId
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As LongInt ModuleIndex = Schema27Rows(RowIndex).ModuleOrdinal
        If ModuleIndex < 1 OrElse ModuleIndex > UBound(Owners) Then Return 0
        If Families(ModuleIndex * UNUSED_NAMESPACE_FAMILY_STRIDE) = 0 Then _
            Families(ModuleIndex * UNUSED_NAMESPACE_FAMILY_STRIDE) = CLng(RowIndex)
        Dim As Integer Kind = UnusedNamespaceKey(KeyText, FirstId, SecondId)
        If Kind < 0 Then Return 0
        If Kind = 15 Then
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            If ModuleOrdinal < 1 OrElse ModuleOrdinal > UBound(Owners) OrElse FirstId <> ModuleOrdinal OrElse _
               Schema27Value(RowIndex, 1) <> "symbol" OrElse Owners(ModuleOrdinal) <> 0 Then Return 0
            Dim As LongInt OwnerId = Schema27Number(RowIndex, 2)
            Dim As LongInt OwnerRow = Schema27Find("S", LTrim(Str(OwnerId)))
            If OwnerRow = 0 OrElse Schema27Number(OwnerRow, 3) <> UNUSED_NAMESPACE_RAW_NAMESPACE OrElse Schema27Number(OwnerRow, 11) <> 0 OrElse _
               Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
            Owners(ModuleOrdinal) = CLng(OwnerId)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To UBound(Owners)
        If Owners(ModuleOrdinal) = 0 Then Return 0
    Next ModuleOrdinal
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As Integer Kind = UnusedNamespaceKey(KeyText, FirstId, SecondId)
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Kind > 0 Then
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Number(RowIndex, 2) <> Owners(ModuleOrdinal) Then Return 0
            Families(ModuleOrdinal * UNUSED_NAMESPACE_FAMILY_STRIDE + Kind) += 1
            Marks(RowIndex) = IIf(Kind < 14, 1, 4)
            If Kind >= 9 AndAlso Kind <> 11 AndAlso Kind <> 12 AndAlso Kind <> 14 Then
                If FirstId <> ModuleOrdinal Then Return 0
            End If
        ElseIf Schema27Value(RowIndex, 1) = "module" Then
            Dim As Integer NativeKind
            If Left(KeyText, 14) = "native-lookup:" Then
                If AssignmentInputDecimal(Mid(KeyText, 15), 1, FirstId) = 0 OrElse FirstId > UNUSED_NAMESPACE_COUNT_LIMIT Then Return 0
                NativeKind = 16
            ElseIf KeyText = "native-lookup-counts" Then
                NativeKind = 17
            End If
            If NativeKind Then
                If Schema27Value(RowIndex, 2) <> LTrim(Str(ModuleOrdinal)) Then Return 0
                Families(ModuleOrdinal * UNUSED_NAMESPACE_FAMILY_STRIDE + NativeKind) += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Schema27Value(RowIndex, 3) = "symbol" AndAlso _
           Schema27Value(RowIndex, 5) = "imports" Then
            Dim As LongInt ImportId = Schema27Number(RowIndex, 2), TargetId = Schema27Number(RowIndex, 4)
            Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(ImportId)))
            If ImportId < 1 OrElse ImportId > UBound(Targets) OrElse SymbolRow = 0 OrElse _
               Schema27Number(SymbolRow, 3) <> UNUSED_NAMESPACE_RAW_IMPORT OrElse _
               UnusedNamespaceSubject(TargetId, Schema27Rows(RowIndex).ModuleOrdinal) = 0 Then Return 0
            If Targets(ImportId) <> 0 AndAlso Targets(ImportId) <> TargetId Then Return 0
            Targets(ImportId) = CLng(TargetId)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function UnusedNamespaceOperations(Marks() As UByte, Owners() As Long, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As String Keywords()
    If EmptyBodyKeywordNames(Keywords()) = 0 Then Return 0
    Dim As LongInt RowIndex = Schema27First("SOP")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 2) = "namespace-import" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 1))
            If StatementRow = 0 OrElse (Marks(StatementRow) And 8) Then Return 0
            Marks(StatementRow) Or= 8
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If ((Marks(RowIndex) And 8) <> 0) <> (EmptyBodyKeyword(RowIndex, Keywords()) = "USING") Then Return 0
        If Marks(RowIndex) And 8 Then
            Dim As String OwnerText = LTrim(Str(Owners(Schema27Rows(RowIndex).ModuleOrdinal)))
            Dim As LongInt Receipt = Schema27Find("K", "symbol", OwnerText, HEADER_IMPORT_PREFIX + Schema27Value(RowIndex, 1))
            If Receipt = 0 OrElse FblintTsvField(Schema27Value(Receipt, 4), 0) <> Schema27Value(RowIndex, 5) Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Visible receiver paths to exact candidate owners
' -------------------------------------------------------------------------

Private Function UnusedNamespaceWitness(ByVal RowIndex As LongInt, ByVal ModuleOrdinal As LongInt, _
    Imports() As UnusedNamespaceImport, Heads() As Long, ReceiverHeads() As Long, Cache() As Long, _
    LookupContexts() As Long, ReverseMarks() As Long, ForwardMarks() As Long, Queue() As Long, _
    Inputs() As UnusedNamespaceUsing, ByRef Epoch As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As String Payload = Schema27Value(RowIndex, 4)
    Dim As LongInt SymbolId, LookupId
    If Schema27Rows(RowIndex).ModuleOrdinal <> ModuleOrdinal OrElse FblintTsvField(Payload, 0) <> "result" OrElse _
       FblintTsvField(Payload, 3) <> "1" OrElse AssignmentInputDecimal(FblintTsvField(Payload, 11), 1, SymbolId) = 0 OrElse _
       AssignmentInputDecimal(FblintTsvField(Payload, 1), 1, LookupId) = 0 OrElse LookupId > UBound(LookupContexts) Then Return 0
    Dim As Integer Valid = -1
    Dim As LongInt TargetId = UnusedNamespaceOwner(SymbolId, ModuleOrdinal, Cache(), WorkLeft, Valid)
    Dim As LongInt ContextId = LookupContexts(LookupId), ReceiverId = Abs(CLngInt(ContextId))
    If Valid = 0 OrElse TargetId < 1 OrElse TargetId > UBound(Heads) OrElse _
       ReceiverId < 1 OrElse ReceiverId > UBound(Heads) Then Return 0
    Epoch += 1
    Dim As LongInt ReadSlot, WriteSlot = 1
    Queue(0) = CLng(TargetId): ReverseMarks(TargetId) = CLng(Epoch)
    ' First identify native namespaces that can supply this exact owner. This
    ' walk does not yet credit any USING: other receiving namespaces may be
    ' unrelated to the lookup, even while their export relationships survive.
    Do While ReadSlot < WriteSlot
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt NodeId = Queue(ReadSlot), ImportId = Heads(NodeId)
        ReadSlot += 1
        Do While ImportId > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Dim As LongInt ParentId = Imports(ImportId).ReceiverId
            If ReverseMarks(ParentId) <> Epoch Then
                If WriteSlot > UBound(Queue) Then Return 0
                ReverseMarks(ParentId) = CLng(Epoch): Queue(WriteSlot) = CLng(ParentId): WriteSlot += 1
            End If
            ImportId = Imports(ImportId).Following
        Loop
    Loop
    ReadSlot = 0: WriteSlot = 0
    Dim As LongInt CurrentId = ReceiverId
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If ReverseMarks(CurrentId) = Epoch AndAlso ForwardMarks(CurrentId) <> Epoch Then
            If WriteSlot > UBound(Queue) Then Return 0
            ForwardMarks(CurrentId) = CLng(Epoch): Queue(WriteSlot) = CLng(CurrentId): WriteSlot += 1
        End If
        ' Only unqualified lookup sees lexical ancestors. Importing a child
        ' namespace does not import the child's lexical parents.
        If ContextId > 0 Then Exit For
        Dim As LongInt OwnerRow = Schema27Find("S", LTrim(Str(CurrentId)))
        If OwnerRow = 0 OrElse Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
        CurrentId = Schema27Number(OwnerRow, 11)
        If CurrentId = 0 Then Exit For
        If CurrentId > UBound(Heads) OrElse Depth = MEMORY_SEMANTIC_DEPTH_LIMIT Then Return 0
    Next Depth
    If WriteSlot = 0 Then Return 0
    ' Follow only receiver paths that can reach the candidate owner. Credit
    ' all viable paths conservatively, including source exports copied by a
    ' transitive USING, without making unrelated or inherited scopes users.
    Do While ReadSlot < WriteSlot
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt NodeId = Queue(ReadSlot), ImportId = ReceiverHeads(NodeId)
        ReadSlot += 1
        If NodeId = TargetId Then Continue Do
        Do While ImportId > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Dim As LongInt ChildId = Imports(ImportId).NamespaceId
            If ReverseMarks(ChildId) = Epoch Then
                If Imports(ImportId).UsingId > 0 Then Inputs(Imports(ImportId).UsingId).WasUsed = -1
                If ForwardMarks(ChildId) <> Epoch Then
                    If WriteSlot > UBound(Queue) Then Return 0
                    ForwardMarks(ChildId) = CLng(Epoch): Queue(WriteSlot) = CLng(ChildId): WriteSlot += 1
                End If
            End If
            ImportId = Imports(ImportId).NextReceiver
        Loop
    Loop
    Return ForwardMarks(TargetId) = Epoch
End Function

' -------------------------------------------------------------------------
' Ordered module lifetime proof
' -------------------------------------------------------------------------

Private Function UnusedNamespaceModule(ByVal ModuleOrdinal As LongInt, ByVal OwnerId As LongInt, _
    Families() As Long, Marks() As UByte, Targets() As Long, Heads() As Long, ReceiverHeads() As Long, _
    Cache() As Long, ReverseMarks() As Long, ForwardMarks() As Long, Queue() As Long, Inputs() As UnusedNamespaceUsing, ByRef BaseBytes As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As String OwnerText = LTrim(Str(OwnerId)), ModuleText = LTrim(Str(ModuleOrdinal))
    FailureText = "namespace observation closure is inconsistent"
    Dim As LongInt Values(0 To 20), Visibility(0 To 3), Applied(0 To 1), EventCount, BindingCount
    Dim As LongInt Offset = ModuleOrdinal * UNUSED_NAMESPACE_FAMILY_STRIDE
    For Kind As Integer = 9 To 15
        If Kind = 11 OrElse Kind = 12 OrElse Kind = 14 Then Continue For
        If Families(Offset + Kind) <> 1 Then Return 0
    Next Kind
    If Families(Offset + 17) <> 1 Then Return 0
    Dim As String Payload = Schema27Value(Schema27Find("K", "symbol", OwnerText, "namespace-visibility-counts:" + ModuleText), 4)
    If FblintTsvFieldCount(Payload) <> 4 OrElse UnusedNamespaceNumbers(Payload, Visibility(), 0, 3) = 0 Then Return 0
    For Slot As Integer = 0 To 3
        If Visibility(Slot) > UNUSED_NAMESPACE_COUNT_LIMIT Then Return 0
    Next Slot
    If Families(Offset + 1) <> Visibility(0) OrElse Families(Offset + 2) <> Visibility(0) OrElse _
       Families(Offset + 3) <> Visibility(1) OrElse Families(Offset + 5) <> Visibility(1) OrElse _
       Families(Offset + 4) <> Visibility(2) OrElse Families(Offset + 6) <> Visibility(3) OrElse _
       Families(Offset + 7) <> Visibility(3) Then Return 0
    Payload = Schema27Value(Schema27Find("K", "symbol", OwnerText, "namespace-applied-count:" + ModuleText), 4)
    If FblintTsvFieldCount(Payload) <> 2 OrElse UnusedNamespaceNumbers(Payload, Applied(), 0, 1) = 0 Then Return 0
    If Applied(0) > UNUSED_NAMESPACE_COUNT_LIMIT OrElse Applied(1) > UNUSED_NAMESPACE_COUNT_LIMIT OrElse _
       Applied(0) <> Families(Offset + 11) OrElse Applied(1) <> Families(Offset + 12) Then Return 0
    Payload = Schema27Value(Schema27Find("K", "symbol", OwnerText, "namespace-event-count:" + ModuleText), 4)
    If AssignmentInputDecimal(Payload, 0, EventCount) = 0 OrElse EventCount > UNUSED_NAMESPACE_COUNT_LIMIT OrElse _
       EventCount <> Families(Offset + 14) Then Return 0
    Payload = Schema27Value(Schema27Find("K", "symbol", OwnerText, "namespace-binding-count:" + ModuleText), 4)
    If AssignmentInputDecimal(Payload, 0, BindingCount) = 0 OrElse BindingCount <> Families(Offset + 8) Then Return 0
    Dim As LongInt ScratchBytes = BaseBytes + (Visibility(0) + 1) * SizeOf(UnusedNamespaceUsing) + _
        (Visibility(1) + 1) * SizeOf(UnusedNamespaceImport)
    If ScratchBytes > UNUSED_NAMESPACE_SCRATCH_LIMIT Then Return 0
    ReDim Inputs(0 To Visibility(0))
    Dim As UnusedNamespaceImport Imports()
    ReDim Imports(0 To Visibility(1))
    Dim As UnusedNamespaceLookup Lookups()
    FailureText = "native lookup closure is inconsistent"
    If UnusedNamespaceNativeLookups(ModuleOrdinal, Lookups(), ScratchBytes, WorkLeft) = 0 Then Return 0
    Payload = Schema27Value(Schema27Find("K", "module", ModuleText, "native-lookup-counts"), 4)
    If FblintTsvField(Payload, 0) <> LTrim(Str(Families(Offset + 16))) Then Return 0
    FailureText = "applied lookup links are inconsistent"
    For RequestId As LongInt = 1 To Applied(0)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String RequestText = LTrim(Str(RequestId))
        Dim As LongInt RequestRow = Schema27Find("K", "symbol", OwnerText, "namespace-applied-chain:" + RequestText)
        Payload = Schema27Value(RequestRow, 4): WorkLeft -= Len(Payload)
        If RequestRow = 0 OrElse WorkLeft < 0 OrElse FblintTsvFieldCount(Payload) <> 6 OrElse _
           UnusedNamespaceNumbers(Payload, Values(), 1, 5) = 0 OrElse _
           UnusedNamespaceContext(Values(), 2, ModuleOrdinal) = 0 OrElse Values(5) > UNUSED_NAMESPACE_CHAIN_LIMIT Then Return 0
        Dim As String KindText = FblintTsvField(Payload, 0)
        If Schema20Choice(KindText, "|parser-token|qualified|constant-name|") = 0 OrElse Values(1) > UBound(Lookups) Then Return 0
        Dim As LongInt LookupId = Values(1), CandidateCount = Values(5)
        If LookupId = 0 Then
            If CandidateCount <> 0 Then Return 0
        Else
            If Lookups(LookupId).State <> 2 OrElse Lookups(LookupId).ResultCount <> CandidateCount Then Return 0
            If KindText = "qualified" AndAlso Lookups(LookupId).Kind <> 2 Then Return 0
        End If
        For CandidateId As LongInt = 1 To CandidateCount
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Dim As LongInt CandidateRow = Schema27Find("K", "symbol", OwnerText, _
                "namespace-applied-candidate:" + RequestText + ":" + LTrim(Str(CandidateId)))
            Payload = Schema27Value(CandidateRow, 4)
            If CandidateRow = 0 OrElse FblintTsvFieldCount(Payload) <> 2 OrElse _
               UnusedNamespaceNumbers(Payload, Values(), 0, 1) = 0 OrElse Values(1) > 1 OrElse _
               UnusedNamespaceSubject(Values(0), ModuleOrdinal) = 0 Then Return 0
            Dim As LongInt ResultRow = Schema27Find("K", "module", ModuleText, _
                "native-lookup:" + LTrim(Str(Lookups(LookupId).FirstResult + CandidateId - 1)))
            Dim As String NativePayload = Schema27Value(ResultRow, 4)
            If FblintTsvField(NativePayload, 0) <> "result" OrElse _
               FblintTsvField(NativePayload, 1) <> LTrim(Str(LookupId)) OrElse _
               FblintTsvField(NativePayload, 2) <> LTrim(Str(CandidateId)) OrElse _
               FblintTsvField(NativePayload, 3) <> LTrim(Str(Values(1))) OrElse _
               FblintTsvField(NativePayload, 11) <> LTrim(Str(Values(0))) Then Return 0
            If Values(1) = 1 Then Marks(ResultRow) Or= 32
        Next CandidateId
    Next RequestId
    Dim As Long LookupContexts()
    ScratchBytes += (UBound(Lookups) + 1) * SizeOf(Long)
    If ScratchBytes > UNUSED_NAMESPACE_SCRATCH_LIMIT Then Return 0
    ReDim LookupContexts(0 To UBound(Lookups))
    For LookupId As LongInt = 1 To UBound(Lookups)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        LookupContexts(LookupId) = Lookups(LookupId).ReceiverId
        If Lookups(LookupId).Kind = 1 Then LookupContexts(LookupId) = -LookupContexts(LookupId)
    Next LookupId
    Erase Lookups
    ScratchBytes = BaseBytes + (Visibility(0) + 1) * SizeOf(UnusedNamespaceUsing) + _
        (Visibility(1) + 1) * SizeOf(UnusedNamespaceImport) + (UBound(LookupContexts) + 1) * SizeOf(Long)
    FailureText = "accepted USING inputs are inconsistent"
    For UsingId As LongInt = 1 To Visibility(0)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String RoleText = "namespace-using:" + LTrim(Str(UsingId))
        Dim As LongInt InputRow = Schema27Find("K", "symbol", OwnerText, RoleText)
        Payload = Schema27Value(InputRow, 4)
        If InputRow = 0 OrElse FblintTsvFieldCount(Payload) <> 9 OrElse _
           UnusedNamespaceNumbers(Payload, Values(), 0, 7) = 0 OrElse Values(0) = 0 OrElse Values(1) = 0 OrElse _
           UnusedNamespaceContext(Values(), 0, ModuleOrdinal) = 0 Then Return 0
        For Slot As Integer = 3 To 5
            If UnusedNamespaceSubject(Values(Slot), ModuleOrdinal) = 0 Then Return 0
        Next Slot
        Dim As LongInt NamespaceRow = Schema27Find("S", LTrim(Str(Values(5))))
        Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(Values(0))))
        Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(Values(1))))
        If Schema27Number(NamespaceRow, 3) <> UNUSED_NAMESPACE_RAW_NAMESPACE OrElse (Marks(StatementRow) And 8) = 0 OrElse _
           Schema27Number(StatementRow, 5) <> Values(1) OrElse Schema27Number(StatementRow, 3) <> Values(2) OrElse _
           Schema20Choice(FblintTsvField(Payload, 8), "|written|expanded|") = 0 Then Return 0
        Dim As LongInt ReceiptRow = Schema27Find("K", "symbol", OwnerText, HEADER_IMPORT_PREFIX + LTrim(Str(Values(0))))
        If FblintTsvField(Schema27Value(ReceiptRow, 4), 1) <> LTrim(Str(Values(4))) Then Return 0
        Dim As LongInt LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(Values(1))), RoleText)
        If LocationRow = 0 AndAlso FblintTsvField(Payload, 8) = "written" Then Return 0
        If (Values(6) = 0) <> (Values(7) = 0) OrElse Values(6) > Values(7) OrElse Values(7) > Schema27Count("B") Then Return 0
        For BindingId As LongInt = Values(6) To Values(7)
            If BindingId = 0 Then Exit For
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Dim As LongInt BindingRow = Schema27Find("B", LTrim(Str(BindingId)))
            If BindingRow = 0 OrElse Schema27Rows(BindingRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Value(BindingRow, 2) <> "reference" OrElse _
               Schema27Value(Schema27Find("OWN", "binding", LTrim(Str(BindingId))), 3) <> LTrim(Str(Values(0))) Then Return 0
        Next BindingId
        If FblintTsvField(Payload, 8) = "written" Then
            Dim As LongInt BindingRow = Schema27Find("B", LTrim(Str(Values(7))))
            If Values(7) = 0 OrElse Schema27Number(BindingRow, 1) <> Values(5) Then Return 0
        End If
        Marks(StatementRow) Or= 16
        With Inputs(UsingId)
            .PropertyRow = CLng(InputRow): .StatementRow = CLng(StatementRow): .SourceRow = CLng(SourceRow)
            .NamespaceId = CLng(Values(5))
        End With
    Next UsingId
    FailureText = "namespace lifetime journal is inconsistent"
    Dim As LongInt ActiveUsing, ActiveRefresh, RefreshCreated, SeenImports, SeenUsings, SeenRefreshes
    Dim As LongInt WitnessRow = Families(Offset), PreviousTarget, Epoch
    For EventId As LongInt = 1 To EventCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt JournalRow = Schema27Find("K", "symbol", OwnerText, "namespace-event:" + LTrim(Str(EventId)))
        Dim As String KeyText = Schema27Value(JournalRow, 4)
        Dim As LongInt FirstId, SecondId
        Dim As Integer Kind = UnusedNamespaceKey(KeyText, FirstId, SecondId)
        Dim As LongInt RowIndex = Schema27Find("K", "symbol", OwnerText, KeyText)
        If Kind < 1 OrElse Kind > 13 OrElse RowIndex = 0 OrElse Marks(RowIndex) <> 1 OrElse _
           JournalRow <= PreviousTarget OrElse RowIndex <= JournalRow Then Return 0
        ' Both streams are append-ordered compiler detail records. A cached
        ' token can be applied after its original scope ended. Charge its use
        ' at the linked native lookup result, while that import was visible.
        Do While WitnessRow > 0 AndAlso WitnessRow < RowIndex
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            If Marks(WitnessRow) And 32 Then
                If UnusedNamespaceWitness(WitnessRow, ModuleOrdinal, Imports(), Heads(), ReceiverHeads(), Cache(), _
                    LookupContexts(), ReverseMarks(), ForwardMarks(), Queue(), Inputs(), Epoch, WorkLeft) = 0 Then Return 0
                Marks(WitnessRow) Or= 64
            End If
            WitnessRow = Schema27Rows(WitnessRow).NextTag
        Loop
        PreviousTarget = RowIndex
        Marks(RowIndex) Or= 2
        Payload = Schema27Value(RowIndex, 4): WorkLeft -= Len(Payload)
        If WorkLeft < 0 Then Return 0
        Select Case Kind
        Case 1
            SeenUsings += 1
            If FirstId <> SeenUsings OrElse ActiveUsing <> 0 OrElse ActiveRefresh <> 0 Then Return 0
            ActiveUsing = FirstId: Inputs(FirstId).State = 1
        Case 2
            If FirstId <> ActiveUsing OrElse FirstId > UBound(Inputs) OrElse FblintTsvFieldCount(Payload) <> 2 OrElse _
               UnusedNamespaceNumbers(Payload, Values(), 0, 1) = 0 OrElse Values(0) > 1 OrElse _
               Values(1) <> Inputs(FirstId).CreatedCount Then Return 0
            If Values(0) = 0 AndAlso Values(1) <> 0 Then Return 0
            Inputs(FirstId).State = 2: ActiveUsing = 0
        Case 3
            SeenImports += 1
            If FirstId <> SeenImports OrElse FirstId > UBound(Imports) OrElse FblintTsvFieldCount(Payload) <> 10 OrElse _
               UnusedNamespaceNumbers(Payload, Values(), 0, 8) = 0 OrElse _
               Schema20Choice(FblintTsvField(Payload, 9), "|created|preexisting|") = 0 OrElse _
               Values(4) <> ActiveUsing OrElse Values(5) <> ActiveRefresh OrElse _
               UnusedNamespaceContext(Values(), 6, ModuleOrdinal) = 0 Then Return 0
            For Slot As Integer = 0 To 2
                If UnusedNamespaceSubject(Values(Slot), ModuleOrdinal) = 0 Then Return 0
            Next Slot
            If Values(0) > UBound(Targets) OrElse Values(1) > UBound(Heads) OrElse Values(2) > UBound(ReceiverHeads) OrElse _
               Targets(Values(0)) <> Values(1) OrElse _
               UnusedNamespaceSubject(Values(3), ModuleOrdinal, -1) = 0 Then Return 0
            Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(Values(0))))
            If Schema27Number(SymbolRow, 3) <> UNUSED_NAMESPACE_RAW_IMPORT OrElse Schema27Number(SymbolRow, 11) <> Values(3) Then Return 0
            If ActiveUsing Then
                Dim As String UsingPayload = Schema27Value(Inputs(ActiveUsing).PropertyRow, 4)
                If FblintTsvField(UsingPayload, 4) <> LTrim(Str(Values(2))) OrElse _
                   FblintTsvField(Payload, 9) <> "created" Then Return 0
                Inputs(ActiveUsing).CreatedCount += 1
            End If
            If ActiveRefresh Then RefreshCreated += 1
            With Imports(FirstId)
                .NamespaceId = CLng(Values(1)): .UsingId = CLng(Values(4)): .Active = -1: .PropertyRow = CLng(RowIndex)
                .ReceiverId = CLng(Values(2))
                .NextReceiver = ReceiverHeads(.ReceiverId)
                If .NextReceiver Then Imports(.NextReceiver).PreviousReceiver = CLng(FirstId)
                ReceiverHeads(.ReceiverId) = CLng(FirstId)
                .Following = Heads(.NamespaceId)
                If .Following Then Imports(.Following).Previous = CLng(FirstId)
                Heads(.NamespaceId) = CLng(FirstId)
            End With
        Case 4
            If FirstId > UBound(Imports) OrElse Imports(FirstId).Active = 0 OrElse _
               FblintTsvFieldCount(Payload) <> 4 OrElse UnusedNamespaceNumbers(Payload, Values(), 0, 3) = 0 OrElse _
               Values(3) > 1 OrElse UnusedNamespaceContext(Values(), 0, ModuleOrdinal) = 0 Then Return 0
            With Imports(FirstId)
                If .Previous Then Imports(.Previous).Following = .Following Else Heads(.NamespaceId) = .Following
                If .Following Then Imports(.Following).Previous = .Previous
                If .PreviousReceiver Then Imports(.PreviousReceiver).NextReceiver = .NextReceiver Else ReceiverHeads(.ReceiverId) = .NextReceiver
                If .NextReceiver Then Imports(.NextReceiver).PreviousReceiver = .PreviousReceiver
                .Active = 0
            End With
        Case 5
            If FirstId > UBound(Imports) OrElse Imports(FirstId).PropertyRow = 0 OrElse _
               Payload <> IIf(Imports(FirstId).Active, "retained", "removed") Then Return 0
        Case 6
            SeenRefreshes += 1
            If FirstId <> SeenRefreshes OrElse ActiveRefresh <> 0 OrElse ActiveUsing <> 0 OrElse _
               FblintTsvFieldCount(Payload) <> 4 OrElse UnusedNamespaceNumbers(Payload, Values(), 0, 3) = 0 OrElse _
               UnusedNamespaceSubject(Values(0), ModuleOrdinal) = 0 OrElse _
               UnusedNamespaceContext(Values(), 1, ModuleOrdinal) = 0 Then Return 0
            ActiveRefresh = FirstId: RefreshCreated = 0
        Case 7
            If FirstId <> ActiveRefresh OrElse Payload <> LTrim(Str(RefreshCreated)) Then Return 0
            ActiveRefresh = 0
        Case 8
            Dim As LongInt BindingRow = Schema27Find("B", LTrim(Str(FirstId)))
            If BindingRow = 0 OrElse Schema27Rows(BindingRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               FblintTsvFieldCount(Payload) <> 6 OrElse UnusedNamespaceNumbers(Payload, Values(), 0, 5) = 0 OrElse _
               UnusedNamespaceContext(Values(), 0, ModuleOrdinal) = 0 Then Return 0
            For Slot As Integer = 3 To 5
                If UnusedNamespaceSubject(Values(Slot), ModuleOrdinal, -1) = 0 Then Return 0
            Next Slot
            Dim As LongInt OwnerRow = Schema27Find("OWN", "binding", LTrim(Str(FirstId)))
            If Values(0) <> 0 Then
                If Schema27Number(OwnerRow, 3) <> Values(0) Then Return 0
            ElseIf OwnerRow <> 0 Then
                Return 0
            End If
        Case 12
            ' Applied links were checked before replay. Their native results
            ' above, rather than token consumption time, own the visibility use.
        End Select
    Next EventId
    If ActiveUsing <> 0 OrElse ActiveRefresh <> 0 OrElse SeenUsings <> Visibility(0) OrElse _
       SeenImports <> Visibility(1) OrElse SeenRefreshes <> Visibility(3) Then Return 0
    For UsingId As LongInt = 1 To UBound(Inputs)
        If Inputs(UsingId).State <> 2 Then Return 0
    Next UsingId
    For ImportId As LongInt = 1 To UBound(Imports)
        Heads(Imports(ImportId).NamespaceId) = 0
        ReceiverHeads(Imports(ImportId).ReceiverId) = 0
    Next ImportId
    Return -1
End Function


#EndIf
' end of fb_linter_namespace_visibility_inputs.bi
