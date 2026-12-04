' Project: fb-linter compiler procedure inputs
' File: fb_linter_callback_inputs.bi
' Purpose: Validate original anonymous callback conventions and ABI headers.
' Responsibilities: Occurrence counts, native ownership and complete coverage.
' This file intentionally does NOT parse source or infer calling conventions.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_CALLBACK_INPUTS_BI
#Define FB_LINTER_CALLBACK_INPUTS_BI

Type CallbackConventionInput
    PropertyRow As LongInt
    SymbolRow As LongInt
    StatementRow As LongInt
    SourceId As LongInt
    IsExplicit As Integer
    NeedsCallProof As Integer
    NextStatement As Long
End Type

Type ProcedureAbiInput
    PropertyRow As LongInt
    SymbolRow As LongInt
    StatementRow As LongInt
    SourceId As LongInt
    RoleText As String
    HasLibrary As Integer
    HasAlias As Integer
    CallbackCount As LongInt
    FirstCallback As Long
End Type

Const PROCEDURE_CALLBACK_CACHE_BYTES As LongInt = 8 * 1024 * 1024
' Valid roles are at most ten bytes. Reserve two 32-byte runtime string
' allocation units and a terminator instead of counting just text lengths.
Const PROCEDURE_CALLBACK_ROLE_BYTES As LongInt = 65

Type ProcedureCallbackCacheState
    Headers As ProcedureAbiInput Ptr
    Callbacks As CallbackConventionInput Ptr
    Owner As LongInt
    ModelRows As LongInt
    HeaderCount As LongInt
    CallbackCount As LongInt
    OwnerBudget As LongInt
    FieldBudget As LongInt
    Bytes As LongInt
    Declare Destructor()
End Type

Destructor ProcedureCallbackCacheState()
    If Headers <> 0 Then Delete[] Headers
    If Callbacks <> 0 Then Deallocate Callbacks
End Destructor

' One synchronous indexed model owns this immutable copy. Header records own
' managed strings, so NEW/DELETE[] must run their constructors/destructors.
' Every caller receives its own arrays and strings. No worker borrows this
' cache while the main semantic model is being rebuilt or suspended.
Dim Shared ProcedureCallbackCache As ProcedureCallbackCacheState
Dim Shared As LongInt ProcedureCallbackCacheBudget = PROCEDURE_CALLBACK_CACHE_BYTES
Dim Shared As LongInt ProcedureCallbackCacheBuilds, ProcedureCallbackCacheHits

Sub ResetProcedureCallbackCache()
    With ProcedureCallbackCache
        .Owner = 0
        If .Headers <> 0 Then Delete[] .Headers
        If .Callbacks <> 0 Then Deallocate .Callbacks
        .Headers = 0: .Callbacks = 0
        .ModelRows = 0: .HeaderCount = 0: .CallbackCount = 0
        .OwnerBudget = 0: .FieldBudget = 0: .Bytes = 0
    End With
End Sub

Private Function ProcedureCallbackCacheAllowed() As Integer
    Return (Schema27IndexNonce > 0 AndAlso Schema27IndexLoaded <> 0 AndAlso _
        Schema27FieldCacheBudget > 0 AndAlso ProcedureCallbackCacheBudget > 0 AndAlso _
        ProcedureCallbackCacheBudget <= PROCEDURE_CALLBACK_CACHE_BYTES)
End Function

Private Function ReplayProcedureCallbackCache(Headers() As ProcedureAbiInput, ByRef HeaderCount As LongInt, _
    Callbacks() As CallbackConventionInput, ByRef CallbackCount As LongInt) As Integer
    If ProcedureCallbackCacheAllowed() = 0 OrElse Schema27FactsComplete = 0 Then Return 0
    With ProcedureCallbackCache
        If .Owner <> Schema27IndexNonce OrElse .ModelRows <> Schema27RowCount OrElse _
           .OwnerBudget <> ProcedureCallbackCacheBudget OrElse .FieldBudget <> Schema27FieldCacheBudget OrElse _
           .Headers = 0 OrElse .Callbacks = 0 Then Return 0
        ReDim Headers(0 To .HeaderCount), Callbacks(0 To .CallbackCount)
        For Slot As LongInt = 0 To .HeaderCount: Headers(Slot) = .Headers[Slot]: Next Slot
        For Slot As LongInt = 0 To .CallbackCount: Callbacks(Slot) = .Callbacks[Slot]: Next Slot
        HeaderCount = .HeaderCount: CallbackCount = .CallbackCount
    End With
    ProcedureCallbackCacheHits += 1
    Return -1
End Function

Private Sub CaptureProcedureCallbackCache(Headers() As ProcedureAbiInput, ByVal HeaderCount As LongInt, _
    Callbacks() As CallbackConventionInput, ByVal CallbackCount As LongInt)
    ResetProcedureCallbackCache
    If ProcedureCallbackCacheAllowed() = 0 OrElse Schema27FactsComplete = 0 Then Exit Sub
    If HeaderCount < 0 OrElse HeaderCount > Schema27RowCount OrElse _
       CallbackCount < 0 OrElse CallbackCount > Schema27RowCount Then Exit Sub
    Dim As LongInt HeaderBytes = (HeaderCount + 1) * Sizeof(ProcedureAbiInput)
    Dim As LongInt CallbackBytes = (CallbackCount + 1) * Sizeof(CallbackConventionInput)
    ' NEW[] also stores an element count before managed header records.
    Dim As LongInt Available = ProcedureCallbackCacheBudget - Sizeof(ProcedureCallbackCacheState) - Sizeof(UInteger)
    If Available < 0 OrElse HeaderBytes > Available OrElse CallbackBytes > Available - HeaderBytes Then Exit Sub
    Dim As LongInt Bytes = HeaderBytes + CallbackBytes
    For Slot As LongInt = 0 To HeaderCount
        If Len(Headers(Slot).RoleText) > 10 Then Exit Sub
        If Len(Headers(Slot).RoleText) > 0 Then
            If PROCEDURE_CALLBACK_ROLE_BYTES > Available - Bytes Then Exit Sub
            Bytes += PROCEDURE_CALLBACK_ROLE_BYTES
        End If
    Next Slot
    With ProcedureCallbackCache
        .Headers = New ProcedureAbiInput[HeaderCount + 1]
        If .Headers = 0 Then Exit Sub
        .Callbacks = Callocate(CallbackBytes)
        If .Callbacks = 0 Then ResetProcedureCallbackCache: Exit Sub
        For Slot As LongInt = 0 To HeaderCount
            .Headers[Slot] = Headers(Slot)
            ' String allocation failure must leave the valid uncached result
            ' with its caller, rather than publish an incomplete cached copy.
            If .Headers[Slot].RoleText <> Headers(Slot).RoleText Then ResetProcedureCallbackCache: Exit Sub
        Next Slot
        For Slot As LongInt = 0 To CallbackCount: .Callbacks[Slot] = Callbacks(Slot): Next Slot
        .HeaderCount = HeaderCount: .CallbackCount = CallbackCount
        .ModelRows = Schema27RowCount: .OwnerBudget = ProcedureCallbackCacheBudget
        .FieldBudget = Schema27FieldCacheBudget
        .Bytes = Bytes + Sizeof(ProcedureCallbackCacheState) + Sizeof(UInteger)
        ' Publish only a complete copy of a fully accepted model.
        .Owner = Schema27IndexNonce
    End With
    ProcedureCallbackCacheBuilds += 1
End Sub

Private Function CallbackInputsAvailable(ByVal ModuleOrdinal As LongInt) As Integer
    Return Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "procedure-callback-inputs"), 3) = "available"
End Function

Private Function CallbackSignatureMark(ByVal SymbolRow As LongInt, ByVal Stamp As Long, _
    Seen() As Long, Queue() As Long, ByRef Count As LongInt) As Integer
    If SymbolRow = 0 OrElse Seen(SymbolRow) = Stamp Then Return -1
    If Schema27Value(Schema27Find("F", Schema27Value(SymbolRow, 1)), 2) <> "procedure-pointer" Then Return -1
    If Count >= UBound(Queue) Then Return 0
    Seen(SymbolRow) = Stamp: Count += 1: Queue(Count) = CLng(SymbolRow)
    Return -1
End Function

Private Function MarkCallbackSignature(ByVal RootRow As LongInt, ByVal Stamp As Long, Seen() As Long, _
    Queue() As Long, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt Count = 1, Position = 1
    Queue(1) = CLng(RootRow): Seen(RootRow) = Stamp
    Do While Position <= Count
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String SymbolId = Schema27Value(Queue(Position), 1)
        Dim As LongInt TypeRow = Schema27Find("T", SymbolId), SignatureRow = Schema27Find("F", SymbolId)
        Dim As LongInt SubType = Schema27Subject("symbol", Schema27Value(TypeRow, 7))
        If CallbackSignatureMark(SubType, Stamp, Seen(), Queue(), Count) = 0 Then Return 0
        For Ordinal As LongInt = 0 To Schema27Number(SignatureRow, 4) - 1
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Dim As LongInt FormalRow = Schema27Find("G", SymbolId, LTrim(Str(Ordinal)))
            Dim As LongInt FormalType = Schema27Find("T", Schema27Value(FormalRow, 2))
            SubType = Schema27Subject("symbol", Schema27Value(FormalType, 7))
            If CallbackSignatureMark(SubType, Stamp, Seen(), Queue(), Count) = 0 Then Return 0
        Next Ordinal
        Position += 1
    Loop
    Return -1
End Function

Function BuildProcedureCallbacks(Headers() As ProcedureAbiInput, ByRef HeaderCount As LongInt, _
    Callbacks() As CallbackConventionInput, ByRef CallbackCount As LongInt) As Integer
    HeaderCount = 0: CallbackCount = 0
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If CallbackInputsAvailable(ModuleOrdinal) AndAlso ProcedureInputAvailable(ModuleOrdinal) = 0 Then Return 0
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = PROCEDURE_INPUT_WORK_LIMIT, RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len("procedure-abi-input:")) = "procedure-abi-input:" Then HeaderCount += 1
        If Left(KeyText, Len("callback-convention-input:")) = "callback-convention-input:" Then CallbackCount += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ReDim Headers(0 To HeaderCount): ReDim Callbacks(0 To CallbackCount)
    Dim As Long HeaderSlots(), CallbackHeads(), CallbackCounts()
    Dim As UByte Matched(), IdSeen()
    ReDim HeaderSlots(0 To Schema27RowCount): ReDim CallbackHeads(0 To Schema27RowCount)
    ReDim CallbackCounts(0 To Schema27RowCount): ReDim Matched(0 To Schema27RowCount)
    ReDim IdSeen(0 To Schema27RowCount)
    Dim As LongInt HeaderSlot, CallbackSlot, UnmatchedCallbacks
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3), Payload = Schema27Value(RowIndex, 4)
        Dim As Integer IsHeader = Left(KeyText, Len("procedure-abi-input:")) = "procedure-abi-input:"
        Dim As Integer IsCallback = Left(KeyText, Len("callback-convention-input:")) = "callback-convention-input:"
        If IsHeader OrElse IsCallback Then
            WorkLeft -= Len(KeyText) + Len(Payload): If WorkLeft < 0 Then Return 0
            Dim As LongInt Identity, StatementId, SourceId
            Dim As String PrefixText = IIf(IsHeader, "procedure-abi-input:", "callback-convention-input:")
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               DeclarationInputInteger(Mid(KeyText, Len(PrefixText) + 1), Identity) = 0 OrElse _
               FblintTsvFieldCount(Payload) <> IIf(IsHeader, 6, 3) OrElse _
               DeclarationInputInteger(FblintTsvField(Payload, 0), StatementId) = 0 OrElse _
               DeclarationInputInteger(FblintTsvField(Payload, IIf(IsHeader, 4, 2)), SourceId) = 0 Then Return 0
            If Identity > Schema27RowCount OrElse IdSeen(Identity) Then Return 0
            IdSeen(Identity) = 1
            Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
            Dim As LongInt SymbolRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
            Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(SourceId)))
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            If StatementRow = 0 OrElse SymbolRow = 0 OrElse SourceRow = 0 OrElse _
               Schema27Number(SymbolRow, 3) <> 3 OrElse CallbackInputsAvailable(ModuleOrdinal) = 0 OrElse _
               Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(SymbolRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(SourceRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Number(StatementRow, 5) <> SourceId Then Return 0
            Dim As LongInt EndingRow = Schema27Find("STE", LTrim(Str(StatementId)))
            Dim As String EndingText = Schema27Value(EndingRow, 3)
            If IsHeader Then
                If EndingText <> "parsed" OrElse HeaderSlots(StatementRow) <> 0 Then Return 0
                Dim As String RoleText = FblintTsvField(Payload, 1), LibraryText = FblintTsvField(Payload, 2)
                Dim As String AliasText = FblintTsvField(Payload, 3), CountText = FblintTsvField(Payload, 5)
                Dim As LongInt CountValue
                If Schema20Choice(RoleText, "|prototype|definition|") = 0 OrElse _
                   Schema20Flag(LibraryText) = 0 OrElse Schema20Flag(AliasText) = 0 OrElse _
                   DeclarationInputInteger(CountText, CountValue, 0) = 0 OrElse _
                   CountValue > CallbackCount OrElse (RoleText = "definition" AndAlso LibraryText <> "0") Then Return 0
                HeaderSlot += 1: HeaderSlots(StatementRow) = CLng(HeaderSlot)
                With Headers(HeaderSlot)
                    .PropertyRow = RowIndex: .StatementRow = StatementRow: .SymbolRow = SymbolRow
                    .SourceId = SourceId: .RoleText = RoleText: .HasLibrary = (LibraryText = "1")
                    .HasAlias = (AliasText = "1"): .CallbackCount = CountValue
                End With
            Else
                Dim As String ExplicitText = FblintTsvField(Payload, 1)
                If EndingText <> "parsed" AndAlso _
                   (EndingText <> "unmatched" OrElse Schema27Value(EndingRow, 2) <> "unmatched") Then Return 0
                If Schema20Flag(ExplicitText) = 0 OrElse _
                   Schema27Value(Schema27Find("F", Schema27Value(RowIndex, 2)), 2) <> "procedure-pointer" Then Return 0
                CallbackSlot += 1
                With Callbacks(CallbackSlot)
                    .PropertyRow = RowIndex: .StatementRow = StatementRow: .SymbolRow = SymbolRow
                    .SourceId = SourceId: .IsExplicit = (ExplicitText = "1")
                    .NeedsCallProof = (EndingText = "unmatched")
                    If .NeedsCallProof Then UnmatchedCallbacks += 1
                    .NextStatement = CallbackHeads(StatementRow)
                End With
                CallbackHeads(StatementRow) = CLng(CallbackSlot): CallbackCounts(StatementRow) += 1
            End If
        ElseIf Left(KeyText, Len("procedure-abi-")) = "procedure-abi-" OrElse _
               Left(KeyText, Len("callback-convention-")) = "callback-convention-" Then
            Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' CAST(SUB(...), pointer)(...) can consume and publish a void call while
    ' the statement dispatcher retains its unmatched route. Accept a callback
    ' receipt there only when the typed AST proves an indirect void call with
    ' the same statement and reachable signature. Nested callback types
    ' are part of that selected signature, even when they are not called here. Named headers still require a
    ' parsed ending, and unused or differently typed receipts remain invalid.
    Dim As Long Seen(), Queue()
    If UnmatchedCallbacks > 0 Then
        ReDim Seen(0 To Schema27RowCount): ReDim Queue(0 To Schema27Count("F") + 1)
    End If
    RowIndex = Schema27First("N")
    Do While RowIndex > 0 AndAlso UnmatchedCallbacks > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        ' Schema-27 class 9 is CALL; datatype 0 is VOID.
        If Schema27Number(RowIndex, 4) = 9 AndAlso Schema27Number(RowIndex, 8) = 0 AndAlso _
           Schema27Value(Schema27Find("K", "node", Schema27Value(RowIndex, 1), "call-kind"), 4) = "indirect" Then
            Dim As LongInt OwnerRow = Schema27Find("OWN", "node", Schema27Value(RowIndex, 1))
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
            Dim As LongInt TargetRow = Schema27Subject("symbol", Schema27Value(RowIndex, 9))
            If TargetRow = 0 OrElse MarkCallbackSignature(TargetRow, CLng(RowIndex), Seen(), Queue(), WorkLeft) = 0 Then Return 0
            Dim As Long Slot = CallbackHeads(StatementRow)
            Do While Slot > 0
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                With Callbacks(Slot)
                    If .NeedsCallProof AndAlso Seen(.SymbolRow) = RowIndex Then
                        .NeedsCallProof = 0
                        UnmatchedCallbacks -= 1
                    End If
                    Slot = .NextStatement
                End With
            Loop
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If UnmatchedCallbacks <> 0 Then Return 0
    Dim As ProcedureTypeInput TypedHeaders()
    Dim As LongInt TypedCount
    If IndexProcedureTypes(TypedHeaders(), TypedCount) = 0 Then Return 0
    For Slot As LongInt = 1 To TypedCount
        With TypedHeaders(Slot)
            If CallbackInputsAvailable(Schema27Rows(.StatementRow).ModuleOrdinal) = 0 Then Continue For
            Dim As LongInt AbiSlot = HeaderSlots(.StatementRow)
            If AbiSlot = 0 OrElse Headers(AbiSlot).SymbolRow <> .SymbolRow OrElse _
               Headers(AbiSlot).RoleText <> .RoleText OrElse Matched(.StatementRow) Then Return 0
            Matched(.StatementRow) = 1
        End With
    Next Slot
    For Slot As LongInt = 1 To HeaderCount
        With Headers(Slot)
            If Matched(.StatementRow) = 0 OrElse .CallbackCount <> CallbackCounts(.StatementRow) Then Return 0
            .FirstCallback = CallbackHeads(.StatementRow)
        End With
    Next Slot
    Return -1
End Function

Function IndexProcedureCallbacks(Headers() As ProcedureAbiInput, ByRef HeaderCount As LongInt, _
    Callbacks() As CallbackConventionInput, ByRef CallbackCount As LongInt) As Integer
    If ReplayProcedureCallbackCache(Headers(), HeaderCount, Callbacks(), CallbackCount) Then Return -1
    ResetProcedureCallbackCache
    If BuildProcedureCallbacks(Headers(), HeaderCount, Callbacks(), CallbackCount) = 0 Then Return 0
    CaptureProcedureCallbackCache Headers(), HeaderCount, Callbacks(), CallbackCount
    Return -1
End Function

Function Schema27ValidateProcedureCallbacks() As Integer
    Dim As ProcedureAbiInput Headers()
    Dim As CallbackConventionInput Callbacks()
    Dim As LongInt HeaderCount, CallbackCount
    ' Validation must rebuild even if the caller explicitly revalidates an
    ' accepted model. A cached result never certifies a second graph pass.
    ResetProcedureCallbackCache
    Return BuildProcedureCallbacks(Headers(), HeaderCount, Callbacks(), CallbackCount)
End Function

#EndIf
' end of fb_linter_callback_inputs.bi
