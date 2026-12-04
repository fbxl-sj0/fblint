' Project: fb-linter signal-handler policy
' File: fb_linter_signal_handler.bi
' Purpose: Detect calls that are unsafe or unverifiable in registered handlers.
' Responsibilities: Resolve signal registrations, walk direct source calls and
' apply the configured minimal or POSIX async-signal-safe API contract.
' This file intentionally does NOT infer callback targets from variables,
' certify arbitrary runtime helpers or simulate signal delivery.
' Physical and macro source calls use compiler-owned occurrence identities.
'
' LLVM's bugprone-signal-handler check starts at an exact call to signal(),
' traverses direct user-function bodies and treats unknown external functions
' as unsafe. FreeBASIC has no C++ language mode, so this implementation keeps
' the C rule and requires the registered callback itself to use the C ABI.
#Ifndef FB_LINTER_SIGNAL_HANDLER_BI
#Define FB_LINTER_SIGNAL_HANDLER_BI
#Include Once "fb_linter_semantic_native_calls.bi"

Const SIGNAL_HANDLER_RULE_ID As String = "FBL-SEC-030"
Const SIGNAL_HANDLER_WORK_LIMIT As LongInt = 64000000

Const SIGNAL_HANDLER_UNSAFE_EXTERNAL As UByte = 1
Const SIGNAL_HANDLER_UNVERIFIABLE_HANDLER As UByte = 2
Const SIGNAL_HANDLER_INVALID_HANDLER_ABI As UByte = 3
Const SIGNAL_HANDLER_UNVERIFIABLE_CALL As UByte = 4
Const SIGNAL_HANDLER_RUNTIME_OPERATION As UByte = 5

Const SIGNAL_HANDLER_MINIMAL_SAFE As String = _
    "|_Exit|abort|quick_exit|signal|"

' This is the POSIX.1-2017 set used by clang-tidy, plus quick_exit as retained
' by that implementation. Delimiters make every lookup an exact C symbol.
Const SIGNAL_HANDLER_POSIX_SAFE As String = _
    "|_Exit|_exit|abort|accept|access|aio_error|aio_return|aio_suspend|alarm|bind|" + _
    "cfgetispeed|cfgetospeed|cfsetispeed|cfsetospeed|chdir|chmod|chown|clock_gettime|" + _
    "close|connect|creat|dup|dup2|execl|execle|execv|execve|faccessat|fchdir|fchmod|" + _
    "fchmodat|fchown|fchownat|fcntl|fdatasync|fexecve|ffs|fork|fstat|fstatat|fsync|" + _
    "ftruncate|futimens|getegid|geteuid|getgid|getgroups|getpeername|getpgrp|getpid|" + _
    "getppid|getsockname|getsockopt|getuid|htonl|htons|kill|link|linkat|listen|longjmp|" + _
    "lseek|lstat|memccpy|memchr|memcmp|memcpy|memmove|memset|mkdir|mkdirat|mkfifo|" + _
    "mkfifoat|mknod|mknodat|ntohl|ntohs|open|openat|pause|pipe|poll|posix_trace_event|" + _
    "pselect|pthread_kill|pthread_self|pthread_sigmask|quick_exit|raise|read|readlink|" + _
    "readlinkat|recv|recvfrom|recvmsg|rename|renameat|rmdir|select|sem_post|send|" + _
    "sendmsg|sendto|setgid|setpgid|setsid|setsockopt|setuid|shutdown|sigaction|" + _
    "sigaddset|sigdelset|sigemptyset|sigfillset|sigismember|siglongjmp|signal|sigpause|" + _
    "sigpending|sigprocmask|sigqueue|sigset|sigsuspend|sleep|sockatmark|socket|" + _
    "socketpair|stat|stpcpy|stpncpy|strcat|strchr|strcmp|strcpy|strcspn|strlen|strncat|" + _
    "strncmp|strncpy|strnlen|strpbrk|strrchr|strspn|strstr|strtok_r|symlink|symlinkat|" + _
    "tcdrain|tcflow|tcflush|tcgetattr|tcgetpgrp|tcsendbreak|tcsetattr|tcsetpgrp|time|" + _
    "timer_getoverrun|timer_gettime|timer_settime|times|umask|uname|unlink|unlinkat|" + _
    "utime|utimensat|utimes|wait|waitpid|wcpcpy|wcpncpy|wcscat|wcschr|wcscmp|wcscpy|" + _
    "wcscspn|wcslen|wcsncat|wcsncmp|wcsncpy|wcsnlen|wcspbrk|wcsrchr|wcsspn|wcsstr|" + _
    "wcstok|wmemchr|wmemcmp|wmemcpy|wmemmove|wmemset|write|"


Type SignalHandlerFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    Kind As UByte
    AliasText As String
End Type

' -------------------------------------------------------------------------
' Configuration and exact external contracts
' -------------------------------------------------------------------------

Function ConfigureSignalHandlerAsyncSafeFunctionSet(ByRef ValueText As String) As Integer
    Select Case LCase(Trim(ValueText))
    Case "minimal"
        Options.SignalHandlerSafeSet = "minimal"
    Case "posix"
        Options.SignalHandlerSafeSet = "POSIX"
    Case Else
        Return 0
    End Select
    Return -1
End Function

Private Function SignalHandlerCanonical(ByVal SymbolId As LongInt) As LongInt
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt CanonicalId = ContractSymbols(SymbolId).CanonicalId
    If CanonicalId < 1 OrElse CanonicalId > UBound(ContractSymbols) Then Return 0
    Return CanonicalId
End Function

Private Function SignalHandlerTargetSupportsPosix() As Integer
    Dim As String TargetText = LCase(ContractTargetText)
    If TargetText = "android" OrElse Left(TargetText, 8) = "android-" Then Return -1
    If TargetText = "cygwin" OrElse Left(TargetText, 7) = "cygwin-" Then Return -1
    If TargetText = "freebsd" OrElse Left(TargetText, 8) = "freebsd-" Then Return -1
    If TargetText = "haiku" OrElse Left(TargetText, 6) = "haiku-" Then Return -1
    If TargetText = "linux" OrElse Left(TargetText, 6) = "linux-" Then Return -1
    Return 0
End Function

Private Function SignalHandlerExternalIsSafe(ByRef AliasText As String) As Integer
    Dim As String Needle = "|" + AliasText + "|"
    If InStr(SIGNAL_HANDLER_MINIMAL_SAFE, Needle) > 0 Then Return -1
    If Options.SignalHandlerSafeSet <> "POSIX" OrElse _
       SignalHandlerTargetSupportsPosix() = 0 Then Return 0
    Return (InStr(SIGNAL_HANDLER_POSIX_SAFE, Needle) > 0)
End Function

Private Function SignalHandlerArity(ByVal ProcedureId As LongInt, _
    ByVal Expected As LongInt) As Integer
    ProcedureId = SignalHandlerCanonical(ProcedureId)
    If ProcedureId = 0 OrElse Expected < 0 Then Return 0
    With ContractSymbols(ProcedureId)
        Return (.ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
            .ExplicitCount = Expected)
    End With
End Function

Private Function SignalHandlerCallbackSignature(ByVal ProcedureId As LongInt) As Integer
    ProcedureId = SignalHandlerCanonical(ProcedureId)
    If ProcedureId = 0 Then Return 0
    With ContractSymbols(ProcedureId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           .ProcedureKind <> "sub" OrElse .CallingConvention <> "cdecl" OrElse _
           .ExplicitCount <> 1 Then Return 0
    End With
    Dim As LongInt ParameterIndex = ContractParameterAt(ProcedureId, 0)
    If ParameterIndex < 0 OrElse ParameterIndex >= ContractParameterCount Then Return 0
    With ContractParameters(ParameterIndex)
        If .ModeText <> "byval" OrElse .OptionalFlag <> 0 OrElse _
           .DescriptorRank <> 0 Then Return 0
        Dim As LongInt ParameterId = SignalHandlerCanonical(.SymbolId)
        If ParameterId = 0 Then ParameterId = .SymbolId
        If ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) Then Return 0
        ' T's parameter size describes its ABI slot, which is eight bytes
        ' on a 64-bit target even for Long. NT describes the declared C int.
        Return SemanticCallFormal(ProcedureId, 0, "int")
    End With
End Function

' -------------------------------------------------------------------------
' Accepted source calls and reporting locations
' -------------------------------------------------------------------------

Private Function SignalHandlerIndexBindings(BindingIds() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim BindingIds(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "signal source-binding budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "binding" AndAlso _
           Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt BindingId = Schema27Number(RowIndex, 4)
            If NodeId < 1 OrElse NodeId > UBound(BindingIds) OrElse _
               BindingId < 1 OrElse BindingId > Schema27Count("B") OrElse _
               BindingIds(NodeId) <> 0 Then
                FailureText = "signal source binding is repeated or invalid": Return 0
            End If
            BindingIds(NodeId) = BindingId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function SignalHandlerLocation(ByVal BindingId As LongInt, _
    ByRef PathText As String, ByRef LineNumber As LongInt, _
    ByRef ColumnNumber As LongInt, ByRef FailureText As String) As Integer
    PathText = "": LineNumber = 0: ColumnNumber = 0
    If BindingId < 1 OrElse BindingId > Schema27Count("B") Then
        FailureText = "signal reporting binding is unavailable": Return 0
    End If
    Dim As String BindingText = LTrim(Str(BindingId))
    Dim As LongInt LocationRow = Schema27Find("LOC", "binding", BindingText, "range")
    If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then
        FailureText = "signal call lacks a mapped source range": Return 0
    End If
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    If SourceRow = 0 OrElse FileRow = 0 Then
        FailureText = "signal call source identity is unavailable": Return 0
    End If
    PathText = Schema27Value(FileRow, 2)
    LineNumber = Schema27Number(LocationRow, 5)
    ColumnNumber = Schema27Number(LocationRow, 6) + 1
    If Len(PathText) = 0 OrElse LineNumber < 1 OrElse ColumnNumber < 1 Then
        FailureText = "signal call reporting range is invalid": Return 0
    End If
    Return -1
End Function

Private Function SignalHandlerRememberFinding(ByRef RootPath As String, ByVal CallId As LongInt, _
    ByVal Kind As UByte, ByRef AliasText As String, BindingIds() As LongInt, _
    Reported() As UByte, Findings() As SignalHandlerFinding, _
    ByRef FindingCount As LongInt, ByRef FailureText As String) As Integer
    If CallId < 1 OrElse CallId > UBound(Reported) OrElse _
       CallId > UBound(BindingIds) Then
        FailureText = "signal finding identity is invalid": Return 0
    End If
    If Reported(CallId) Then Return -1
    If FindingCount > UBound(Findings) Then
        FailureText = "signal finding capacity exceeded": Return 0
    End If
    If BindingIds(CallId) > 0 Then
        If SignalHandlerLocation(BindingIds(CallId), Findings(FindingCount).Path, _
           Findings(FindingCount).LineNumber, Findings(FindingCount).ColumnNumber, _
           FailureText) = 0 Then Return 0
    Else
        Dim As FormalSpanFinding Site
        If CallApiCallSite(RootPath, CallId, BindingIds(), Site, FailureText) <> -1 Then
            If Len(FailureText) = 0 Then FailureText = "signal macro call site is unavailable"
            Return 0
        End If
        Findings(FindingCount).Path = Site.Path
        Findings(FindingCount).LineNumber = Site.LineNumber
        Findings(FindingCount).ColumnNumber = Site.ColumnNumber
    End If
    Findings(FindingCount).Kind = Kind
    Findings(FindingCount).AliasText = AliasText
    FindingCount += 1: Reported(CallId) = 1
    Return -1
End Function

' -------------------------------------------------------------------------
' Registration and transitive body analysis
' -------------------------------------------------------------------------

Private Function SignalHandlerRegistration(ByRef Calls As SemanticCallIndex, _
    ByVal Slot As LongInt, ByRef HandlerId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    HandlerId = 0
    Dim As String AliasText = SemanticCallExternalAlias(Calls, Slot, _
        WorkLeft, FailureText)
    If Len(FailureText) Then Return 0
    If AliasText <> "signal" Then Return -1
    Dim As LongInt ProcedureId = Schema27Number(Calls.Nodes(Slot).RowIndex, 9)
    If SignalHandlerArity(ProcedureId, 2) = 0 Then Return -1
    Dim As LongInt ArgumentSlot
    Dim As SemanticExpressionFact ArgumentFact
    If SemanticCallArgument(Calls, Slot, 1, ArgumentSlot, ArgumentFact, _
       WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt CandidateId = SignalHandlerCanonical(ArgumentFact.SymbolId)
    If CandidateId = 0 OrElse _
       ContractSymbols(CandidateId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then _
        Return -1
    HandlerId = CandidateId
    Return -1
End Function

Private Function SignalHandlerBuildCalls(ByRef Calls As SemanticCallIndex, _
    BindingIds() As LongInt, FirstCalls() As LongInt, NextCalls() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim FirstCalls(0 To UBound(ContractSymbols))
    ReDim NextCalls(0 To Calls.NodeCount)
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "signal call graph budget exceeded": Return 0
        Dim As LongInt NodeId = Schema27Number(Calls.Nodes(Slot).RowIndex, 1)
        If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
            FailureText = "signal call identity is unavailable": Return 0
        End If
        Dim As String CallKind = ContractNodes(NodeId).CallKind
        If CallKind <> "direct" AndAlso CallKind <> "indirect" AndAlso _
           CallKind <> "virtual" AndAlso CallKind <> "runtime" Then Continue For
        If BindingIds(NodeId) = 0 AndAlso Schema27Find("K", "node", _
           LTrim(Str(NodeId)), "source-call-macro-reference") = 0 Then
            ' An indirect source call has no selected-callee binding. Lowered
            ' runtime calls likewise belong to their native owning statement.
            ' Neither absence is evidence that the handler performs no work.
            If CallKind <> "indirect" AndAlso CallKind <> "runtime" Then Continue For
            If Schema27Find("OWN", "node", LTrim(Str(NodeId))) = 0 Then Continue For
        End If
        Dim As LongInt OwnerId = SignalHandlerCanonical(ContractNodes(NodeId).OwnerId)
        If OwnerId = 0 OrElse _
           ContractSymbols(OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then _
            Continue For
        NextCalls(Slot) = FirstCalls(OwnerId)
        FirstCalls(OwnerId) = Slot
    Next Slot
    Return -1
End Function

Private Function SignalHandlerAnalyze(ByRef RootPath As String, ByVal HandlerId As LongInt, _
    ByRef Calls As SemanticCallIndex, BindingIds() As LongInt, _
    FirstCalls() As LongInt, NextCalls() As LongInt, Reported() As UByte, _
    Findings() As SignalHandlerFinding, ByRef FindingCount As LongInt, _
    Seen() As UByte, Queue() As LongInt, RuntimeReported() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Seen(HandlerId) Then Return -1
    Dim As LongInt ReadIndex, WriteIndex = 1
    Queue(0) = HandlerId: Seen(HandlerId) = 1
    Do While ReadIndex < WriteIndex
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "signal handler traversal budget exceeded": Return 0
        Dim As LongInt OwnerId = Queue(ReadIndex): ReadIndex += 1
        If OwnerId < 1 OrElse OwnerId > UBound(Seen) Then
            FailureText = "signal handler procedure identity is invalid": Return 0
        End If
        Dim As LongInt Slot = FirstCalls(OwnerId)
        Do While Slot > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "signal handler edge budget exceeded": Return 0
            Dim As LongInt NodeId = Schema27Number(Calls.Nodes(Slot).RowIndex, 1)
            Dim As String CallKind = ContractNodes(NodeId).CallKind
            If CallKind = "direct" Then
                Dim As LongInt TargetId = SignalHandlerCanonical(ContractNodes(NodeId).SymbolId)
                If TargetId = 0 OrElse _
                   ContractSymbols(TargetId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
                    FailureText = "signal direct call target is unavailable": Return 0
                End If
                If ContractSymbols(TargetId).BodyStartLine > 0 Then
                    ' Mark at enqueue time: a diamond or repeated edge must not
                    ' consume another queue slot. The queue is bounded by symbols.
                    If Seen(TargetId) = 0 Then
                        If WriteIndex > UBound(Queue) Then
                            FailureText = "signal procedure queue capacity exceeded": Return 0
                        End If
                        Seen(TargetId) = 1
                        Queue(WriteIndex) = TargetId: WriteIndex += 1
                    End If
                Else
                    Dim As String AliasText = SemanticCallExternalAlias(Calls, Slot, _
                        WorkLeft, FailureText, -1)
                    If Len(FailureText) Then Return 0
                    If Len(AliasText) = 0 OrElse _
                       SignalHandlerExternalIsSafe(AliasText) = 0 Then
                        If SignalHandlerRememberFinding(RootPath, NodeId, _
                           SIGNAL_HANDLER_UNSAFE_EXTERNAL, AliasText, _
                           BindingIds(), Reported(), Findings(), FindingCount, _
                           FailureText) = 0 Then Return 0
                    End If
                End If
            ElseIf CallKind = "runtime" Then
                ' CLEAR is compiler-selected C memset, already recognized by
                ' the shared raw-memory contract. Other runtime entry points
                ' have no async-safety contract here. For example fb_StrAssign
                ' takes FB_STRLOCK even when assigning a fixed ZString.
                Dim As String AliasText = "memset"
                If MemoryRawOperation(NodeId) <> 1 OrElse _
                   SignalHandlerExternalIsSafe(AliasText) = 0 Then
                    Dim As LongInt OwnerRow = Schema27Find("OWN", "node", LTrim(Str(NodeId)))
                    Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
                    If StatementRow < 1 OrElse StatementRow > UBound(RuntimeReported) Then
                        FailureText = "signal runtime operation has no accepted source statement": Return 0
                    End If
                    If RuntimeReported(StatementRow) = 0 Then
                        Dim As String EmptyAlias
                        If SignalHandlerRememberFinding(RootPath, NodeId, _
                           SIGNAL_HANDLER_RUNTIME_OPERATION, EmptyAlias, BindingIds(), _
                           Reported(), Findings(), FindingCount, FailureText) = 0 Then Return 0
                        RuntimeReported(StatementRow) = 1
                    End If
                End If
            ElseIf CallKind = "indirect" OrElse CallKind = "virtual" Then
                Dim As String EmptyAlias
                If SignalHandlerRememberFinding(RootPath, NodeId, _
                   SIGNAL_HANDLER_UNVERIFIABLE_CALL, EmptyAlias, BindingIds(), _
                   Reported(), Findings(), FindingCount, FailureText) = 0 Then _
                    Return 0
            End If
            Slot = NextCalls(Slot)
        Loop
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Output order follows physical source identity, independently of which
' registration first reaches a shared body. Heap sorting stays in-place and
' bounds both comparisons and scratch storage for a large handler graph.
Private Function SignalHandlerFindingAfter(ByRef LeftValue As SignalHandlerFinding, _
    ByRef RightValue As SignalHandlerFinding) As Integer
    Dim As String LeftPath = LCase(LeftValue.Path), RightPath = LCase(RightValue.Path)
    If LeftPath <> RightPath Then Return (LeftPath > RightPath)
    If LeftValue.LineNumber <> RightValue.LineNumber Then _
        Return (LeftValue.LineNumber > RightValue.LineNumber)
    If LeftValue.ColumnNumber <> RightValue.ColumnNumber Then _
        Return (LeftValue.ColumnNumber > RightValue.ColumnNumber)
    If LeftValue.Kind <> RightValue.Kind Then Return (LeftValue.Kind > RightValue.Kind)
    Return (LeftValue.AliasText > RightValue.AliasText)
End Function

Private Function SignalHandlerSift(Findings() As SignalHandlerFinding, _
    ByVal RootSlot As LongInt, ByVal Count As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Do While RootSlot < Count \ 2
        If SemanticValueSpendWork(WorkLeft, "signal finding sort budget exceeded", FailureText) = 0 Then Return 0
        Dim As LongInt Child = RootSlot * 2 + 1
        If Child + 1 < Count Then
            If SignalHandlerFindingAfter(Findings(Child + 1), Findings(Child)) Then Child += 1
        End If
        If SignalHandlerFindingAfter(Findings(Child), Findings(RootSlot)) = 0 Then Exit Do
        Swap Findings(RootSlot), Findings(Child)
        RootSlot = Child
    Loop
    Return -1
End Function

Private Function SignalHandlerSort(Findings() As SignalHandlerFinding, _
    ByVal Count As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Count < 2 Then Return -1
    For RootSlot As LongInt = Count \ 2 - 1 To 0 Step -1
        If SignalHandlerSift(Findings(), RootSlot, Count, WorkLeft, FailureText) = 0 Then Return 0
    Next RootSlot
    For LastSlot As LongInt = Count - 1 To 1 Step -1
        Swap Findings(0), Findings(LastSlot)
        If SignalHandlerSift(Findings(), 0, LastSlot, WorkLeft, FailureText) = 0 Then Return 0
    Next LastSlot
    Return -1
End Function

Private Function SignalHandlerMessage(ByRef Finding As SignalHandlerFinding) As String
    Select Case Finding.Kind
    Case SIGNAL_HANDLER_UNVERIFIABLE_HANDLER
        Return "The callback registered with signal() has no accepted body, so its async-signal safety cannot be verified."
    Case SIGNAL_HANDLER_INVALID_HANDLER_ABI
        Return "The callback registered with signal() does not have the Cdecl Sub(ByVal C int) handler ABI."
    Case SIGNAL_HANDLER_UNVERIFIABLE_CALL
        Return "An indirect or virtual call is reachable from a registered signal handler; its target cannot be proved async-signal-safe."
    Case SIGNAL_HANDLER_RUNTIME_OPERATION
        Return "A compiler-selected FreeBASIC runtime call is reachable from a registered signal handler; async-signal safety is not established for this operation."
    Case Else
        If Len(Finding.AliasText) Then
            Return "External call `" + Finding.AliasText + "` is reachable from a registered signal handler but is not proved async-signal-safe for this target and policy."
        End If
        Return "An external call is reachable from a registered signal handler but its async-signal safety cannot be verified."
    End Select
End Function

' Atomic rule orchestration
' -------------------------------------------------------------------------

Sub RunSignalHandlerChecks(ByRef RootPath As String)
    Dim As String RuleId = SIGNAL_HANDLER_RULE_ID
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(RuleId, "sec") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub
    If Len(Options.SignalHandlerSafeSet) = 0 Then _
        Options.SignalHandlerSafeSet = "POSIX"
    If Options.SignalHandlerSafeSet <> "minimal" AndAlso _
       Options.SignalHandlerSafeSet <> "POSIX" Then
        RecordAnalysisFailure "fb-linter: invalid signal-handler safe-function set for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = SIGNAL_HANDLER_WORK_LIMIT
    Dim As String FailureText
    If SemanticVerifySourceInputs(WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt ModuleRow = Schema27First("M")
    Do While ModuleRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Do
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If ExpressionReceiptCapability(ModuleOrdinal, "symbol-identities") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "lowered-ast") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "procedure-linkage") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "selected-call-argument-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "source-call-bindings") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "source-call-macro-references") = 0 Then
            FailureText = "signal-handler semantic inputs are unavailable": Exit Do
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "signal-handler input budget exceeded"
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt BindingIds(), FirstCalls(), NextCalls()
    If SignalHandlerIndexBindings(BindingIds(), WorkLeft, FailureText) = 0 OrElse _
       SignalHandlerBuildCalls(Calls, BindingIds(), FirstCalls(), NextCalls(), _
       WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As SignalHandlerFinding Findings()
    Dim As UByte Reported(), RuntimeReported()
    ReDim Findings(0 To Calls.NodeCount)
    ReDim Reported(0 To UBound(ContractNodes))
    ReDim RuntimeReported(0 To Schema27RowCount)
    Dim As LongInt FindingCount
    ' All registered handlers share one traversal. Findings are keyed by source
    ' call identity, so revisiting a completed reachable body adds no evidence.
    Dim As UByte Seen()
    Dim As LongInt Queue()
    ReDim Seen(0 To UBound(ContractSymbols))
    ReDim Queue(0 To UBound(ContractSymbols))
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "signal registration budget exceeded": Exit For
        Dim As LongInt NodeId = Schema27Number(Calls.Nodes(Slot).RowIndex, 1)
        If NodeId < 1 OrElse NodeId > UBound(BindingIds) Then Continue For
        If BindingIds(NodeId) = 0 AndAlso Schema27Find("K", "node", _
           LTrim(Str(NodeId)), "source-call-macro-reference") = 0 Then Continue For
        Dim As LongInt HandlerId
        If SignalHandlerRegistration(Calls, Slot, HandlerId, WorkLeft, _
           FailureText) = 0 Then Exit For
        If HandlerId = 0 Then Continue For
        If ContractSymbols(HandlerId).BodyStartLine < 1 Then
            Dim As String EmptyAlias
            If SignalHandlerRememberFinding(RootPath, NodeId, _
               SIGNAL_HANDLER_UNVERIFIABLE_HANDLER, EmptyAlias, BindingIds(), _
               Reported(), Findings(), FindingCount, FailureText) = 0 Then Exit For
        ElseIf SignalHandlerCallbackSignature(HandlerId) = 0 Then
            Dim As String EmptyAlias
            If SignalHandlerRememberFinding(RootPath, NodeId, _
               SIGNAL_HANDLER_INVALID_HANDLER_ABI, EmptyAlias, BindingIds(), _
               Reported(), Findings(), FindingCount, FailureText) = 0 Then Exit For
        ElseIf SignalHandlerAnalyze(RootPath, HandlerId, Calls, BindingIds(), FirstCalls(), _
           NextCalls(), Reported(), Findings(), FindingCount, Seen(), Queue(), RuntimeReported(), WorkLeft, _
           FailureText) = 0 Then Exit For
        End If
    Next Slot
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    If SignalHandlerSort(Findings(), FindingCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    If FindingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To FindingCount - 1
            Dim As String MessageText = SignalHandlerMessage(Findings(Slot))
            If PlanFindingPublication(Findings(Slot).Path, _
               Findings(Slot).LineNumber, Findings(Slot).ColumnNumber, RuleId, _
               MessageText) = 0 Then Exit For
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: signal-handler finding publication failed for " + RootPath
            Exit Sub
        End If
    End If
    ConstantInitializeReporting
    Dim As String CategoryText = "sec"
    For Slot As LongInt = 0 To FindingCount - 1
        Dim As String MessageText = SignalHandlerMessage(Findings(Slot))
        ConstantReportAt Findings(Slot).Path, Findings(Slot).LineNumber, _
            Findings(Slot).ColumnNumber, RuleId, MessageText, CategoryText, _
            SEVERITY_WARNING
    Next Slot
End Sub

#EndIf
' end of fb_linter_signal_handler.bi
