' Project: fb-linter Unix permission notation
' File: fb_linter_permission_modes.bi
' Purpose: Review decimal and hexadecimal literals used as Unix file modes.
' Responsibilities: Bound C APIs, native argument roles, literal bases and sites.
' This file intentionally does NOT infer intended permissions or change values.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_PERMISSION_MODES_BI
#Define FB_LINTER_PERMISSION_MODES_BI

Const PERMISSION_MODE_WORK_LIMIT As LongInt = 32000000
Const PERMISSION_MODE_SITE_LIMIT As Integer = 250000

Type PermissionModeFinding
    Site As FormalSpanFinding
    MessageText As String
End Type

' -------------------------------------------------------------------------
' Target and ABI roles
' -------------------------------------------------------------------------

Private Function PermissionModeBytes(ByVal ModuleOrdinal As LongInt) As Integer
    Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(ModuleOrdinal)))
    Dim As String NativeTarget = Schema27Value(TargetRow, 2)
    Dim As String TargetText = NativeTarget
    Dim As Integer Separator = InStr(TargetText, "-")
    If Separator > 0 Then TargetText = Left(TargetText, Separator - 1)
    ' mode_t is not pointer-sized. These widths follow the corresponding CRT
    ' headers; FreeBSD also specifies uint16_t in sys/sys/_types.h. NuttX
    ' uses unsigned int for its POSIX mode_t, including variadic open inputs.
    ' Windows and DOS interfaces do not establish this Unix-mode policy.
    Select Case TargetText
    Case "darwin", "freebsd", "dragonfly": Return 2
    Case "android"
        ' Bionic keeps mode_t at 16 bits on ARM/x86 LP32, but uses 32 bits
        ' on LP64. Q field 6 is the selected target's pointer size in bytes;
        ' neither the linter host nor the source dialect selects this ABI.
        ' Unknown Android CPU families are not certified by this table.
        Select Case NativeTarget
        Case "android-x86", "android-arm"
            If Schema27Number(TargetRow, 6) = 4 Then Return 2
        Case "android-x86_64", "android-aarch64", "android-riscv64"
            If Schema27Number(TargetRow, 6) = 8 Then Return 4
        End Select
    Case "linux", "netbsd", "openbsd", "solaris", "haiku", "cygwin", "nuttx": Return 4
    End Select
    Return 0
End Function

Private Function PermissionModeType(ByVal TypeRow As LongInt, ByVal ByteCount As Integer) As Integer
    If TypeRow = 0 OrElse Schema27Number(TypeRow, 5) <> 0 OrElse _
       Schema27Number(TypeRow, 6) <> 0 Then Return 0
    Dim As LongInt ActualBytes = Schema27Number(TypeRow, 9)
    If ByteCount > 0 AndAlso ActualBytes <> ByteCount Then Return 0
    If ActualBytes <> 2 AndAlso ActualBytes <> 4 AndAlso ActualBytes <> 8 Then Return 0
    Return Schema20Choice(Schema27Value(TypeRow, 4), "|short|ushort|long|ulong|integer|uinteger|longint|ulongint|")
End Function

Private Function PermissionModeSignature(ByVal ProcedureId As LongInt, ByVal AliasText As String, _
    ByVal ModeBytes As Integer, ByRef ModeOrdinal As Integer, ByRef Variadic As Integer) As Integer
    ModeOrdinal = 1: Variadic = 0
    Dim As String SignatureText
    Select Case AliasText
    Case "chmod", "lchmod", "mkdir", "mkfifo", "creat", "creat64": SignatureText = "cm"
    Case "fchmod": SignatureText = "im"
    Case "fchmodat", "fchmodat2": SignatureText = "icmi": ModeOrdinal = 2
    Case "mkdirat", "mkfifoat": SignatureText = "icm": ModeOrdinal = 2
    Case "mknod": SignatureText = "cmd"
    Case "mknodat": SignatureText = "icmd": ModeOrdinal = 2
    Case "umask": SignatureText = "m": ModeOrdinal = 0
    Case "open", "open64": SignatureText = "cim": ModeOrdinal = 2
    Case "openat", "openat64": SignatureText = "icim": ModeOrdinal = 3
    Case Else: Return 0
    End Select
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
    Dim As LongInt ReturnType = Schema27Find("NT", "symbol", ProcedureText, "value")
    If AliasText = "umask" Then
        If PermissionModeType(ReturnType, ModeBytes) = 0 Then Return 0
    ElseIf PermissionModeType(ReturnType, 4) = 0 OrElse _
           Schema20Choice(Schema27Value(ReturnType, 4), "|long|integer|") = 0 Then
        Return 0
    End If
    If Schema27Number(ProcedureRow, 4) <> Len(SignatureText) Then Return 0
    For Ordinal As Integer = 0 To Len(SignatureText) - 1
        Dim As String KindText = Mid(SignatureText, Ordinal + 1, 1)
        Dim As LongInt FormalRow = Schema27Find("G", ProcedureText, LTrim(Str(Ordinal)))
        If KindText = "m" OrElse KindText = "d" Then
            If KindText = "m" AndAlso (AliasText = "open" OrElse AliasText = "open64" OrElse _
               AliasText = "openat" OrElse AliasText = "openat64") AndAlso _
               Schema27Value(FormalRow, 4) = "vararg" Then
                Variadic = -1: Continue For
            End If
            Dim As LongInt TypeRow = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
            Dim As Integer ExpectedBytes = IIf(KindText = "m", ModeBytes, 0)
            ' dev_t is an independent integral ABI type. It does not select
            ' the mode operand or participate in this notation check.
            If Schema27Value(FormalRow, 4) <> "byval" OrElse _
               PermissionModeType(TypeRow, ExpectedBytes) = 0 Then Return 0
        ElseIf KindText = "c" Then
            If SemanticCallFormal(ProcedureId, Ordinal, "char") = 0 Then Return 0
        Else
            If SemanticCallFormal(ProcedureId, Ordinal, "int") = 0 Then Return 0
        End If
    Next Ordinal
    Return -1
End Function

' -------------------------------------------------------------------------
' Original selected inputs, including a positional C variadic mode
' -------------------------------------------------------------------------

Private Function PermissionModeArgument(ByRef Calls As SemanticCallIndex, ByVal CallSlot As LongInt, _
    ByVal Ordinal As Integer, ByVal Variadic As Integer, ByRef ArgumentSlot As LongInt, _
    ByRef ArgumentFact As SemanticExpressionFact, ByRef Present As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Present = 0
    If Variadic = 0 Then
        If SemanticCallSelectedArgument(Calls, CallSlot, Ordinal, ArgumentSlot, WorkLeft, FailureText) = 0 Then Return 0
    Else
        Dim As LongInt CallRow = Calls.Nodes(CallSlot).RowIndex
        Dim As String CallText = Schema27Value(CallRow, 1)
        Dim As LongInt CountRow = Schema27Find("K", "node", CallText, "argument-count")
        Dim As LongInt Count = Schema27Number(CountRow, 4)
        If CountRow = 0 OrElse Count < Ordinal OrElse Count > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then
            FailureText = "permission-mode argument count is unavailable": Return 0
        End If
        ' astNewARG prepends CDECL inputs. Its accepted argument-count and
        ' complete ARG chain recover source positions even when multiple tail
        ' arguments share the one ellipsis formal. Source commas are not parsed.
        Dim As LongInt Current = Calls.Nodes(CallSlot).RightSlot, Visits
        ArgumentSlot = 0
        Do While Current > 0
            WorkLeft -= 1
            If WorkLeft < 0 OrElse Visits >= Count OrElse _
               Schema27Number(Calls.Nodes(Current).RowIndex, 4) <> 22 Then
                FailureText = "permission-mode variadic argument chain is invalid": Return 0
            End If
            If Count - Visits - 1 = Ordinal Then ArgumentSlot = Current
            Visits += 1: Current = Calls.Nodes(Current).RightSlot
        Loop
        If Visits <> Count Then FailureText = "permission-mode argument chain is incomplete": Return 0
        If Count = Ordinal Then Return -1 ' open(path, flags) has no mode input.
        If ArgumentSlot = 0 Then FailureText = "permission-mode variadic input is unavailable": Return 0
    End If
    Dim As String DefaultText = Schema27Property(Schema27Value(Calls.Nodes(ArgumentSlot).RowIndex, 1), "default-argument")
    If DefaultText = "1" Then Return -1
    If DefaultText <> "0" Then FailureText = "permission-mode argument origin is unavailable": Return 0
    ' Omitted optional inputs have no caller expression. Check their origin
    ' before asking the native API for an original, explicitly supplied input.
    If SemanticCallArgumentInput(Schema27Number(Calls.Nodes(ArgumentSlot).RowIndex, 1), ArgumentFact) = 0 Then
        FailureText = "permission-mode original argument is unavailable": Return 0
    End If
    Present = -1
    Return -1
End Function

' Clippy compares argument and call syntax contexts. Native FreeBASIC has
' expansion/parameter origins instead of Rust hygiene contexts. An object-like
' symbolic mode must not become a literal-style warning merely by expanding it.
Private Function PermissionModeSameContext(ByRef Calls As SemanticCallIndex, ByVal CallSlot As LongInt, _
    ByRef Literal As SemanticNumericLiteral, ByRef Eligible As Integer, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Eligible = 0
    Dim As String LiteralText = LTrim(Str(Literal.Expression.Identity))
    Dim As LongInt StartRow = Schema27Find("MR", "expression", LiteralText, "start")
    Dim As LongInt EndRow = Schema27Find("MR", "expression", LiteralText, "end")
    ' Missing numeric fields return -1, not zero. Absence of BOTH origins
    ' establishes an ordinary physical token; do not read a missing MR row.
    If StartRow = 0 AndAlso EndRow = 0 Then
        If Schema27Number(Literal.Expression.RowIndex, 2) <> 1 AndAlso _
           ExpressionReceiptCapability(Literal.Expression.ModuleOrdinal, "macro-reference-origins") = 0 Then Return -1
        Eligible = -1: Return -1
    End If
    If StartRow = 0 OrElse EndRow = 0 Then Return -1
    Dim As LongInt ContextId = Schema27Number(StartRow, 3)
    If ContextId < 1 OrElse ContextId <> Schema27Number(EndRow, 3) Then Return -1
    If ExpressionReceiptCapability(Literal.Expression.ModuleOrdinal, "macro-expression-token-inputs") = 0 Then Return -1

    Dim As LongInt InputRow = Schema27Find("K", "expression", LiteralText, "macro-input-unit:" + LTrim(Str(ContextId)))
    If InputRow = 0 OrElse Literal.TextComplete = 0 Then Return -1
    Dim As LongInt UnitOffset = Schema27Number(InputRow, 4)
    Dim As LongInt SegmentRow = Schema27First("MS"), MatchingSegment
    Do While SegmentRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "permission-mode macro-context budget exceeded": Return 0
        If Schema27Number(SegmentRow, 1) = ContextId Then
            Dim As LongInt FirstUnit = Schema27Number(SegmentRow, 6)
            Dim As LongInt UnitCount = Schema27Number(SegmentRow, 7)
            If UnitOffset >= FirstUnit AndAlso UnitOffset - FirstUnit < UnitCount AndAlso _
               Len(Literal.CanonicalText) <= UnitCount - (UnitOffset - FirstUnit) Then
                MatchingSegment = SegmentRow: Exit Do
            End If
        End If
        SegmentRow = Schema27Rows(SegmentRow).NextTag
    Loop
    If MatchingSegment = 0 Then Return -1
    If Schema27Value(MatchingSegment, 5) = "parameter" Then
        Dim As String ParameterText = Schema27Value(MatchingSegment, 4)
        Dim As String InvocationText = LTrim(Str(ContextId))
        Dim As LongInt ArgumentRow = Schema27Find("MA", InvocationText, ParameterText)
        If ArgumentRow = 0 Then FailureText = "permission-mode macro parameter is unavailable": Return 0
        Dim As LongInt ArgumentOrigin = Schema27Find("MR", "macro-argument", InvocationText, "start-" + ParameterText)
        If ArgumentOrigin > 0 Then
            ContextId = Schema27Number(ArgumentOrigin, 3)
        Else
            Dim As LongInt ArgumentLocation = Schema27Find("LOC", "macro-argument", InvocationText, "formal-" + ParameterText)
            If Schema27Value(ArgumentRow, 5) <> "1" OrElse _
               Schema27Value(ArgumentLocation, 11) <> "mapped" Then Return -1
            If Schema27Value(ArgumentRow, 6) <> "1" Then
                ' #Line clears the legacy physical bit without changing the
                ' caller's actual bytes. Mixed macro inputs can clear it too.
                ' Checked LOC plus an unchanged argument payload distinguishes
                ' a remapped literal from a symbolic value expanded inside it.
                If Schema27Value(ArgumentRow, 3) <> "bytes" Then Return -1
                Dim As FormalSpanFinding ArgumentSite
                Dim As String ArgumentSource, ArgumentValue = Schema27Value(ArgumentRow, 4)
                If UnusedRoundingLocation(ArgumentLocation, ArgumentSite, ArgumentSource, SourceBytes(), _
                   VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
                WorkLeft -= Len(ArgumentSource) + Len(ArgumentValue)
                If WorkLeft < 0 Then FailureText = "permission-mode argument context budget exceeded": Return 0
                If Trim(ArgumentSource, Any Chr(9, 10, 12, 13, 32)) <> _
                   Trim(ArgumentValue, Any Chr(9, 10, 12, 13, 32)) Then Return -1
            End If
            ContextId = 0
        End If
    End If
    If Calls.Nodes(CallSlot).SourceAmbiguous Then Return -1
    Dim As LongInt CallContext = 0, CallOriginRow
    If Calls.Nodes(CallSlot).ExpressionId > 0 Then
        CallOriginRow = Schema27Find("MR", "expression", _
            LTrim(Str(Calls.Nodes(CallSlot).ExpressionId)), "start")
    Else
        Dim As String NodeText = Schema27Value(Calls.Nodes(CallSlot).RowIndex, 1)
        Dim As String StatementText = Schema27Value(Schema27Find("OWN", "node", NodeText), 3)
        If Len(StatementText) = 0 Then Return -1
        CallOriginRow = Schema27Find("MR", "statement", StatementText, "start")
    End If
    If CallOriginRow > 0 Then CallContext = Schema27Number(CallOriginRow, 3)
    Eligible = (ContextId = CallContext)
    Return -1
End Function

' -------------------------------------------------------------------------
' Atomic native-literal advice
' -------------------------------------------------------------------------

Sub RunPermissionModeChecks(ByRef RootPath As String)
    If SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-STYLE-013", "style") = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    ' This pass reads the accepted schema-27 query API directly. The older
    ' ConstantExpressionFacts array is neither an input nor a completeness gate.
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: permission modes require complete native ownership for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = PERMISSION_MODE_WORK_LIMIT, ByteCount
    Dim As String FailureText
    Dim As LongInt ModuleRow = Schema27First("M")
    Do While ModuleRow > 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If ExpressionReceiptCapability(ModuleOrdinal, "procedure-linkage") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "selected-call-argument-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-numeric-literals") = 0 Then
            RecordAnalysisFailure "fb-linter: permission modes require linkage, original arguments and literal bases for " + RootPath: Exit Sub
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As PermissionModeFinding Pending()
    ReDim Pending(0 To 31)
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "permission-mode call budget exceeded": Exit For
        Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex
        Dim As Integer ModeBytes = PermissionModeBytes(Schema27Rows(CallRow).ModuleOrdinal)
        If ModeBytes = 0 Then Continue For
        Dim As String AliasText = SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText)
        If Len(FailureText) Then Exit For
        If Len(AliasText) = 0 Then Continue For
        Dim As Integer ModeOrdinal, Variadic, Present
        If PermissionModeSignature(Schema27Number(CallRow, 9), AliasText, ModeBytes, ModeOrdinal, Variadic) = 0 Then Continue For
        Dim As LongInt ArgumentSlot
        Dim As SemanticExpressionFact ArgumentFact
        If PermissionModeArgument(Calls, Slot, ModeOrdinal, Variadic, ArgumentSlot, ArgumentFact, Present, WorkLeft, FailureText) = 0 Then Exit For
        If Present = 0 Then Continue For
        Dim As SemanticNumericLiteral Literal
        If SemanticExpressionFindLiteral(ArgumentFact, Literal, WorkLeft) = 0 Then Continue For
        If Literal.Kind <> "integer" Then Continue For
        If Literal.Radix = "octal" OrElse Literal.Radix = "binary" Then Continue For
        If Literal.Radix <> "decimal" AndAlso Literal.Radix <> "hex" Then
            FailureText = "permission-mode literal radix is unavailable": Exit For
        End If
        Dim As Integer SameContext
        If PermissionModeSameContext(Calls, Slot, Literal, SameContext, SourceBytes(), VerifiedFiles(), _
           FileCount, WorkLeft, FailureText) = 0 Then Exit For
        If SameContext = 0 Then Continue For
        Dim As SemanticExpressionOrigin Origin
        If SemanticExpressionGetOrigin(Literal.Expression, Origin, WorkLeft) = 0 Then
            FailureText = "permission-mode physical reporting origin is unavailable": Exit For
        End If
        Dim As FormalSpanFinding Site
        Dim As String SourceText
        ' This shared decoded-range reader verifies bytes AND end coordinates.
        ' An expansion anchor is a report site, never replacement literal text.
        If UnusedRoundingLocation(Origin.LocationRow, Site, SourceText, SourceBytes(), VerifiedFiles(), _
           FileCount, WorkLeft, FailureText) = 0 Then Exit For
        If PendingCount >= PERMISSION_MODE_SITE_LIMIT Then FailureText = "permission-mode site limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        Pending(PendingCount).Site = Site
        Pending(PendingCount).MessageText = "C API " + AliasText + " receives a " + _
            IIf(Literal.Radix = "hex", "hexadecimal", "decimal") + " Unix permission-mode literal. " + _
            "Review the intended bits and prefer explicit &O notation or permission constants; " + _
            "prefixing the current digits may change permissions. No automatic rewrite is applied."
        PendingCount += 1
    Next Slot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "permission-mode literal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, "FBL-STYLE-013", .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: permission-mode publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, "FBL-STYLE-013", .MessageText, "style"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_permission_modes.bi
