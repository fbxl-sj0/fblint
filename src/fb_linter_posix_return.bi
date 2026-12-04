' Project: fb-linter POSIX result contracts
' File: fb_linter_posix_return.bi
' Purpose: Diagnose impossible negative-result tests of native status APIs.
' Responsibilities: Selected C identities, original comparisons and atomic sites.
' This file intentionally does NOT infer wrappers, follow stored results or edit code.
#Ifndef FB_LINTER_POSIX_RETURN_BI
#Define FB_LINTER_POSIX_RETURN_BI

Const POSIX_RETURN_WORK_LIMIT As LongInt = 32000000
Const POSIX_RETURN_SITE_LIMIT As Integer = 4096

' -------------------------------------------------------------------------
' Native API contracts
' -------------------------------------------------------------------------

' The upstream prefix matcher includes pthread_barrier_wait, whose successful
' serial-thread result can be negative, and pthread_equal, whose nonzero result
' has no specified sign. Keep an explicit errno/nonnegative contract inventory.
' Unknown vendor extensions do not inherit a contract from their spelling.
' Signature letters describe C ABI values, not FreeBASIC source type names:
' p address, f callback, i/u C int, s size_t, n signed offset, t pthread_t.
Private Function PosixReturnSignature(ByRef AliasText As String) As String
    Select Case AliasText
    Case "posix_fadvise", "posix_fadvise64": Return "inni"
    Case "posix_fallocate", "posix_fallocate64": Return "inn"
    Case "posix_memalign": Return "pss"
    Case "posix_madvise": Return "psi"
    Case "posix_spawn", "posix_spawnp": Return "pppppp"
    Case "posix_spawn_file_actions_init", "posix_spawn_file_actions_destroy", _
         "posix_spawnattr_init", "posix_spawnattr_destroy": Return "p"
    Case "posix_spawn_file_actions_addclose": Return "pi"
    Case "posix_spawn_file_actions_adddup2": Return "pii"
    Case "posix_spawn_file_actions_addopen": Return "pipiu"
    Case "posix_spawnattr_getflags", "posix_spawnattr_getpgroup", _
         "posix_spawnattr_getschedparam", "posix_spawnattr_setschedparam", _
         "posix_spawnattr_getschedpolicy", "posix_spawnattr_getsigdefault", _
         "posix_spawnattr_setsigdefault", "posix_spawnattr_getsigmask", _
         "posix_spawnattr_setsigmask": Return "pp"
    Case "posix_spawnattr_setflags": Return "ph"
    Case "posix_spawnattr_setpgroup", "posix_spawnattr_setschedpolicy": Return "pi"
    Case "pthread_create": Return "ppfp"
    Case "pthread_join": Return "tp"
    Case "pthread_detach", "pthread_cancel": Return "t"
    Case "pthread_attr_init", "pthread_attr_destroy", "pthread_mutex_destroy", _
         "pthread_mutex_lock", "pthread_mutex_trylock", "pthread_mutex_unlock", _
         "pthread_mutex_consistent", "pthread_mutexattr_init", "pthread_mutexattr_destroy", _
         "pthread_rwlock_destroy", "pthread_rwlock_rdlock", "pthread_rwlock_tryrdlock", _
         "pthread_rwlock_wrlock", "pthread_rwlock_trywrlock", "pthread_rwlock_unlock", _
         "pthread_rwlockattr_init", "pthread_rwlockattr_destroy", "pthread_cond_destroy", _
         "pthread_cond_signal", "pthread_cond_broadcast", "pthread_condattr_init", _
         "pthread_condattr_destroy", "pthread_spin_destroy", "pthread_spin_lock", _
         "pthread_spin_trylock", "pthread_spin_unlock", "pthread_barrier_destroy", _
         "pthread_barrierattr_init", "pthread_barrierattr_destroy": Return "p"
    Case "pthread_attr_getdetachstate", "pthread_attr_getguardsize", _
         "pthread_attr_getschedparam", "pthread_attr_setschedparam", _
         "pthread_attr_getschedpolicy", "pthread_attr_getinheritsched", _
         "pthread_attr_getscope", "pthread_attr_getstackaddr", "pthread_attr_setstackaddr", _
         "pthread_attr_getstacksize", "pthread_mutex_init", "pthread_mutex_timedlock", _
         "pthread_mutex_getprioceiling", "pthread_mutexattr_getpshared", _
         "pthread_mutexattr_gettype", "pthread_mutexattr_getprotocol", _
         "pthread_mutexattr_getprioceiling", "pthread_mutexattr_getrobust", _
         "pthread_rwlock_init", "pthread_rwlock_timedrdlock", "pthread_rwlock_timedwrlock", _
         "pthread_rwlockattr_getpshared", "pthread_cond_init", "pthread_cond_wait", _
         "pthread_condattr_getpshared", "pthread_condattr_getclock", _
         "pthread_barrierattr_getpshared": Return "pp"
    Case "pthread_attr_setdetachstate", "pthread_attr_setschedpolicy", _
         "pthread_attr_setinheritsched", "pthread_attr_setscope", _
         "pthread_mutexattr_setpshared", "pthread_mutexattr_settype", _
         "pthread_mutexattr_setprotocol", "pthread_mutexattr_setprioceiling", _
         "pthread_mutexattr_setrobust", "pthread_rwlockattr_setpshared", _
         "pthread_condattr_setpshared", "pthread_condattr_setclock", _
         "pthread_spin_init", "pthread_barrierattr_setpshared": Return "pi"
    Case "pthread_attr_setguardsize", "pthread_attr_setstacksize": Return "ps"
    Case "pthread_attr_getstack", "pthread_cond_timedwait": Return "ppp"
    Case "pthread_attr_setstack": Return "pps"
    Case "pthread_setschedparam": Return "tip"
    Case "pthread_getschedparam": Return "tpp"
    Case "pthread_setschedprio", "pthread_kill": Return "ti"
    Case "pthread_setconcurrency": Return "i"
    Case "pthread_once", "pthread_key_create": Return "pf"
    Case "pthread_setcancelstate", "pthread_setcanceltype": Return "ip"
    Case "pthread_mutex_setprioceiling": Return "pip"
    Case "pthread_barrier_init": Return "ppu"
    Case "pthread_key_delete": Return "k"
    Case "pthread_setspecific": Return "kp"
    Case "pthread_getcpuclockid": Return "tp"
    Case "pthread_atfork": Return "fff"
    Case "pthread_sigmask": Return "ipp"
    End Select
    Return "?"
End Function

Private Function PosixReturnFormal(ByVal ProcedureId As LongInt, ByVal Ordinal As Integer, _
    ByVal Code As String, ByRef Target As String, ByVal PointerBytes As LongInt) As Integer
    Dim As LongInt Formal = Schema27Find("G", LTrim(Str(ProcedureId)), LTrim(Str(Ordinal)))
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", Schema27Value(Formal, 2), "value")
    If Formal = 0 OrElse TypeRow = 0 Then Return 0
    Dim As String Mode = Schema27Value(Formal, 4), Primitive = Schema27Value(TypeRow, 4)
    Dim As LongInt Depth = Schema27Number(TypeRow, 6), Subtype = Schema27Number(TypeRow, 5)
    Dim As LongInt Bytes = Schema27Number(TypeRow, 9)
    If Mode <> "byval" AndAlso Mode <> "byref" Then Return 0
    If Mode = "byref" Then Depth += 1
    Select Case Code
    Case "p": Return (Depth > 0)
    Case "f": Return (Mode = "byval" AndAlso Depth = 1 AndAlso Primitive = "function" AndAlso Bytes = PointerBytes)
    Case "t"
        If Target = "linux" Then Code = "s"
        If Target = "android" OrElse Target = "solaris" Then Code = "n"
        If Code = "t" Then Return (Mode = "byval" AndAlso Depth = 1)
        If Target = "solaris" Then Code = "u"
    Case "k"
        If Target = "darwin" Then Code = "s" Else Code = "u"
    End Select
    If Depth <> 0 OrElse Subtype <> 0 OrElse Mode <> "byval" Then Return 0
    Select Case Code
    Case "i": Return (Bytes = 4 AndAlso Schema20Choice(Primitive, "|long|integer|"))
    Case "u": Return (Bytes = 4 AndAlso Schema20Choice(Primitive, "|ulong|uinteger|"))
    Case "h": Return (Bytes = 2 AndAlso Primitive = "short")
    Case "s": Return (Bytes = PointerBytes AndAlso Schema20Choice(Primitive, "|ulong|uinteger|ulongint|"))
    Case "n": Return ((Bytes = 4 OrElse Bytes = 8) AndAlso Schema20Choice(Primitive, "|long|integer|longint|"))
    End Select
    Return 0
End Function

Private Function PosixReturnCall(ByRef InputFact As SemanticExpressionFact, ByRef Calls As SemanticCallIndex, _
    CallSlots() As LongInt, ByRef AliasText As String, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    AliasText = ""
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionUngroup(InputFact, Fact, WorkLeft) = 0 Then FailureText = "POSIX result grouping is incomplete": Return 0
    If Fact.ClassId <> 9 OrElse Fact.OperatorRow > 0 OrElse Fact.SymbolId < 1 Then Return -1
    Dim As LongInt Slot = CallSlots(Fact.RowIndex)
    If Slot = 0 Then Return -1
    Dim As String DeclaredAlias = Schema27Value(Schema27Find("T", LTrim(Str(Fact.SymbolId))), 15)
    If PosixReturnSignature(DeclaredAlias) <> "?" Then
        ' Capability availability alone does not establish a particular
        ' procedure's linkage or a particular application's selected kind.
        ' Missing receipts must refuse, rather than erase every warning.
        If Schema27Find("K", "symbol", LTrim(Str(Fact.SymbolId)), "procedure-linkage") = 0 OrElse _
           Schema27Find("K", "node", Schema27Value(Calls.Nodes(Slot).RowIndex, 1), "call-kind") = 0 Then
            FailureText = "POSIX result selected call identity is incomplete": Return 0
        End If
    End If
    Dim As String SelectedAlias = SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText)
    If Len(FailureText) Then Return 0
    Dim As String Signature = PosixReturnSignature(SelectedAlias)
    If Signature = "?" Then Return -1
    Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(Fact.ModuleOrdinal)))
    Dim As String Target = Schema27Value(TargetRow, 2)
    Dim As Integer Separator = InStr(Target, "-")
    If Separator Then Target = Left(Target, Separator - 1)
    If Schema20Choice(Target, "|linux|android|darwin|freebsd|netbsd|openbsd|dragonfly|haiku|solaris|") = 0 Then Return -1
    If Right(SelectedAlias, 2) = "64" AndAlso Target <> "linux" Then Return -1
    Dim As LongInt ProcedureRow = Schema27Find("F", LTrim(Str(Fact.SymbolId)))
    Dim As LongInt ReturnType = Schema27Find("NT", "symbol", LTrim(Str(Fact.SymbolId)), "value")
    If Fact.PointerDepth <> 0 OrElse Fact.SubtypeId <> 0 OrElse Fact.StorageBytes <> 4 OrElse _
       Schema20Choice(Fact.Primitive, "|long|integer|") = 0 OrElse _
       Schema27Number(ReturnType, 9) <> 4 OrElse Schema27Number(ReturnType, 6) <> 0 OrElse _
       Schema27Number(ReturnType, 5) <> 0 OrElse Schema20Choice(Schema27Value(ReturnType, 4), "|long|integer|") = 0 OrElse _
       Schema27Number(ProcedureRow, 4) <> Len(Signature) Then Return -1
    For Ordinal As Integer = 0 To Len(Signature) - 1
        If PosixReturnFormal(Fact.SymbolId, Ordinal, Mid(Signature, Ordinal + 1, 1), Target, Schema27Number(TargetRow, 6)) = 0 Then Return -1
    Next Ordinal
    If Calls.Nodes(Slot).SourceAmbiguous Then FailureText = "POSIX result call source is ambiguous": Return 0
    AliasText = SelectedAlias
    Return -1
End Function

' Only literal zero and written unary-negative integer literals mirror the
' original check. A stored result, named constant, folded calculation or
' explicit result conversion is not silently widened into this predicate.
Private Function PosixReturnLiteral(ByRef InputFact As SemanticExpressionFact, _
    ByRef Kind As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Kind = 0
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionUngroup(InputFact, Fact, WorkLeft) = 0 Then FailureText = "POSIX result literal grouping is incomplete": Return 0
    If Fact.PointerDepth <> 0 OrElse Fact.SubtypeId <> 0 OrElse _
       Schema20Choice(Fact.Primitive, "|byte|ubyte|short|ushort|long|ulong|integer|uinteger|longint|ulongint|") = 0 Then Return -1
    If Fact.ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONST AndAlso Fact.ValueRow = 0 Then
        FailureText = "POSIX result constant value is incomplete": Return 0
    End If
    Dim As SemanticNumericLiteral Literal
    ' Numeric operands can be same-value parser snapshots of the written
    ' literal. The shared query follows only value/type-preserving origins;
    ' it stops at a calculation or named-constant reference.
    If SemanticExpressionFindLiteral(Fact, Literal, WorkLeft) AndAlso Literal.Kind = "integer" AndAlso Fact.ValueText = "0" Then Kind = 1: Return -1
    If Fact.OperatorRow = 0 OrElse Schema27Value(Fact.OperatorRow, 2) <> "unary" OrElse _
       Schema27Value(Fact.OperatorRow, 3) <> "negate" OrElse Fact.ValueKind <> "signed" OrElse Left(Fact.ValueText, 1) <> "-" Then Return -1
    Dim As SemanticExpressionFact Operand
    If SemanticExpressionRead(Schema27Number(Fact.OperatorRow, 4), Operand) = 0 Then FailureText = "POSIX negative literal operand is incomplete": Return 0
    If Operand.ValueRow = 0 Then FailureText = "POSIX negative literal value is incomplete": Return 0
    If SemanticExpressionFindLiteral(Operand, Literal, WorkLeft) AndAlso Literal.Kind = "integer" Then Kind = 2
    If WorkLeft < 0 Then FailureText = "POSIX result literal budget exceeded": Return 0
    Return -1
End Function

' -------------------------------------------------------------------------
' Original expression selection and atomic publication
' -------------------------------------------------------------------------

Sub RunPosixReturnChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-API-031", "api") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then RecordAnalysisFailure "fb-linter: POSIX return requires native ownership for " + RootPath: Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 3) = {"parsed-expression-origins", "parsed-macro-expressions", "parsed-numeric-literals", "procedure-linkage"}
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then RecordAnalysisFailure "fb-linter: POSIX return requires " + Required(Slot) + " for " + RootPath: Exit Sub
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = POSIX_RETURN_WORK_LIMIT, ByteCount
    Dim As String FailureText
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim CallSlots() As LongInt
    ReDim CallSlots(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "POSIX return call index budget exceeded", FailureText) = 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2)), ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            If Schema27Number(NodeRow, 4) = 9 AndAlso Schema27Number(ExpressionRow, 8) = 9 AndAlso _
               Schema27Value(NodeRow, 9) = Schema27Value(ExpressionRow, 13) AndAlso Schema27Value(NodeRow, 8) = Schema27Value(ExpressionRow, 12) Then
                CallSlots(ExpressionRow) = Calls.RowToNode(NodeRow)
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As String Bytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As PrivateUseFinding Pending()
    ReDim Pending(0 To 31)
    If Len(FailureText) = 0 AndAlso DeniedVerifySources(Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        If SemanticValueSpendWork(WorkLeft, "POSIX return expression budget exceeded", FailureText) = 0 Then Exit Do
        Dim As String Code = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 2) = "binary" AndAlso Schema20Choice(Code, "|equal|not-equal|less-than|greater-than|less-or-equal|greater-or-equal|") Then
            Dim As SemanticExpressionFact Fact
            Dim As SemanticExpressionOperation Operation
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 OrElse SemanticExpressionGetOperation(Fact, Operation) = 0 Then
                FailureText = "POSIX return original operands are incomplete": Exit Do
            End If
            If Fact.ClassId = 3 AndAlso Schema27Value(Fact.RowIndex, 11) = "builtin" Then
                Dim As String LeftAlias, RightAlias, AliasText
                Dim As Integer LiteralKind, Reversed, MatchValue
                If PosixReturnCall(Operation.OriginalLeft, Calls, CallSlots(), LeftAlias, WorkLeft, FailureText) = 0 OrElse _
                   PosixReturnCall(Operation.OriginalRight, Calls, CallSlots(), RightAlias, WorkLeft, FailureText) = 0 Then Exit Do
                If Len(LeftAlias) Then
                    AliasText = LeftAlias
                    If PosixReturnLiteral(Operation.OriginalRight, LiteralKind, WorkLeft, FailureText) = 0 Then Exit Do
                ElseIf Len(RightAlias) Then
                    AliasText = RightAlias: Reversed = -1
                    If PosixReturnLiteral(Operation.OriginalLeft, LiteralKind, WorkLeft, FailureText) = 0 Then Exit Do
                End If
                If Reversed Then
                    Select Case Code
                    Case "less-than": Code = "greater-than"
                    Case "greater-than": Code = "less-than"
                    Case "less-or-equal": Code = "greater-or-equal"
                    Case "greater-or-equal": Code = "less-or-equal"
                    End Select
                End If
                If LiteralKind = 1 Then MatchValue = (Code = "less-than" OrElse Code = "greater-or-equal")
                If LiteralKind = 2 Then MatchValue = Schema20Choice(Code, "|equal|not-equal|less-than|less-or-equal|")
                If MatchValue Then
                    Dim As SemanticExpressionOrigin Origin
                    If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 Then FailureText = "POSIX comparison origin is incomplete": Exit Do
                    Dim As FormalSpanFinding Site
                    Dim As String AnchorText
                    If Origin.Generated = 0 Then
                        Dim As String Expected = OperatorSpacingWritten(Operation.OperatorText)
                        If OperatorSpacingToken(Origin, Expected, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    Else
                        If UnusedRoundingLocation(Origin.LocationRow, Site, AnchorText, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    End If
                    If PendingCount >= POSIX_RETURN_SITE_LIMIT Then FailureText = "POSIX result finding limit exceeded": Exit Do
                    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                    With Pending(PendingCount)
                        .Site.Path = Origin.Path: .Site.LineNumber = CInt(Origin.LineNumber): .Site.ColumnNumber = CInt(Origin.ColumnNumber)
                        .RuleId = "FBL-API-031"
                        .MessageText = "The selected native " + AliasText + " returns a nonnegative status. This comparison is always " + _
                            IIf(Code = "not-equal" OrElse (LiteralKind = 1 AndAlso Code = "greater-or-equal"), "true", "false") + _
                            ". Test zero for success or a positive error code for failure; no automatic rewrite."
                    End With
                    PendingCount += 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: POSIX return publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "api"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_posix_return.bi
