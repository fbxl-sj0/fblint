' Project: fb-linter POSIX thread API policies
' File: fb_linter_native_thread_calls.bi
' Purpose: Review process-terminating signals and asynchronous cancellation.
' Responsibilities: Selected target constants, C ABI signatures and argument proofs.
' This file intentionally does NOT infer handlers, indirect calls or shutdown intent.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NATIVE_THREAD_CALLS_BI
#Define FB_LINTER_NATIVE_THREAD_CALLS_BI
#Include Once "fb_linter_semantic_known_bits.bi"

Function NativeThreadTarget(ByVal ModuleOrdinal As LongInt) As String
    Dim As String TargetText = Schema27Value(Schema27Find("Q", LTrim(Str(ModuleOrdinal))), 2)
    Dim As Integer Separator = InStr(TargetText, "-")
    If Separator > 0 Then TargetText = Left(TargetText, Separator - 1)
    Return TargetText
End Function

Function NativeThreadConstant(ByVal ModuleOrdinal As LongInt, ByRef AliasText As String, _
    ByRef ExpectedValue As ULongInt) As Integer
    Dim As String TargetText = NativeThreadTarget(ModuleOrdinal)
    If Schema20Choice(TargetText, "|linux|android|darwin|freebsd|netbsd|openbsd|dragonfly|haiku|solaris|") = 0 Then Return 0
    If AliasText = "pthread_kill" Then
        ' These native systems define SIGTERM as 15. A source constant with
        ' the same spelling but another value is not a process-killing signal.
        ExpectedValue = 15ull
        Return -1
    End If
    ' Bionic deliberately does not implement POSIX thread cancellation.
    ' An imported same-name third-party routine is not a native Bionic API.
    If TargetText = "android" Then Return 0
    ' Cancellation constants are library ABI values, not POSIX-assigned
    ' numbers. Darwin's zero means asynchronous, not deferred. The platform
    ' header evidence for each profile is listed in NATIVE-THREAD-AUDIT-134.md.
    Select Case TargetText
    Case "linux", "netbsd": ExpectedValue = 1ull
    Case "darwin": ExpectedValue = 0ull
    Case Else: ExpectedValue = 2ull
    End Select
    Return -1
End Function

Function NativeThreadSignature(ByVal ProcedureId As LongInt, ByRef AliasText As String, _
    ByRef RuleText As String) As Integer
    RuleText = ""
    If AliasText <> "pthread_kill" AndAlso AliasText <> "pthread_setcanceltype" Then Return 0
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", ProcedureText, "value")
    If Schema27Value(ProcedureRow, 2) <> "function" OrElse Schema27Number(ProcedureRow, 4) <> 2 OrElse _
       Schema27Number(TypeRow, 6) <> 0 OrElse Schema27Number(TypeRow, 5) <> 0 OrElse _
       Schema27Number(TypeRow, 9) <> 4 OrElse Schema20Choice(Schema27Value(TypeRow, 4), "|long|integer|") = 0 Then Return 0
    Dim As LongInt ModuleOrdinal = Schema27Rows(ProcedureRow).ModuleOrdinal
    Dim As ULongInt ExpectedValue
    If NativeThreadConstant(ModuleOrdinal, AliasText, ExpectedValue) = 0 Then Return 0
    If AliasText = "pthread_setcanceltype" Then
        If SemanticCallFormal(ProcedureId, 0, "int") = 0 OrElse SemanticCallFormal(ProcedureId, 1, "intptr") = 0 Then Return 0
        RuleText = "FBL-THREAD-002"
        Return -1
    End If
    If SemanticCallFormal(ProcedureId, 1, "int") = 0 Then Return 0
    Dim As LongInt FormalRow = Schema27Find("G", ProcedureText, "0")
    TypeRow = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
    If Schema27Value(FormalRow, 4) <> "byval" Then Return 0
    Dim As String TargetText = NativeThreadTarget(ModuleOrdinal)
    Select Case TargetText
    Case "linux"
        If SemanticCallFormal(ProcedureId, 0, "size") = 0 Then Return 0
    Case "android", "solaris"
        ' Bionic pthread_t is a signed native long; Solaris thread_t is
        ' unsigned int. Neither is a pointer to an FB array descriptor.
        If Schema27Number(TypeRow, 6) <> 0 OrElse Schema27Number(TypeRow, 5) <> 0 Then Return 0
        If TargetText = "solaris" Then
            If Schema27Number(TypeRow, 9) <> 4 OrElse Schema20Choice(Schema27Value(TypeRow, 4), "|ulong|uinteger|") = 0 Then Return 0
        Else
            If Schema27Number(TypeRow, 9) <> Schema27Number(Schema27Find("Q", LTrim(Str(ModuleOrdinal))), 6) OrElse _
               Schema20Choice(Schema27Value(TypeRow, 4), "|long|integer|longint|") = 0 Then Return 0
        End If
    Case Else
        If Schema27Number(TypeRow, 6) <> 1 Then Return 0
    End Select
    RuleText = "FBL-THREAD-001"
    Return -1
End Function

Function NativeThreadCallMessage(ByRef Snapshot As SemanticCallIndex, ByVal Slot As LongInt, _
    ByRef AliasText As String, ByRef MessageText As String, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    MessageText = ""
    Dim As LongInt RowIndex = Snapshot.Nodes(Slot).RowIndex
    Dim As ULongInt ExpectedValue
    If NativeThreadConstant(Schema27Rows(RowIndex).ModuleOrdinal, AliasText, ExpectedValue) = 0 Then Return -1
    Dim As LongInt ArgumentSlot
    Dim As Integer Ordinal = IIf(AliasText = "pthread_kill", 1, 0)
    If SemanticCallSelectedArgument(Snapshot, Slot, Ordinal, ArgumentSlot, WorkLeft, FailureText) = 0 Then Return 0
    Dim As SemanticKnownBits Value
    If SemanticNativeKnownBits(Snapshot, Snapshot.Nodes(ArgumentSlot).LeftSlot, Value, WorkLeft, FailureText) = 0 Then Return 0
    ' Read the selected C int after conversion, including omitted defaults.
    ' A runtime value remains unknown; spelling never establishes its value.
    If Value.Bits <> 32 OrElse (Value.OneBits Or Value.ZeroBits) <> SemanticKnownBitsMask(32) OrElse _
       Value.OneBits <> ExpectedValue Then Return -1
    If AliasText = "pthread_kill" Then
        MessageText = "SIGTERM's default disposition terminates the process, not just the selected thread. Review cooperative shutdown or the application's intentional signal handling."
    Else
        MessageText = "PTHREAD_CANCEL_ASYNCHRONOUS can interrupt a thread while it owns locks or resources. Review deferred cancellation and cleanup at controlled cancellation points; this does not prove deferred cancellation safe in a signal handler."
    End If
    Return -1
End Function

#EndIf
' end of fb_linter_native_thread_calls.bi
