' Project: fb-linter native security API policies
' File: fb_linter_native_security_calls.bi
' Purpose: Review actual command processors and unsafe C buffer/process/thread APIs.
' Responsibilities: C ABI identity, value proofs and atomic physical findings.
' This file intentionally does NOT infer taint, inspect wrappers or rewrite calls.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NATIVE_SECURITY_CALLS_BI
#Define FB_LINTER_NATIVE_SECURITY_CALLS_BI
#Include Once "fb_linter_semantic_native_calls.bi"
#Include Once "fb_linter_semantic_string_values.bi"
#Include Once "fb_linter_native_buffer_calls.bi"
#Include Once "fb_linter_native_thread_calls.bi"
#Include Once "fb_linter_native_random_calls.bi"

Function NativeSafetyRuleGroup(ByRef RuleText As String) As String
    If Left(RuleText, 11) = "FBL-THREAD-" Then Return "thread"
    If Left(RuleText, 8) = "FBL-NUM-" Then Return "num"
    Return "sec"
End Function

Function NativeSecuritySignature(ByVal ProcedureId As LongInt, ByVal AliasText As String, _
    ByRef RuleText As String) As Integer
    RuleText = ""
    If AliasText = "pthread_kill" OrElse AliasText = "pthread_setcanceltype" Then _
        Return NativeThreadSignature(ProcedureId, AliasText, RuleText)
    If AliasText = "rand" Then Return NativeRandomSignature(ProcedureId, AliasText, RuleText)
    Dim As String SignatureText, ResultKind = "int"
    Select Case AliasText
    Case "system": SignatureText = "c": RuleText = "FBL-SEC-009"
    Case "_wsystem": SignatureText = "w": RuleText = "FBL-SEC-009"
    Case "popen", "_popen": SignatureText = "cc": ResultKind = "ptr": RuleText = "FBL-SEC-009"
    Case "_wpopen": SignatureText = "ww": ResultKind = "ptr": RuleText = "FBL-SEC-009"
    Case "bcmp": SignatureText = "pps": RuleText = "FBL-SEC-013"
    Case "bcopy": SignatureText = "pps": ResultKind = "void": RuleText = "FBL-SEC-013"
    Case "bzero": SignatureText = "ps": ResultKind = "void": RuleText = "FBL-SEC-013"
    Case "gets": SignatureText = "c": ResultKind = "ptr": RuleText = "FBL-SEC-011"
    Case "strcpy", "strcat": SignatureText = "cc": ResultKind = "ptr": RuleText = "FBL-SEC-012"
    Case "__strcpy_chk", "__strcat_chk": SignatureText = "ccs": ResultKind = "ptr": RuleText = "FBL-SEC-012"
    Case "mktemp", "_mktemp", "tmpnam": SignatureText = "c": ResultKind = "ptr": RuleText = "FBL-SEC-019"
    Case "_wmktemp", "_wtmpnam": SignatureText = "w": ResultKind = "ptr": RuleText = "FBL-SEC-019"
    Case "tempnam", "_tempnam": SignatureText = "cc": ResultKind = "ptr": RuleText = "FBL-SEC-019"
    Case "_wtempnam": SignatureText = "ww": ResultKind = "ptr": RuleText = "FBL-SEC-019"
    Case "_mktemp_s", "tmpnam_s": SignatureText = "cs": RuleText = "FBL-SEC-019"
    Case "_wmktemp_s", "_wtmpnam_s": SignatureText = "ws": RuleText = "FBL-SEC-019"
    Case "getpw": SignatureText = "mc": RuleText = "FBL-SEC-020"
    Case "vfork": SignatureText = "": RuleText = "FBL-SEC-021"
    Case "mkstemp": SignatureText = "c": RuleText = "FBL-SEC-022"
    Case "mkdtemp": SignatureText = "c": ResultKind = "ptr": RuleText = "FBL-SEC-022"
    Case "mkstemps": SignatureText = "ci": RuleText = "FBL-SEC-022"
    Case Else: Return 0
    End Select
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText), TypeRow = Schema27Find("NT", "symbol", ProcedureText, "value")
    If Schema27Number(ProcedureRow, 4) <> Len(SignatureText) Then Return 0
    If ResultKind = "void" Then
        If Schema27Value(ProcedureRow, 2) <> "sub" Then Return 0
    Else
        If Schema27Value(ProcedureRow, 2) <> "function" Then Return 0
        If ResultKind = "ptr" Then
            If Schema27Number(TypeRow, 6) <> 1 Then Return 0
        ElseIf Schema27Number(TypeRow, 6) <> 0 OrElse Schema27Number(TypeRow, 5) <> 0 OrElse _
            Schema27Number(TypeRow, 9) <> 4 OrElse _
            Schema20Choice(Schema27Value(TypeRow, 4), "|long|integer|") = 0 Then
            Return 0
        End If
    End If
    For Ordinal As Integer = 0 To Len(SignatureText) - 1
        Dim As String KindText
        Select Case Mid(SignatureText, Ordinal + 1, 1)
        Case "c": KindText = "char"
        Case "w": KindText = "wide"
        Case "p": KindText = "ptr"
        Case "s": KindText = "size"
        Case "m": KindText = "mode"
        Case "i": KindText = "int"
        End Select
        If SemanticCallFormal(ProcedureId, Ordinal, KindText) = 0 Then Return 0
    Next Ordinal
    Return -1
End Function

Function NativeSecurityPolicyAlias(ByVal ModuleOrdinal As LongInt, ByRef AliasText As String) As String
    ' The GCC backend emits these names as C builtins with the corresponding
    ' library contracts. Other backends emit ordinary external symbols instead.
    ' Only documented equivalents are accepted; an arbitrary __builtin_ prefix
    ' does not establish a library identity or bypass the selected ABI checks.
    If Schema27Value(Schema27Find("Q", LTrim(Str(ModuleOrdinal))), 5) <> "gcc" Then Return AliasText
    Select Case AliasText
    Case "__builtin_strcpy": Return "strcpy"
    Case "__builtin_strcat": Return "strcat"
    Case "__builtin___strcpy_chk": Return "__strcpy_chk"
    Case "__builtin___strcat_chk": Return "__strcat_chk"
    Case "__builtin_bcmp": Return "bcmp"
    Case "__builtin_bcopy": Return "bcopy"
    Case "__builtin_bzero": Return "bzero"
    End Select
    Return AliasText
End Function

Function NativeSecurityRuntimeAlias(ByRef Snapshot As SemanticCallIndex, ByVal Slot As LongInt) As String
    If SemanticCallIndexLive(Snapshot) = 0 OrElse Slot < 1 OrElse Slot > Snapshot.NodeCount Then Return ""
    Dim As LongInt RowIndex = Snapshot.Nodes(Slot).RowIndex
    Dim As String SymbolText = Schema27Value(RowIndex, 9), AliasText
    Dim As LongInt SymbolRow = Schema27Find("T", SymbolText), ProcedureRow = Schema27Find("F", SymbolText)
    If Schema27Number(RowIndex, 4) <> 9 OrElse Snapshot.Nodes(Slot).LeftSlot <> 0 OrElse _
       Schema27Property(Schema27Value(RowIndex, 1), "call-kind") <> "runtime" OrElse _
       Schema27Value(SymbolRow, 18) <> "runtime" OrElse Schema27Value(SymbolRow, 3) <> "procedure" OrElse _
       Schema27Value(ProcedureRow, 2) <> "function" OrElse Schema27Number(ProcedureRow, 6) <> 0 Then Return ""
    AliasText = Schema27Value(SymbolRow, 15)
    If AliasText <> "fb_Shell" AndAlso AliasText <> "fb_FileOpenPipe" Then Return ""
    Dim As String TargetText = Schema27Value(Schema27Find("Q", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal))), 2)
    Dim As Integer TargetSeparator = InStr(TargetText, "-")
    If TargetSeparator > 0 Then TargetText = Left(TargetText, TargetSeparator - 1)
    ' WinCE launches directly, Xbox loads an XBE, and browser/Wii hooks are
    ' stubs. They must not inherit the desktop command-processor contract.
    If Schema20Choice(TargetText, "|win32|win64|linux|android|darwin|freebsd|netbsd|openbsd|dragonfly|haiku|solaris|cygwin|dos|") = 0 Then Return ""
    Dim As LongInt FormalRow = Schema27Find("G", SymbolText, "0")
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
    If Schema27Value(FormalRow, 4) <> "byref" OrElse Schema27Value(TypeRow, 4) <> "string" OrElse _
       Schema27Number(TypeRow, 6) <> 0 OrElse Schema27Number(TypeRow, 5) <> 0 Then Return ""
    If Schema27Number(ProcedureRow, 4) <> IIf(AliasText = "fb_Shell", 1, 7) Then Return ""
    Return AliasText
End Function

Function NativeSecurityNullProbe(ByRef Snapshot As SemanticCallIndex, ByVal Slot As LongInt) As Integer
    If SemanticCallIndexLive(Snapshot) = 0 OrElse Slot < 1 OrElse Slot > Snapshot.NodeCount Then Return 0
    Dim As LongInt RowIndex = Snapshot.Nodes(Slot).RowIndex
    ' The selected C argument is a pointer constant, including compiler-folded
    ' CONST arithmetic and casts. A variable called NULL proves nothing.
    If (Schema27Number(RowIndex, 8) And &h1e0) = 0 OrElse Schema27Number(RowIndex, 4) <> 16 Then Return 0
    Dim As LongInt ValueRow = Schema27Find("C", "node", Schema27Value(RowIndex, 1))
    Return (Schema27Value(ValueRow, 4) = "0" AndAlso _
        Schema20Choice(Schema27Value(ValueRow, 3), "|signed|unsigned|"))
End Function

Function NativeSecurityCallLocation(ByRef Snapshot As SemanticCallIndex, ByVal Slot As LongInt, _
    ByRef LocationRow As LongInt, ByRef Generated As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    LocationRow = 0: Generated = 0
    If Snapshot.Nodes(Slot).ExpressionId > 0 Then
        Dim As SemanticExpressionFact Fact
        Dim As SemanticExpressionOrigin Origin
        If SemanticExpressionRead(Snapshot.Nodes(Slot).ExpressionId, Fact) = 0 OrElse _
           SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 Then
            FailureText = "native security call origin is unavailable": Return 0
        End If
        LocationRow = Origin.LocationRow: Generated = Origin.Generated
        ' A call can inherit its argument's range without an MR start record.
        ' Preserve normal complete ranges, including namespace qualifiers.
        ' Otherwise an unambiguous binding inside the same statement proves
        ' the callee site independently of the argument's macro provenance.
        Dim As LongInt TargetLocation
        If SemanticCallMappedTargetLocation(Snapshot, Slot, TargetLocation, WorkLeft, FailureText) = 0 Then Return 0
        If TargetLocation > 0 Then
            If Schema27Value(LocationRow, 4) <> Schema27Value(TargetLocation, 4) OrElse _
               Schema27Number(TargetLocation, 9) < Schema27Number(LocationRow, 9) OrElse _
               Schema27Number(TargetLocation, 10) > Schema27Number(LocationRow, 10) Then LocationRow = TargetLocation
        End If
        Return -1
    End If
    Dim As LongInt RowIndex = Snapshot.Nodes(Slot).RowIndex
    ' SUB calls and discarded runtime calls are statement roots, not parsed
    ' expressions. OWN identifies their actual statement, including branches
    ' and colon-separated calls. A nested lowered helper cannot use this path.
    If Schema27Value(RowIndex, 3) <> "root" OrElse Schema27Number(RowIndex, 8) <> 0 Then
        FailureText = "native security call has no original expression or statement": Return 0
    End If
    Dim As String StatementText = Schema27Value(Schema27Find("OWN", "node", Schema27Value(RowIndex, 1)), 3)
    If Schema27Find("ST", StatementText) = 0 Then FailureText = "native security call has no statement owner": Return 0
    LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
    If LocationRow > 0 AndAlso Schema27Value(LocationRow, 11) = "mapped" Then Return -1
    Dim As LongInt OriginRow = Schema27Find("MR", "statement", StatementText, "start")
    Dim As String MacroText
    If DeniedApiMacroSite(Schema27Number(OriginRow, 3), LocationRow, MacroText, WorkLeft, FailureText, -1) = 0 Then Return 0
    Generated = -1: Return -1
End Function

Sub RunNativeSecurityCallChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticNativeSecurityCallsEnabled() = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ConstantExpressionFactsComplete = 0 Then
        If Options.RequireSemantic OrElse SelectedRuleCount > 0 Then _
            RecordAnalysisFailure "fb-linter: native security calls require complete compiler ownership for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = UNUSED_ROUNDING_WORK_LIMIT, ModuleRow = Schema27First("M"), ByteCount
    Dim As String FailureText
    Do While ModuleRow > 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If ExpressionReceiptCapability(ModuleOrdinal, "procedure-linkage") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "selected-call-argument-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "statement-opening-tokens") = 0 Then
            FailureText = "native security calls require linkage, argument and physical origin capabilities": Exit Do
        End If
        If RuleIsEnabled("FBL-SEC-012", "sec") AndAlso _
           (ExpressionReceiptCapability(ModuleOrdinal, "parsed-pointer-addresses") = 0 OrElse _
            ExpressionReceiptCapability(ModuleOrdinal, "array-subscript-inputs") = 0) Then
            FailureText = "native buffer calls require original address and selected subscript capabilities": Exit Do
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As SemanticCallIndex Snapshot
    If SemanticCallIndexBuild(Snapshot, WorkLeft, FailureText) = 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount = 0, PendingCount = 0
    Dim As FormalSpanFinding Pending()
    Dim As String Rules()
    ReDim Pending(0 To 31): ReDim Rules(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To Snapshot.NodeCount
        If SemanticValueSpendWork(WorkLeft, "native security call budget exceeded", FailureText) = 0 Then Exit For
        Dim As LongInt CallRow = Snapshot.Nodes(Slot).RowIndex, ProcedureId = Schema27Number(CallRow, 9)
        Dim As String AliasText = SemanticCallExternalAlias(Snapshot, Slot, WorkLeft, FailureText, -1, 0, -1), RuleText
        If Len(FailureText) Then Exit For
        AliasText = NativeSecurityPolicyAlias(Schema27Rows(CallRow).ModuleOrdinal, AliasText)
        If Len(AliasText) = 0 OrElse NativeSecuritySignature(ProcedureId, AliasText, RuleText) = 0 Then
            AliasText = NativeSecurityRuntimeAlias(Snapshot, Slot)
            If Len(AliasText) Then
                RuleText = "FBL-SEC-009"
            Else
                AliasText = NativeRandomRuntimeAlias(Snapshot, Slot)
                If Len(AliasText) = 0 Then Continue For
                RuleText = "FBL-NUM-045"
            End If
        End If
        ' Match the upstream template check when the stronger mktemp race
        ' diagnostic is disabled. Enabling both must not duplicate that call.
        If AliasText = "mktemp" AndAlso RuleText = "FBL-SEC-019" AndAlso _
           RuleIsEnabled(RuleText, "sec") = 0 Then RuleText = "FBL-SEC-022"
        Dim As String RuleGroup = NativeSafetyRuleGroup(RuleText)
        ' Generator advice is selected policy, not a blanket warning for
        ' games and simulations in the strict/default profile.
        If RuleText = "FBL-NUM-045" AndAlso SelectedRuleCount = 0 Then Continue For
        If RuleIsEnabled(RuleText, RuleGroup) = 0 Then Continue For
        If Snapshot.Nodes(Slot).SourceAmbiguous Then
            FailureText = "selected native security call has ambiguous source observations": Exit For
        End If
        Dim As String MessageText = "Compiler-bound API `" + AliasText + "`: "
        If RuleText = "FBL-NUM-045" Then
            Dim As String RandomMessage
            If NativeRandomCallMessage(Snapshot, Slot, AliasText, RandomMessage, WorkLeft, FailureText) = 0 Then Exit For
            If Len(RandomMessage) = 0 Then Continue For
            MessageText += RandomMessage
        ElseIf RuleGroup = "thread" Then
            Dim As String ThreadMessage
            If NativeThreadCallMessage(Snapshot, Slot, AliasText, ThreadMessage, WorkLeft, FailureText) = 0 Then Exit For
            If Len(ThreadMessage) = 0 Then Continue For
            MessageText += ThreadMessage
        ElseIf RuleText = "FBL-SEC-009" Then
            Dim As SemanticExpressionFact ArgumentFact
            Dim As LongInt ArgumentSlot
            If SemanticCallSelectedArgument(Snapshot, Slot, 0, ArgumentSlot, WorkLeft, FailureText) = 0 Then Exit For
            ' Optional null defaults have a selected constant but no caller
            ' expression. Their ABI value proves the non-executing probe;
            ' actual commands still require the original argument receipt.
            If (AliasText = "system" OrElse AliasText = "_wsystem") AndAlso _
                NativeSecurityNullProbe(Snapshot, Snapshot.Nodes(ArgumentSlot).LeftSlot) Then Continue For
            If SemanticCallArgumentInput(Schema27Number(Snapshot.Nodes(ArgumentSlot).RowIndex, 1), ArgumentFact) = 0 Then
                FailureText = "native command processor original argument is unavailable": Exit For
            End If
            Dim As ULong Units()
            Dim As Integer UnitCount, Known, WideBytes = 0
            If AliasText = "_wsystem" OrElse AliasText = "_wpopen" Then
                ' Dtype 7 is the model's target wchar, not the host's width.
                WideBytes = CInt(Schema27Number(Schema27Find("Y", LTrim(Str(ArgumentFact.ModuleOrdinal)), "7"), 4))
                If WideBytes <> 1 AndAlso WideBytes <> 2 AndAlso WideBytes <> 4 Then
                    FailureText = "native command processor wchar width is unavailable": Exit For
                End If
            End If
            If SemanticStringConstantUnits(ArgumentFact, WideBytes, _
                Units(), UnitCount, Known, WorkLeft, FailureText) = 0 Then Exit For
            If Known Then
                MessageText += "constant command text still uses a command processor; review intentional shell use and environment assumptions."
            Else
                MessageText += "runtime command text uses a command processor; verify validation and quoting to prevent shell injection."
            End If
        ElseIf RuleText = "FBL-SEC-012" Then
            If AliasText = "strcpy" OrElse AliasText = "__strcpy_chk" Then
                Dim As Integer Fits
                If NativeBufferCopyFits(Snapshot, Slot, Fits, WorkLeft, FailureText, AliasText = "__strcpy_chk") = 0 Then Exit For
                If Fits Then Continue For
            End If
            MessageText += "unbounded string copy/append requires a separate destination-capacity proof, including the terminating NUL. A checked implementation may abort rather than make an oversized operation safe."
        ElseIf RuleText = "FBL-SEC-019" Then
            MessageText += "temporary-name generation does not atomically create the file; another process can claim the name before it is opened. A size-checked name routine does not remove this race. Use an atomic creation API available on the target."
        ElseIf RuleText = "FBL-SEC-022" Then
            Dim As String TemplateMessage
            If NativeTemporaryTemplate(Snapshot, Slot, AliasText, TemplateMessage, WorkLeft, FailureText) = 0 Then Exit For
            If Len(TemplateMessage) = 0 Then Continue For
            MessageText += TemplateMessage
        Else
            Select Case AliasText
            Case "bcmp": MessageText += "obsolete BSD comparison; review memcmp, whose nonzero result carries ordering rather than just inequality."
            Case "bcopy": MessageText += "obsolete BSD copy; review memmove with destination first, preserving overlap support."
            Case "bzero": MessageText += "obsolete BSD zero-fill; review memset with a zero fill byte. This does not establish secure erasure."
            Case "gets": MessageText += "unbounded input can overflow any finite buffer; use bounded input and handle truncation/newline behavior."
            ' FB-LINTER: DISABLE-NEXT-LINE FBL-SEC-004 REASON: fixed API guidance is not sample data
            Case "getpw": MessageText += "obsolete password-record reconstruction has no buffer bound; review getpwuid/getpwuid_r and their storage lifetime/threading contracts."
            Case "vfork": MessageText += "the child shares parent state and suspends the parent; review posix_spawn where available. This occurrence check does not validate child-process control flow."
            End Select
        End If
        If PendingCount >= UNUSED_ROUNDING_SITE_LIMIT Then FailureText = "native security call site limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
            ReDim Preserve Rules(0 To UBound(Pending))
        End If
        Dim As LongInt LocationRow
        Dim As Integer Generated
        Dim As String AnchorText
        If NativeSecurityCallLocation(Snapshot, Slot, LocationRow, Generated, WorkLeft, FailureText) = 0 OrElse _
            UnusedRoundingLocation(LocationRow, Pending(PendingCount), AnchorText, SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText) = 0 Then Exit For
        If Generated Then MessageText = "Call includes macro-expanded source: " + MessageText
        Pending(PendingCount).NameText = MessageText + " No automatic rewrite is applied."
        Rules(PendingCount) = RuleText: PendingCount += 1
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: native security call publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            Rules(Slot), Pending(Slot).NameText, NativeSafetyRuleGroup(Rules(Slot))
    Next Slot
End Sub

#EndIf
' end of fb_linter_native_security_calls.bi
