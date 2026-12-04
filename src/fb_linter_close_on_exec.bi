' Project: fb-linter descriptor creation policy
' File: fb_linter_close_on_exec.bi
' Purpose: Review close-on-exec at compiler-bound Linux and Android C calls.
' Responsibilities: ABI signatures, native flag bits, constant modes and atomic sites.
' This file intentionally does NOT infer process intent or later fcntl effects.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_CLOSE_ON_EXEC_BI
#Define FB_LINTER_CLOSE_ON_EXEC_BI
#Include Once "fb_linter_semantic_known_bits.bi"
#Include Once "fb_linter_semantic_string_values.bi"

Function CloseExecSignature(ByVal ProcedureId As LongInt, ByVal AliasText As String, _
    ByRef FlagOrdinal As Integer, ByRef FlagName As String) As Integer
    FlagOrdinal = -1: FlagName = ""
    Dim As String SignatureText
    Select Case AliasText
    Case "open", "open64": SignatureText = "ci": FlagOrdinal = 1: FlagName = "O_CLOEXEC"
    Case "openat", "openat64": SignatureText = "ici": FlagOrdinal = 2: FlagName = "O_CLOEXEC"
    Case "creat", "creat64": SignatureText = "cm"
    Case "dup", "epoll_create": SignatureText = "i"
    Case "accept": SignatureText = "ipp"
    Case "accept4": SignatureText = "ippi": FlagOrdinal = 3: FlagName = "SOCK_CLOEXEC"
    Case "fopen", "fopen64": SignatureText = "cc": FlagOrdinal = 1: FlagName = "e"
    Case "epoll_create1": SignatureText = "i": FlagOrdinal = 0: FlagName = "EPOLL_CLOEXEC"
    Case "inotify_init": SignatureText = ""
    Case "inotify_init1": SignatureText = "i": FlagOrdinal = 0: FlagName = "IN_CLOEXEC"
    Case "memfd_create": SignatureText = "cm": FlagOrdinal = 1: FlagName = "MFD_CLOEXEC"
    Case "pipe": SignatureText = "d"
    Case "pipe2": SignatureText = "di": FlagOrdinal = 1: FlagName = "O_CLOEXEC"
    Case "socket": SignatureText = "iii": FlagOrdinal = 1: FlagName = "SOCK_CLOEXEC"
    Case Else: Return 0
    End Select
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText), TypeRow = Schema27Find("NT", "symbol", ProcedureText, "value")
    If FlagName = "e" Then
        If Schema27Number(TypeRow, 6) <> 1 Then Return 0
    ElseIf Schema27Number(TypeRow, 6) <> 0 OrElse Schema27Number(TypeRow, 5) <> 0 OrElse _
           Schema27Number(TypeRow, 9) <> 4 OrElse _
           (Schema27Value(TypeRow, 4) <> "long" AndAlso Schema27Value(TypeRow, 4) <> "integer") Then
        Return 0
    End If
    Dim As Integer FixedCount = Len(SignatureText), ParameterCount = CInt(Schema27Number(ProcedureRow, 4))
    If ParameterCount <> FixedCount Then
        ' open's optional mode is a C vararg, not an extra fixed FB argument.
        If FlagName <> "O_CLOEXEC" OrElse (AliasText <> "open" AndAlso AliasText <> "open64" AndAlso _
           AliasText <> "openat" AndAlso AliasText <> "openat64") OrElse ParameterCount <> FixedCount + 1 OrElse _
           Schema27Value(Schema27Find("G", ProcedureText, LTrim(Str(FixedCount))), 4) <> "vararg" Then Return 0
    End If
    For Ordinal As Integer = 0 To FixedCount - 1
        Dim As String KindText
        Select Case Mid(SignatureText, Ordinal + 1, 1)
        Case "c": KindText = "char"
        Case "i": KindText = "int"
        Case "m": KindText = "mode"
        Case "p": KindText = "ptr"
        Case "d": KindText = "intptr"
        End Select
        If SemanticCallFormal(ProcedureId, Ordinal, KindText) = 0 Then Return 0
    Next Ordinal
    Return -1
End Function

Function CloseExecMask(ByVal ModuleOrdinal As LongInt, ByVal FlagName As String, ByRef Mask As ULongInt) As Integer
    Mask = 0
    Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(ModuleOrdinal)))
    Dim As String TargetText = Schema27Value(TargetRow, 2), ArchitectureText
    If Left(TargetText, 5) <> "linux" AndAlso Left(TargetText, 7) <> "android" Then Return 0
    If FlagName = "MFD_CLOEXEC" Then Mask = 1ull: Return -1
    If FlagName = "" OrElse FlagName = "e" Then Return -1
    If Left(TargetText, 6) = "linux-" Then ArchitectureText = Mid(TargetText, 7)
    If Left(TargetText, 8) = "android-" Then ArchitectureText = Mid(TargetText, 9)
    ' Linux UAPI asm-generic/fcntl.h uses bit 19. Alpha/PA-RISC and SPARC
    ' override it, so an unrecognised ABI never borrows the host's value.
    Select Case ArchitectureText
    Case "x86", "i386", "i686", "x86_64", "x86-64", "arm", "aarch64", "mips", "mips64", "powerpc", "powerpc64", "ppc", "ppc64", "riscv32", "riscv64"
        Mask = 1ull Shl 19
    Case "alpha", "parisc", "parisc64": Mask = 1ull Shl 21
    Case "sparc", "sparc64": Mask = 1ull Shl 22
    Case Else: Return 0
    End Select
    Return -1
End Function

Function CloseExecMessage(ByVal AliasText As String, ByVal FlagName As String, ByVal UnknownValue As Integer) As String
    Dim As String MessageText = "Compiler-bound C API `" + AliasText + "`: "
    Select Case AliasText
    Case "creat", "creat64": MessageText += "creation cannot request close-on-exec; review open with O_WRONLY Or O_CREAT Or O_TRUNC Or O_CLOEXEC."
    Case "dup": MessageText += "duplication clears close-on-exec; review fcntl with F_DUPFD_CLOEXEC."
    Case "accept": MessageText += "creation cannot request close-on-exec atomically; review accept4 with SOCK_CLOEXEC."
    Case "epoll_create": MessageText += "creation cannot request close-on-exec; review epoll_create1 with EPOLL_CLOEXEC."
    Case "inotify_init": MessageText += "creation cannot request close-on-exec; review inotify_init1 with IN_CLOEXEC."
    Case "pipe": MessageText += "creation cannot request close-on-exec atomically; review pipe2 with O_CLOEXEC."
    Case Else
        If FlagName = "e" Then
            MessageText += "constant mode lacks lowercase e before its C string terminator."
        ElseIf UnknownValue Then
            MessageText += "runtime flags do not establish " + FlagName + "; verify intentional inheritance or use an atomic close-on-exec flag."
        Else
            MessageText += "selected flags exclude " + FlagName + "; verify intentional inheritance or use an atomic close-on-exec flag."
        End If
    End Select
    Return MessageText + " No automatic rewrite is applied."
End Function

Sub RunCloseOnExecChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticCloseOnExecEnabled() = 0 OrElse TargetInList("linux,android") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ConstantExpressionFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: close-on-exec requires complete compiler ownership for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = UNUSED_ROUNDING_WORK_LIMIT, ModuleRow = Schema27First("M"), ByteCount
    Dim As String FailureText
    Do While ModuleRow > 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If ExpressionReceiptCapability(ModuleOrdinal, "procedure-linkage") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "selected-call-argument-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 Then
            FailureText = "close-on-exec requires native linkage, original arguments and reporting origins": Exit Do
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
    ReDim Pending(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To Snapshot.NodeCount
        If SemanticValueSpendWork(WorkLeft, "close-on-exec query budget exceeded", FailureText) = 0 Then Exit For
        Dim As String AliasText = SemanticCallExternalAlias(Snapshot, Slot, WorkLeft, FailureText), FlagName
        If Len(FailureText) Then Exit For
        Dim As LongInt CallRow = Snapshot.Nodes(Slot).RowIndex, ProcedureId = Schema27Number(CallRow, 9)
        Dim As Integer FlagOrdinal, Warn, UnknownValue
        If Len(AliasText) = 0 OrElse CloseExecSignature(ProcedureId, AliasText, FlagOrdinal, FlagName) = 0 Then Continue For
        If Snapshot.Nodes(Slot).SourceAmbiguous Then
            FailureText = "selected close-on-exec call has ambiguous source observations": Exit For
        End If
        Dim As SemanticExpressionFact Fact
        If Snapshot.Nodes(Slot).ExpressionId = 0 OrElse _
           SemanticExpressionRead(Snapshot.Nodes(Slot).ExpressionId, Fact) = 0 Then FailureText = "close-on-exec original call is unavailable": Exit For
        Dim As ULongInt Mask
        If CloseExecMask(Fact.ModuleOrdinal, FlagName, Mask) = 0 Then Continue For
        If FlagOrdinal < 0 Then
            Warn = -1
        Else
            Dim As SemanticExpressionFact ArgumentFact
            Dim As LongInt ArgumentSlot
            If SemanticCallArgument(Snapshot, Slot, FlagOrdinal, ArgumentSlot, ArgumentFact, WorkLeft, FailureText) = 0 Then Exit For
            Dim As LongInt ArgumentLocation = Schema27Find("LOC", "expression", LTrim(Str(ArgumentFact.Identity)), "range")
            If Schema27Value(ArgumentLocation, 11) = "mapped" Then
                Dim As FormalSpanFinding InputSite
                Dim As String InputText
                If UnusedRoundingLocation(ArgumentLocation, InputSite, InputText, SourceBytes(), VerifiedFiles(), _
                    FileCount, WorkLeft, FailureText) = 0 Then Exit For
            End If
            If FlagName = "e" Then
                Dim As ULong Units()
                Dim As Integer UnitCount, Known, HasCloseExec
                If SemanticStringConstantUnits(ArgumentFact, 0, Units(), UnitCount, Known, WorkLeft, FailureText) = 0 Then Exit For
                If Known = 0 Then Continue For
                For UnitSlot As Integer = 0 To UnitCount - 1
                    If Units(UnitSlot) = 0 Then Exit For
                    If Units(UnitSlot) = Asc("e") Then HasCloseExec = -1
                Next UnitSlot
                Warn = (HasCloseExec = 0)
            Else
                Dim As SemanticKnownBits Bits
                If SemanticNativeKnownBits(Snapshot, Snapshot.Nodes(ArgumentSlot).LeftSlot, Bits, WorkLeft, FailureText) = 0 Then Exit For
                Warn = ((Bits.OneBits And Mask) = 0): UnknownValue = ((Bits.ZeroBits And Mask) = 0)
            End If
        End If
        If Warn = 0 Then Continue For
        Dim As SemanticExpressionOrigin Origin
        If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 Then FailureText = "close-on-exec reporting origin is unavailable": Exit For
        If PendingCount >= UNUSED_ROUNDING_SITE_LIMIT Then FailureText = "close-on-exec site limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        Dim As String AnchorText
        If UnusedRoundingLocation(Origin.LocationRow, Pending(PendingCount), AnchorText, SourceBytes(), _
            VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
        Pending(PendingCount).NameText = CloseExecMessage(AliasText, FlagName, UnknownValue)
        If Origin.Generated Then Pending(PendingCount).NameText = "Macro expansion at this invocation: " + Pending(PendingCount).NameText
        PendingCount += 1
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: close-on-exec publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-SEC-008", Pending(Slot).NameText, "sec"
    Next Slot
End Sub

#EndIf
' end of fb_linter_close_on_exec.bi
