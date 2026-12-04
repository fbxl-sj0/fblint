' Project: fb-linter environment key convention
' File: fb_linter_environment_casing.bi
' Purpose: Review ASCII lowercase in compiler-bound environment keys.
' Responsibilities: Native/C identity, constant payloads and physical sites.
' Targets: Native FreeBASIC host build; API identity comes from selected-target facts.
' Module API: RunEnvironmentCasingChecks(ByRef RootPath As String).
' This file intentionally does NOT contain:
' - variable-existence inference or uppercase-key recommendations.
#Ifndef FB_LINTER_ENVIRONMENT_CASING_BI
#Define FB_LINTER_ENVIRONMENT_CASING_BI
#Include Once "fb_linter_semantic_string_values.bi"
#Include Once "fb_linter_default_call_rules.bi"

Const ENVIRONMENT_CASING_WORK_LIMIT As LongInt = 32000000
Const ENVIRONMENT_CASING_SITE_LIMIT As Integer = 250000

Type EnvironmentCasingFinding
    Site As FormalSpanFinding
    MessageText As String
End Type

' -------------------------------------------------------------------------
' Compiler-selected environment APIs and their character contracts
' -------------------------------------------------------------------------

Private Function EnvironmentCasingWideFormal(ByVal ProcedureId As LongInt, ByVal Ordinal As Integer) As Integer
    Dim As LongInt FormalRow = Schema27Find("G", LTrim(Str(ProcedureId)), LTrim(Str(Ordinal)))
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
    If Schema27Number(TypeRow, 5) <> 0 OrElse Schema27Value(TypeRow, 4) <> "wstring" Then Return 0
    Return ((Schema27Value(FormalRow, 4) = "byval" AndAlso Schema27Number(TypeRow, 6) = 1) OrElse _
        (Schema27Value(FormalRow, 4) = "byref" AndAlso Schema27Number(TypeRow, 6) = 0))
End Function

Private Function EnvironmentCasingApi(ByRef Calls As SemanticCallIndex, ByVal Slot As LongInt, _
    ByRef AliasText As String, ByRef PairText As Integer, ByRef WideBytes As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    AliasText = "": PairText = 0: WideBytes = 0
    Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex
    If Schema27Number(CallRow, 4) <> 9 OrElse Calls.Nodes(Slot).LeftSlot <> 0 Then Return 0
    Dim As String ProcedureText = Schema27Value(CallRow, 9)
    Dim As LongInt ProcedureId = Schema27Number(CallRow, 9)
    Dim As LongInt SymbolRow = Schema27Find("T", ProcedureText), ProcedureRow = Schema27Find("F", ProcedureText)
    Dim As LongInt ReturnType = Schema27Find("NT", "symbol", ProcedureText, "value")
    If Schema27Value(ProcedureRow, 2) <> "function" OrElse Schema27Number(ProcedureRow, 6) <> 0 OrElse _
       Schema27Find("G", ProcedureText, "-1") <> 0 Then Return 0
    Dim As String KindText = Schema27Property(Schema27Value(CallRow, 1), "call-kind")
    If KindText = "runtime" Then
        If Schema27Value(SymbolRow, 18) <> "runtime" OrElse Schema27Value(SymbolRow, 3) <> "procedure" Then Return 0
        AliasText = Schema27Value(SymbolRow, 15)
        If AliasText <> "fb_GetEnviron" AndAlso AliasText <> "fb_SetEnviron" Then Return 0
        Dim As LongInt FormalRow = Schema27Find("G", ProcedureText, "0")
        Dim As LongInt TypeRow = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
        If Schema27Number(ProcedureRow, 4) <> 1 OrElse Schema27Value(FormalRow, 4) <> "byref" OrElse _
           Schema27Value(TypeRow, 4) <> "string" OrElse Schema27Number(TypeRow, 5) <> 0 OrElse _
           Schema27Number(TypeRow, 6) <> 0 OrElse Schema27Number(ReturnType, 5) <> 0 OrElse _
           Schema27Number(ReturnType, 6) <> 0 Then Return 0
        If AliasText = "fb_GetEnviron" Then
            If Schema27Value(ReturnType, 4) <> "string" Then Return 0
        Else
            If Schema27Value(ReturnType, 4) <> "long" OrElse Schema27Number(ReturnType, 9) <> 4 Then Return 0
            PairText = -1
        End If
        Return -1
    End If
    AliasText = SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText)
    If Len(FailureText) OrElse Len(AliasText) = 0 Then Return 0
    Dim As Integer Arity = 1, ReturnsPointer, WideText
    Select Case AliasText
    Case "getenv", "secure_getenv": ReturnsPointer = -1
    Case "setenv": Arity = 3
    Case "unsetenv"
    Case "putenv", "_putenv": PairText = -1
    Case "_putenv_s": Arity = 2
    Case "_wgetenv": ReturnsPointer = -1: WideText = -1
    Case "_wputenv": PairText = -1: WideText = -1
    Case "_wputenv_s": Arity = 2: WideText = -1
    Case Else: Return 0
    End Select
    If Left(AliasText, 1) = "_" Then
        Dim As String TargetText = Schema27Value(Schema27Find("Q", LTrim(Str(Schema27Rows(CallRow).ModuleOrdinal))), 2)
        If TargetText <> "win32" AndAlso TargetText <> "win64" Then Return 0
    End If
    If Schema27Number(ProcedureRow, 4) <> Arity OrElse Schema27Number(ReturnType, 5) <> 0 Then Return 0
    If ReturnsPointer Then
        If Schema27Number(ReturnType, 6) <> 1 Then Return 0
        If WideText Then
            If Schema27Value(ReturnType, 4) <> "wstring" Then Return 0
        ElseIf Schema20Choice(Schema27Value(ReturnType, 4), "|zstring|byte|ubyte|") = 0 Then
            Return 0
        End If
    ElseIf Schema27Number(ReturnType, 6) <> 0 OrElse Schema27Number(ReturnType, 9) <> 4 OrElse _
           Schema20Choice(Schema27Value(ReturnType, 4), "|long|integer|") = 0 Then
        Return 0
    End If
    For Ordinal As Integer = 0 To Arity - 1
        If AliasText = "setenv" AndAlso Ordinal = 2 Then
            If SemanticCallFormal(ProcedureId, Ordinal, "int") = 0 Then Return 0
        ElseIf WideText Then
            If EnvironmentCasingWideFormal(ProcedureId, Ordinal) = 0 Then Return 0
        Else
            If SemanticCallFormal(ProcedureId, Ordinal, "char") = 0 Then Return 0
        End If
    Next Ordinal
    If WideText Then WideBytes = 2 ' Microsoft CRT wchar_t is UTF-16 on both Windows ABIs.
    Return -1
End Function

' -------------------------------------------------------------------------
' Only proven key bytes participate; values and C terminator tails do not
' -------------------------------------------------------------------------

Private Function EnvironmentCasingLowercase(ByRef Fact As SemanticExpressionFact, ByVal WideBytes As Integer, _
    ByVal PairText As Integer, ByRef HasLowercase As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    HasLowercase = 0
    Dim As ULong Units()
    Dim As Integer UnitCount, Known
    If SemanticStringConstantUnits(Fact, WideBytes, Units(), UnitCount, Known, WorkLeft, FailureText) = 0 Then Return 0
    If Known = 0 Then Return -1
    Dim As String ExceptionText
    For UnitSlot As Integer = 0 To UnitCount - 1
        If SemanticValueSpendWork(WorkLeft, "environment key budget exceeded", FailureText) = 0 Then Return 0
        Dim As ULong UnitValue = Units(UnitSlot)
        ' ENVIRON's descriptor is passed to getenv as a C string too. SETENVIRON
        ' and putenv split the first '='; lowercase value text is not a key.
        If UnitValue = 0 OrElse (PairText AndAlso UnitValue = Asc("=")) Then Exit For
        If UnitValue >= Asc("a") AndAlso UnitValue <= Asc("z") Then HasLowercase = -1
        ' A fixed small prefix suffices for Ruff's exact ASCII exceptions. An
        ' overlong/non-ASCII name cannot accidentally become one of those names.
        If Len(ExceptionText) < 12 Then
            If UnitValue <= 127 Then ExceptionText += Chr(UnitValue) Else ExceptionText += "?"
        End If
    Next UnitSlot
    Select Case ExceptionText
    Case "http_proxy", "https_proxy", "no_proxy": HasLowercase = 0
    End Select
    Return -1
End Function

Sub RunEnvironmentCasingChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled("FBL-STYLE-014", "style") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: environment casing requires complete native ownership for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = ENVIRONMENT_CASING_WORK_LIMIT, ModuleRow = Schema27First("M"), ByteCount
    Dim As String FailureText
    Do While ModuleRow > 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If ExpressionReceiptCapability(ModuleOrdinal, "procedure-linkage") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "selected-call-argument-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "argument-default-origin") = 0 Then
            RecordAnalysisFailure "fb-linter: environment casing requires linkage and argument identities for " + RootPath: Exit Sub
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
    Dim As EnvironmentCasingFinding Pending()
    ReDim Pending(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To Calls.NodeCount
        If SemanticValueSpendWork(WorkLeft, "environment call budget exceeded", FailureText) = 0 Then Exit For
        Dim As String AliasText
        Dim As Integer PairText, WideBytes
        If EnvironmentCasingApi(Calls, Slot, AliasText, PairText, WideBytes, WorkLeft, FailureText) = 0 Then
            If Len(FailureText) Then Exit For Else Continue For
        End If
        Dim As LongInt ArgumentSlot
        If SemanticCallSelectedArgument(Calls, Slot, 0, ArgumentSlot, WorkLeft, FailureText) = 0 Then Exit For
        Dim As LongInt ArgumentRow = Calls.Nodes(ArgumentSlot).RowIndex
        Dim As String DefaultText = Schema27Property(Schema27Value(ArgumentRow, 1), "default-argument")
        Dim As SemanticExpressionFact InputFact
        If DefaultText = "1" Then
            Dim As SemanticFormalDefault FormalDefault
            If SemanticFormalDefaultInput(Schema27Number(ArgumentRow, 9), FormalDefault) = 0 Then
                FailureText = "environment key default input is unavailable": Exit For
            End If
            InputFact = FormalDefault.Value
        ElseIf DefaultText = "0" Then
            If SemanticCallArgumentInput(Schema27Number(ArgumentRow, 1), InputFact) = 0 Then
                FailureText = "environment key original input is unavailable": Exit For
            End If
        Else
            FailureText = "environment key default observation is unavailable": Exit For
        End If
        Dim As Integer HasLowercase
        If EnvironmentCasingLowercase(InputFact, WideBytes, PairText, HasLowercase, WorkLeft, FailureText) = 0 Then Exit For
        If HasLowercase = 0 Then Continue For
        Dim As LongInt LocationRow
        Dim As Integer Generated
        If DefaultText = "1" Then
            If DefaultCallLocation(Calls, Slot, LocationRow, Generated, WorkLeft, FailureText) = 0 Then Exit For
        Else
            Dim As SemanticExpressionOrigin Origin
            If SemanticExpressionGetOrigin(InputFact, Origin, WorkLeft) = 0 Then FailureText = "environment key source origin is unavailable": Exit For
            LocationRow = Origin.LocationRow: Generated = Origin.Generated
        End If
        If PendingCount >= ENVIRONMENT_CASING_SITE_LIMIT Then FailureText = "environment casing site limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        Dim As String AnchorText
        If UnusedRoundingLocation(LocationRow, Pending(PendingCount).Site, AnchorText, SourceBytes(), VerifiedFiles(), _
           FileCount, WorkLeft, FailureText) = 0 Then Exit For
        With Pending(PendingCount)
            .MessageText = "Environment key passed to " + AliasText + " contains ASCII lowercase; review the uppercase naming convention. " + _
                "Lowercase names can be intentional and lookup case behavior varies by platform. No automatic rewrite is applied."
            If Generated Then .MessageText = "Macro expansion at this invocation: " + .MessageText
            If DefaultText = "1" Then .MessageText += " The key comes from the selected optional default."
        End With
        PendingCount += 1
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, "FBL-STYLE-014", .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: environment casing publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, "FBL-STYLE-014", .MessageText, "style"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_environment_casing.bi
