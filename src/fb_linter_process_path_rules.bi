' Project: fb-linter native process policies
' File: fb_linter_process_path_rules.bi
' Purpose: Review compiler-valued executable filename inputs.
' Responsibilities: Selected API contracts, native string units and atomic sites.
' This file intentionally does NOT infer taint, launch programs or parse shell text.
#Ifndef FB_LINTER_PROCESS_PATH_RULES_BI
#Define FB_LINTER_PROCESS_PATH_RULES_BI

#Include Once "fb_linter_executable_path_policy.bi"
#Include Once "fb_linter_process_path_inputs.bi"

Const PROCESS_PATH_WORK_LIMIT As LongInt = 64000000
Const PROCESS_PATH_SITE_LIMIT As Integer = 250000

' -------------------------------------------------------------------------
' Actual target and process API contracts
' -------------------------------------------------------------------------

Private Function ProcessPathFamily(ByVal ModuleOrdinal As LongInt) As Integer
    Dim As String TargetText = Schema27Value(Schema27Find("Q", LTrim(Str(ModuleOrdinal))), 2)
    Dim As Integer Separator = InStr(TargetText, "-")
    If Separator Then TargetText = Left(TargetText, Separator - 1)
    Select Case TargetText
    Case "win32", "win64": Return PROCESS_PATH_WINDOWS
    Case "dos": Return PROCESS_PATH_DOS
    Case "linux", "darwin", "freebsd", "netbsd", "openbsd", "dragonfly", _
         "solaris", "android", "haiku", "cygwin", "nuttx": Return PROCESS_PATH_POSIX
    End Select
    Return 0
End Function

Private Function ProcessPathInteger(ByVal TypeRow As LongInt, ByVal ByteCount As Integer) As Integer
    If TypeRow = 0 OrElse Schema27Number(TypeRow, 5) <> 0 OrElse Schema27Number(TypeRow, 6) <> 0 OrElse _
       Schema27Number(TypeRow, 9) <> ByteCount Then Return 0
    Return Schema20Choice(Schema27Value(TypeRow, 4), "|byte|short|long|integer|longint|")
End Function

Private Function ProcessPathPrototype(ByVal ProcedureId As LongInt, ByRef Signature As String, _
    ByVal ReturnBytes As Integer, ByVal WindowsCall As Integer, ByVal Family As Integer) As Integer
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
    Dim As String ModeText = Schema27Value(ProcedureRow, 3)
    Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(Schema27Rows(ProcedureRow).ModuleOrdinal)))
    If WindowsCall AndAlso Family = PROCESS_PATH_WINDOWS Then
        If ModeText <> "stdcall" AndAlso (ModeText <> "cdecl" OrElse Schema27Number(TargetRow, 6) <> 8) Then Return 0
    ElseIf ModeText <> "cdecl" AndAlso _
       (ModeText <> "stdcall" OrElse Family <> PROCESS_PATH_WINDOWS OrElse Schema27Number(TargetRow, 6) <> 8) Then
        Return 0
    End If
    If ProcessPathInteger(Schema27Find("NT", "symbol", ProcedureText, "value"), ReturnBytes) = 0 OrElse _
       Schema27Number(ProcedureRow, 4) <> Len(Signature) Then Return 0
    For Ordinal As Integer = 0 To Len(Signature) - 1
        Dim As String KindText = Mid(Signature, Ordinal + 1, 1)
        Dim As LongInt FormalRow = Schema27Find("G", ProcedureText, LTrim(Str(Ordinal)))
        Select Case KindText
        Case "v"
            If Schema27Value(FormalRow, 4) <> "vararg" Then Return 0
        Case "c", "w"
            If SemanticCallFormal(ProcedureId, Ordinal, IIf(KindText = "c", "char", "wide")) = 0 Then Return 0
        Case "i"
            If SemanticCallFormal(ProcedureId, Ordinal, "int") = 0 Then Return 0
        Case "u"
            Dim As LongInt TypeRow = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
            If Schema27Value(FormalRow, 4) <> "byval" OrElse Schema27Number(TypeRow, 5) <> 0 OrElse _
               Schema27Number(TypeRow, 6) <> 0 OrElse Schema27Number(TypeRow, 9) <> 4 OrElse _
               Schema20Choice(Schema27Value(TypeRow, 4), "|ulong|uinteger|") = 0 Then Return 0
        Case "p"
            Dim As LongInt TypeRow = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
            Dim As LongInt Depth = Schema27Number(TypeRow, 6)
            If Schema27Value(FormalRow, 4) = "byref" Then Depth += 1
            If (Schema27Value(FormalRow, 4) <> "byval" AndAlso Schema27Value(FormalRow, 4) <> "byref") OrElse Depth < 1 Then Return 0
        Case Else: Return 0
        End Select
    Next Ordinal
    Return -1
End Function

Private Function ProcessPathContract(ByVal ProcedureId As LongInt, ByRef AliasText As String, _
    ByVal Family As Integer, ByRef Ordinal As Integer, ByRef WideBytes As Integer, _
    ByRef CommandOrdinal As Integer) As Integer
    Dim As String Stem = AliasText, Signature, CharacterKind = "c"
    Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(Schema27Rows(Schema27Find("F", LTrim(Str(ProcedureId)))).ModuleOrdinal)))
    Dim As Integer ReturnBytes = 4, WindowsCall, EnvironmentTail, VectorCall
    Ordinal = 0: WideBytes = 0: CommandOrdinal = -1
    If Family = PROCESS_PATH_WINDOWS Then
        Select Case AliasText
        Case "CreateProcessA", "CreateProcessW"
            Signature = "ccppiupcpp": CommandOrdinal = 1: WindowsCall = -1
        Case "CreateProcessAsUserA", "CreateProcessAsUserW"
            Signature = "pccppiupcpp": Ordinal = 1: CommandOrdinal = 2: WindowsCall = -1
        Case "CreateProcessWithTokenW"
            Signature = "puccupcpp": Ordinal = 2: CommandOrdinal = 3: WindowsCall = -1
        Case "CreateProcessWithLogonW"
            Signature = "cccuccupcpp": Ordinal = 4: CommandOrdinal = 5: WindowsCall = -1
        End Select
        If WindowsCall Then
            If Right(AliasText, 1) = "W" Then
                For Position As Integer = 1 To Len(Signature)
                    If Mid(Signature, Position, 1) = "c" Then Mid(Signature, Position, 1) = "w"
                Next Position
                WideBytes = 2
            End If
            Return ProcessPathPrototype(ProcedureId, Signature, 4, WindowsCall, Family)
        End If
        If Left(Stem, 2) = "_w" Then Stem = Mid(Stem, 3): CharacterKind = "w": WideBytes = 2
        If Left(Stem, 1) = "_" Then Stem = Mid(Stem, 2)
        ReturnBytes = CInt(Schema27Number(TargetRow, 6))
    End If
    If Family = PROCESS_PATH_POSIX AndAlso (Stem = "posix_spawn" OrElse Stem = "posix_spawnp") Then
        Signature = "pcpppp": Ordinal = 1
        Return ProcessPathPrototype(ProcedureId, Signature, 4, 0, Family)
    End If
    Dim As String Tail
    If Left(Stem, 4) = "exec" Then
        Tail = Mid(Stem, 5)
    ElseIf Family = PROCESS_PATH_WINDOWS AndAlso Left(Stem, 5) = "spawn" Then
        Tail = Mid(Stem, 6): Signature = "i": Ordinal = 1
    Else
        Return 0
    End If
    Select Case Tail
    Case "v", "vp": VectorCall = -1
    Case "ve", "vpe": VectorCall = -1: EnvironmentTail = -1
    Case "l", "lp", "le", "lpe"
        ' Environment pointers in the list form remain in the ellipsis.
    Case Else: Return 0
    End Select
    Signature += CharacterKind
    If VectorCall Then
        Signature += "p"
        If EnvironmentTail Then Signature += "p"
    Else
        Signature += CharacterKind + "v"
    End If
    Return ProcessPathPrototype(ProcedureId, Signature, ReturnBytes, 0, Family)
End Function

' -------------------------------------------------------------------------
' Native string inputs and report sites
' -------------------------------------------------------------------------

Private Function ProcessPathUnits(ByRef Fact As SemanticExpressionFact, ByVal WideBytes As Integer, _
    ByVal Utf8Runtime As Integer, Units() As ULong, ByRef Count As Integer, ByRef Known As Integer, _
    ByRef NarrowView As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact ValueFact = Fact
    Dim As Integer StorageBytes
    Count = 0: Known = 0: NarrowView = 0
    If Fact.PointerDepth > 0 Then
        If ProcessPathStringStorage(Fact, ValueFact, StorageBytes, WorkLeft, FailureText) = 0 Then Return Len(FailureText) = 0
        If StorageBytes <> IIf(WideBytes = 0, 1, WideBytes) Then
            ' Widening a byte array can read beyond its one-byte terminator
            ' and needs a proved aligned region. No such region is inferred.
            If WideBytes <> 0 OrElse StorageBytes = 1 OrElse Utf8Runtime Then Return -1
            NarrowView = -1
        End If
    End If
    If ProcessPathValueUnits(ValueFact, Units(), Count, Known, WorkLeft, FailureText) = 0 Then Return 0
    If Known Then
        If NarrowView Then Return ProcessPathNarrowView(Units(), Count, StorageBytes, ValueFact.ModuleOrdinal, WorkLeft, FailureText)
        Dim As Integer SourceWide = (ValueFact.Primitive = "wstring")
        Dim As Integer NeedsConversion = ((WideBytes <> 0) <> (SourceWide <> 0))
        If Fact.PointerDepth > 0 Then NeedsConversion = 0
        For Position As Integer = 0 To Count - 1
            WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "process path unit budget exceeded": Return 0
            If Units(Position) = 0 Then Count = Position: Exit For
            If NeedsConversion AndAlso Units(Position) > 127 AndAlso _
               (Utf8Runtime = 0 OrElse SourceWide = 0) Then
                Known = 0: Count = 0: Erase Units: Return -1
            End If
        Next Position
    End If
    Return -1
End Function

Sub RunProcessPathChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-SEC-002", "sec") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: process paths require complete compiler ownership for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = PROCESS_PATH_WORK_LIMIT, ByteCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "procedure-linkage") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "selected-call-argument-inputs") = 0 Then
            RecordAnalysisFailure "fb-linter: process paths require native linkage and argument inputs for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    If ProcessPathAddressClosure(WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "process path call budget exceeded": Exit For
        Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex, CallId = Schema27Number(CallRow, 1)
        If Schema27Number(CallRow, 4) <> 9 OrElse Schema27Number(MemorySemanticPhase(CallId), 4) <> 1 Then Continue For
        Dim As Integer Family = ProcessPathFamily(Schema27Rows(CallRow).ModuleOrdinal)
        If Family = 0 Then Continue For
        Dim As String AliasText = FileCallRuntime(CallId)
        Dim As Integer RuntimeCall, Ordinal, WideBytes, CommandOrdinal = -1
        Select Case AliasText
        Case "fb_Exec", "fb_Run", "fb_Chain": RuntimeCall = -1
        Case Else
            Dim As LongInt SymbolRow = Schema27Find("T", Schema27Value(CallRow, 9))
            AliasText = Schema27Value(SymbolRow, 15)
            If ProcessPathContract(Schema27Number(CallRow, 9), AliasText, Family, Ordinal, WideBytes, CommandOrdinal) = 0 Then Continue For
            Dim As String SelectedAlias = SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText, 0, -1)
            If Len(FailureText) Then Exit For
            If SelectedAlias <> AliasText OrElse Len(SelectedAlias) = 0 Then Continue For
        End Select
        Dim As SemanticExpressionFact Argument
        If ProcessPathArgument(Calls, Slot, Ordinal, Argument, WorkLeft, FailureText) = 0 Then Exit For
        Dim As ULong Units()
        Dim As Integer Count, Known, First, Length, NarrowView
        If ProcessPathUnits(Argument, WideBytes, RuntimeCall, Units(), Count, Known, NarrowView, WorkLeft, FailureText) = 0 Then Exit For
        If Known = 0 AndAlso CommandOrdinal >= 0 Then
            Dim As LongInt ValueId = MemorySemanticUnwrap(MemorySizeArgument(CallId, Ordinal, WorkLeft), WorkLeft)
            Dim As ULongInt Magnitude
            Dim As Integer NegativeValue
            ' Only an actual null application-name pointer delegates to the
            ' command line. A runtime variable or empty name is not null.
            If MemorySizeInteger(ValueId, Magnitude, NegativeValue) AndAlso Magnitude = 0 AndAlso NegativeValue = 0 Then
                If ProcessPathArgument(Calls, Slot, CommandOrdinal, Argument, WorkLeft, FailureText) = 0 Then Exit For
                If ProcessPathUnits(Argument, WideBytes, 0, Units(), Count, Known, NarrowView, WorkLeft, FailureText) = 0 Then Exit For
                If Known Then
                    If ExecutablePathCommandPrefix(Units(), Count, First, Length) = 0 Then Known = 0
                End If
            End If
        Else
            Length = Count
        End If
        If Known = 0 OrElse Length = 0 Then Continue For
        If RuntimeCall AndAlso Family = PROCESS_PATH_POSIX Then
            ' The Unix FB runtime converts backslashes before execvp. C exec
            ' APIs receive their filename unchanged and do not take this path.
            For Position As Integer = 0 To Count - 1
                If Units(Position) = 92 Then Units(Position) = 47
            Next Position
        End If
        If ExecutablePathQualified(Units(), First, Length, Family) Then Continue For
        If FileCount = 0 Then
            If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Exit For
        End If
        Dim As LongInt LocationRow
        If RuntimePlatformLocation(Calls, Slot, LocationRow, WorkLeft, FailureText) = 0 Then Exit For
        If LocationRow = 0 Then Continue For
        Dim As FormalSpanFinding Site
        Dim As String AnchorText
        If UnusedRoundingLocation(LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), _
            FileCount, WorkLeft, FailureText) = 0 Then Exit For
        If PendingCount >= PROCESS_PATH_SITE_LIMIT Then FailureText = "process path site limit exceeded": Exit For
        Dim As String MessageText = "Compiler-valued process executable path is not fully qualified for the selected target; " + _
            "review dependence on the working directory, current drive or command search path."
        If NarrowView Then MessageText = "Narrow process API reads a byte view of wide-character storage, producing a path " + _
            "that is not fully qualified. Review character width and the executable path."
        PrivateUseAppend Pending(), PendingCount, Site, "FBL-SEC-002", MessageText, WorkLeft
    Next Slot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "process path work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, _
            "FBL-SEC-002", Pending(Slot).MessageText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: process path publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, _
            "FBL-SEC-002", Pending(Slot).MessageText, "sec"
    Next Slot
End Sub

#EndIf
' end of fb_linter_process_path_rules.bi
