' Project: fb-linter regression tests
' File: test_callback_cache_reader.bas
' Purpose: Compare cached procedure/callback records with the original pass.
' Responsibilities: Field/string parity, ownership, model identity and fallback.
' This file intentionally does NOT infer callback types or test unrelated rules.

Sub CallbackCacheRequire(ByVal Condition As Integer, ByRef MessageText As String)
    If Condition = 0 Then Print "Callback cache: "; MessageText: End 1
End Sub

Function CallbackCacheHeadersMatch(ByRef Expected As ProcedureAbiInput, ByRef Actual As ProcedureAbiInput) As Integer
    With Expected
        Return (.PropertyRow = Actual.PropertyRow AndAlso .SymbolRow = Actual.SymbolRow AndAlso _
            .StatementRow = Actual.StatementRow AndAlso .SourceId = Actual.SourceId AndAlso _
            .RoleText = Actual.RoleText AndAlso .HasLibrary = Actual.HasLibrary AndAlso _
            .HasAlias = Actual.HasAlias AndAlso .CallbackCount = Actual.CallbackCount AndAlso _
            .FirstCallback = Actual.FirstCallback)
    End With
End Function

Function CallbackCacheInputsMatch(ByRef Expected As CallbackConventionInput, ByRef Actual As CallbackConventionInput) As Integer
    With Expected
        Return (.PropertyRow = Actual.PropertyRow AndAlso .SymbolRow = Actual.SymbolRow AndAlso _
            .StatementRow = Actual.StatementRow AndAlso .SourceId = Actual.SourceId AndAlso _
            .IsExplicit = Actual.IsExplicit AndAlso .NeedsCallProof = Actual.NeedsCallProof AndAlso _
            .NextStatement = Actual.NextStatement)
    End With
End Function

Sub CallbackCacheCompare(ReferenceHeaders() As ProcedureAbiInput, ByVal ReferenceHeaderCount As LongInt, _
    ReferenceCallbacks() As CallbackConventionInput, ByVal ReferenceCallbackCount As LongInt, _
    Headers() As ProcedureAbiInput, ByVal HeaderCount As LongInt, _
    Callbacks() As CallbackConventionInput, ByVal CallbackCount As LongInt)
    CallbackCacheRequire HeaderCount = ReferenceHeaderCount AndAlso CallbackCount = ReferenceCallbackCount, "counts differ"
    CallbackCacheRequire LBound(Headers) = 0 AndAlso UBound(Headers) = HeaderCount AndAlso _
        LBound(Callbacks) = 0 AndAlso UBound(Callbacks) = CallbackCount, "output bounds differ"
    For Slot As LongInt = 0 To HeaderCount
        CallbackCacheRequire CallbackCacheHeadersMatch(ReferenceHeaders(Slot), Headers(Slot)), "header field differs"
    Next Slot
    For Slot As LongInt = 0 To CallbackCount
        CallbackCacheRequire CallbackCacheInputsMatch(ReferenceCallbacks(Slot), Callbacks(Slot)), "callback field differs"
    Next Slot
End Sub

Function PreviousBuildProcedureCallbacks(Headers() As ProcedureAbiInput, ByRef HeaderCount As LongInt, _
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

Sub RunCallbackCacheReader(ByRef ModelPath As String, ByRef ModeText As String)
    Dim As ProcedureAbiInput ReferenceHeaders(), Headers()
    Dim As CallbackConventionInput ReferenceCallbacks(), Callbacks()
    Dim As LongInt ReferenceHeaderCount, ReferenceCallbackCount, HeaderCount, CallbackCount
    Dim As LongInt SavedFieldBudget = Schema27FieldCacheBudget, SavedNonce = Schema27IndexNonce
    Dim As LongInt InitialBuilds = ProcedureCallbackCacheBuilds, InitialHits = ProcedureCallbackCacheHits
    CallbackCacheRequire ProcedureCallbackCache.Owner = 0, "validation published a cache"
    CallbackCacheRequire PreviousBuildProcedureCallbacks(ReferenceHeaders(), ReferenceHeaderCount, _
        ReferenceCallbacks(), ReferenceCallbackCount), "original pass failed"
    CallbackCacheRequire ReferenceHeaderCount > 0, "fixture lacks procedure headers"
    If ModeText <> "callback-cache-profile" Then _
        CallbackCacheRequire ReferenceCallbackCount > 0, "fixture lacks callback records"
    CallbackCacheRequire IndexProcedureCallbacks(Headers(), HeaderCount, Callbacks(), CallbackCount), "capture failed"
    CallbackCacheRequire ProcedureCallbackCacheBuilds = InitialBuilds + 1 AndAlso _
        ProcedureCallbackCacheHits = InitialHits AndAlso ProcedureCallbackCache.Owner = SavedNonce, "capture counters differ"
    CallbackCacheRequire ProcedureCallbackCache.Bytes <= PROCEDURE_CALLBACK_CACHE_BYTES, "cache exceeds its bound"
    CallbackCacheCompare ReferenceHeaders(), ReferenceHeaderCount, ReferenceCallbacks(), ReferenceCallbackCount, _
        Headers(), HeaderCount, Callbacks(), CallbackCount

    If ModeText = "callback-cache-profile" Then
        Dim As Double StartedAt = Timer
        For PassIndex As Integer = 1 To 10
            CallbackCacheRequire PreviousBuildProcedureCallbacks(Headers(), HeaderCount, Callbacks(), CallbackCount), "profile original failed"
        Next PassIndex
        Dim As Double PreviousSeconds = Timer - StartedAt
        If PreviousSeconds < 0 Then PreviousSeconds += 86400
        StartedAt = Timer
        For PassIndex As Integer = 1 To 10
            CallbackCacheRequire IndexProcedureCallbacks(Headers(), HeaderCount, Callbacks(), CallbackCount), "profile replay failed"
        Next PassIndex
        Dim As Double CurrentSeconds = Timer - StartedAt
        If CurrentSeconds < 0 Then CurrentSeconds += 86400
        CallbackCacheCompare ReferenceHeaders(), ReferenceHeaderCount, ReferenceCallbacks(), ReferenceCallbackCount, _
            Headers(), HeaderCount, Callbacks(), CallbackCount
        Print "Callback cache profile: headers="; HeaderCount; " callbacks="; CallbackCount; _
            " original="; PreviousSeconds; " cached="; CurrentSeconds
        End 0
    End If

    If ModeText = "callback-cache-replace" Then
        Dim As Schema27IndexSnapshot Saved
        Dim As String Types()
        Dim As LongInt Ids()
        CallbackCacheRequire Schema27SuspendIndex(Saved), "suspend failed"
        CallbackCacheRequire Schema27FactsComplete = 0 AndAlso Schema27IndexNonce <> SavedNonce, "suspend retains accepted identity"
        Schema27ResumeIndex Saved
        InitialHits = ProcedureCallbackCacheHits
        CallbackCacheRequire Schema27IndexNonce = SavedNonce, "resume changed original identity"
        CallbackCacheRequire IndexProcedureCallbacks(Headers(), HeaderCount, Callbacks(), CallbackCount), "resumed replay failed"
        CallbackCacheRequire ProcedureCallbackCacheHits = InitialHits + 1, "unchanged resume missed cache"
        CallbackCacheRequire Schema27SuspendIndex(Saved), "second suspend failed"
        CallbackCacheRequire FblintValidateSchema27Metadata(ModelPath, Types(), Ids()), "secondary load failed"
        CallbackCacheRequire Schema27IndexNonce <> SavedNonce AndAlso ProcedureCallbackCache.Owner = 0, "secondary load retained original cache"
        CallbackCacheRequire IndexProcedureCallbacks(Headers(), HeaderCount, Callbacks(), CallbackCount), "secondary capture failed"
        CallbackCacheRequire ProcedureCallbackCache.Owner = Schema27IndexNonce, "secondary owner differs"
        Schema27ResumeIndex Saved
        InitialBuilds = ProcedureCallbackCacheBuilds: InitialHits = ProcedureCallbackCacheHits
        CallbackCacheRequire IndexProcedureCallbacks(Headers(), HeaderCount, Callbacks(), CallbackCount), "restored original failed"
        CallbackCacheRequire ProcedureCallbackCacheBuilds = InitialBuilds + 1 AndAlso _
            ProcedureCallbackCacheHits = InitialHits, "secondary cache crossed into original model"
        CallbackCacheCompare ReferenceHeaders(), ReferenceHeaderCount, ReferenceCallbacks(), ReferenceCallbackCount, _
            Headers(), HeaderCount, Callbacks(), CallbackCount
        CallbackCacheRequire FblintValidateSchema27Metadata(ModelPath, Types(), Ids()), "replacement failed"
        CallbackCacheRequire Schema27IndexNonce <> SavedNonce AndAlso ProcedureCallbackCache.Owner = 0, "replacement retained cache owner"
        CallbackCacheRequire IndexProcedureCallbacks(Headers(), HeaderCount, Callbacks(), CallbackCount), "replacement capture failed"
        CallbackCacheCompare ReferenceHeaders(), ReferenceHeaderCount, ReferenceCallbacks(), ReferenceCallbackCount, _
            Headers(), HeaderCount, Callbacks(), CallbackCount
        Print "Callback cache replacement and suspend/resume passed: headers="; HeaderCount; " callbacks="; CallbackCount
        End 0
    End If

    Dim As Schema27Record SavedRows()
    Dim As Schema27AliasRecord SavedAliases()
    ReDim SavedRows(0 To Schema27RowCount), SavedAliases(0 To Schema27AliasCount)
    For RowIndex As LongInt = 1 To Schema27RowCount
        Schema27Rows(RowIndex).WorkCount = RowIndex Mod 17
        Schema27Rows(RowIndex).WorkValue = RowIndex Mod 19
        Schema27Rows(RowIndex).WorkOrdinal = RowIndex Mod 23
        SavedRows(RowIndex) = Schema27Rows(RowIndex)
    Next RowIndex
    For RowIndex As LongInt = 1 To Schema27AliasCount
        SavedAliases(RowIndex) = Schema27Aliases(RowIndex)
    Next RowIndex
    Dim As String SavedPool = Schema27LinePool
    ' Change every caller-owned field, including slot zero and managed strings.
    For Slot As LongInt = 0 To HeaderCount
        With Headers(Slot)
            .PropertyRow = -1: .SymbolRow = -1: .StatementRow = -1: .SourceId = -1
            .RoleText = String(257, "x"): .HasLibrary = 1: .HasAlias = 1
            .CallbackCount = -1: .FirstCallback = -1
        End With
    Next Slot
    For Slot As LongInt = 0 To CallbackCount
        With Callbacks(Slot)
            .PropertyRow = -1: .SymbolRow = -1: .StatementRow = -1: .SourceId = -1
            .IsExplicit = 1: .NeedsCallProof = 1: .NextStatement = -1
        End With
    Next Slot
    InitialHits = ProcedureCallbackCacheHits
    CallbackCacheRequire IndexProcedureCallbacks(Headers(), HeaderCount, Callbacks(), CallbackCount), "warm replay failed"
    CallbackCacheRequire ProcedureCallbackCacheHits = InitialHits + 1, "warm replay rebuilt"
    CallbackCacheCompare ReferenceHeaders(), ReferenceHeaderCount, ReferenceCallbacks(), ReferenceCallbackCount, _
        Headers(), HeaderCount, Callbacks(), CallbackCount
    For Probe As Integer = 0 To 6
        Select Case Probe
        Case 0: ProcedureCallbackCacheBudget = 1
        Case 1: ProcedureCallbackCacheBudget = PROCEDURE_CALLBACK_CACHE_BYTES + 1
        Case 2: Schema27FieldCacheBudget = 0
        Case 3: Schema27IndexNonce = 0
        Case 4: Schema27FactsComplete = 0
        Case 5: Schema27IndexLoaded = 0
        Case 6: ProcedureCallbackCacheBudget = 0
        End Select
        InitialHits = ProcedureCallbackCacheHits
        CallbackCacheRequire IndexProcedureCallbacks(Headers(), HeaderCount, Callbacks(), CallbackCount), "fallback rejected valid model"
        CallbackCacheRequire ProcedureCallbackCache.Owner = 0 AndAlso _
            ProcedureCallbackCacheHits = InitialHits, "fallback replayed cache"
        CallbackCacheCompare ReferenceHeaders(), ReferenceHeaderCount, ReferenceCallbacks(), ReferenceCallbackCount, _
            Headers(), HeaderCount, Callbacks(), CallbackCount
        ProcedureCallbackCacheBudget = PROCEDURE_CALLBACK_CACHE_BYTES
        Schema27FieldCacheBudget = SavedFieldBudget: Schema27IndexNonce = SavedNonce
        Schema27FactsComplete = -1: Schema27IndexLoaded = -1
        CallbackCacheRequire IndexProcedureCallbacks(Headers(), HeaderCount, Callbacks(), CallbackCount), "fallback recovery failed"
    Next Probe
    CallbackCacheRequire SavedPool = Schema27LinePool, "wire pool changed"
    For RowIndex As LongInt = 1 To Schema27RowCount
        With Schema27Rows(RowIndex)
            CallbackCacheRequire .LineOffset = SavedRows(RowIndex).LineOffset AndAlso _
                .LineLength = SavedRows(RowIndex).LineLength AndAlso .KeyText = SavedRows(RowIndex).KeyText AndAlso _
                .NextTag = SavedRows(RowIndex).NextTag AndAlso .NextHash = SavedRows(RowIndex).NextHash AndAlso _
                .AliasIndex = SavedRows(RowIndex).AliasIndex AndAlso .ModuleOrdinal = SavedRows(RowIndex).ModuleOrdinal AndAlso _
                .WorkCount = SavedRows(RowIndex).WorkCount AndAlso .WorkValue = SavedRows(RowIndex).WorkValue AndAlso _
                .WorkOrdinal = SavedRows(RowIndex).WorkOrdinal, "shared row changed"
        End With
    Next RowIndex
    For RowIndex As LongInt = 1 To Schema27AliasCount
        With Schema27Aliases(RowIndex)
            CallbackCacheRequire .KeyText = SavedAliases(RowIndex).KeyText AndAlso _
                .RowIndex = SavedAliases(RowIndex).RowIndex AndAlso .NextHash = SavedAliases(RowIndex).NextHash, "alias changed"
        End With
    Next RowIndex
    ' A warm cache cannot certify explicit revalidation of a damaged model.
    Dim As Long PropertyRow = CLng(ReferenceHeaders(1).PropertyRow)
    Dim As Long SavedModule = Schema27Rows(PropertyRow).ModuleOrdinal
    Schema27Rows(PropertyRow).ModuleOrdinal = 0
    CallbackCacheRequire Schema27ValidateProcedureCallbacks() = 0 AndAlso _
        ProcedureCallbackCache.Owner = 0, "damaged revalidation accepted cached result"
    Schema27Rows(PropertyRow).ModuleOrdinal = SavedModule
    CallbackCacheRequire Schema27ValidateProcedureCallbacks(), "restored revalidation failed"
    CallbackCacheRequire ProcedureCallbackCache.Owner = 0, "revalidation published cache"
    For PassIndex As Integer = 1 To 50
        ResetProcedureCallbackCache
        CallbackCacheRequire IndexProcedureCallbacks(Headers(), HeaderCount, Callbacks(), CallbackCount), "managed string recapture failed"
    Next PassIndex
    CallbackCacheCompare ReferenceHeaders(), ReferenceHeaderCount, ReferenceCallbacks(), ReferenceCallbackCount, _
        Headers(), HeaderCount, Callbacks(), CallbackCount
    Print "Callback cache parity, ownership, bounded fallback and revalidation passed: headers="; HeaderCount; _
        " callbacks="; CallbackCount; " bytes="; ProcedureCallbackCache.Bytes
    End 0
End Sub
' end of test_callback_cache_reader.bas
