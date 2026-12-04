' Project: fb-linter
' -----------------
'
' File: fb_linter_boolean_worker.bi
'
' Purpose:
'
'     Overlap the compiler-only Boolean replay query with ordinary lint work.
'
' Responsibilities:
'
'     - prepare one bounded background compiler query
'     - keep the compiler model and all diagnostic publication on the main thread
'     - join the worker before consuming its files or destroying its state
'     - account separately for worker execution, useful overlap and join time
'
' Thread ownership:
'
'     The worker owns only the fields in BooleanReplayWorker and the temporary
'     files reserved for that task. Options and compiler-capture switches are
'     immutable while a scan is active. The worker never reads or changes the
'     schema-27 model, source cache, finding arrays, suppressions or progress
'     stream. Those remain owned by the main thread.
'
' Synchronization:
'
'     Thread synchronization needs no shared mutex lock because the worker owns
'     its state and temporary files.
'     ThreadWait is the publication barrier before the main thread reads them.
'
' This file intentionally does NOT contain:
'
'     - parallel access to semantic-model arrays
'     - finding publication
'     - source-file scanning
'     - more than one background compiler query
'
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
#Ifndef FB_LINTER_BOOLEAN_WORKER_BI
#Define FB_LINTER_BOOLEAN_WORKER_BI

' -------------------------------------------------------------------------
' Worker state and timing
' -------------------------------------------------------------------------

Type FblintBooleanReplayWorker
    Active As Integer
    ThreadHandle As Any Ptr
    RootPath As String
    QueryKey As String
    CompilerPath As String
    CompilationRoot As String
    BasePath As String
    ModelPath As String
    OutputPath As String
    ExpandedPath As String
    CompilerOutput As String
    FailureText As String
    ExitCode As Long
    QuerySucceeded As Integer
    RequiresUtf8Bom As Integer
    StartedAt As Double
    CompletedAt As Double
End Type

Dim Shared BooleanReplayWorker As FblintBooleanReplayWorker
Dim Shared As LongInt BooleanReplayWorkerTaskCount
Dim Shared As LongInt BooleanReplayWorkerFallbackCount
Dim Shared As LongInt BooleanReplayWorkerDiscardCount
Dim Shared As Double TimingBooleanReplayWorkerSeconds
Dim Shared As Double TimingBooleanReplayOverlapSeconds
Dim Shared As Double TimingBooleanReplayWaitSeconds

Function FblintCompilerBooleanReplayWorkerActive() As Integer
    Return BooleanReplayWorker.Active
End Function

Function FblintBooleanReplayElapsedSeconds(ByVal StartedAt As Double, _
    ByVal FinishedAt As Double) As Double

    Dim As Double Result = FinishedAt - StartedAt

    ' Timer wraps at local midnight. This mirrors the main timing helper while
    ' allowing the main thread to compare two observations made by the worker.
    If Result < 0.0 Then Result += 86400.0
    Return Result
End Function

Function BooleanReplayQueryKey(ByRef RootPath As String, _
    ByVal CheckMetric As Integer, ByVal CheckEager As Integer) As String

    Return ComparablePath(RootPath) + ":" + _
        LTrim(Str(Schema27IndexNonce)) + ":" + _
        LTrim(Str(CheckMetric)) + ":" + LTrim(Str(CheckEager))
End Function

Function FblintBooleanCompilerOutputDetail(ByRef CompilerOutput As String) _
    As String

    Const MAX_DETAIL_LENGTH As LongInt = 240
    Dim As LongInt OutputLength = Len(CompilerOutput)
    Dim As LongInt LineStart = 1
    Dim As LongInt LineEnd
    Dim As String LineText, LastLine, ErrorLine

    Do While LineStart <= OutputLength
        LineEnd = InStr(LineStart, CompilerOutput, Chr(10))
        If LineEnd = 0 Then LineEnd = OutputLength + 1
        LineText = Trim(Mid(CompilerOutput, LineStart, _
            LineEnd - LineStart))
        If Right(LineText, 1) = Chr(13) Then _
            LineText = Left(LineText, Len(LineText) - 1)
        If Len(LineText) > 0 Then
            LastLine = LineText
            If InStr(UCase(LineText), "ERROR") > 0 Then
                ErrorLine = LineText
                Exit Do
            End If
        End If
        LineStart = LineEnd + 1
    Loop

    If Len(ErrorLine) > 0 Then Return Left(ErrorLine, MAX_DETAIL_LENGTH)
    Return Left(LastLine, MAX_DETAIL_LENGTH)
End Function

Sub FblintResetCompilerBooleanReplayWorker()
    With BooleanReplayWorker
        .Active = 0
        .ThreadHandle = 0
        .RootPath = ""
        .QueryKey = ""
        .CompilerPath = ""
        .CompilationRoot = ""
        .BasePath = ""
        .ModelPath = ""
        .OutputPath = ""
        .ExpandedPath = ""
        .CompilerOutput = ""
        .FailureText = ""
        .ExitCode = -1
        .QuerySucceeded = 0
        .RequiresUtf8Bom = 0
        .StartedAt = 0.0
        .CompletedAt = 0.0
    End With
End Sub

' -------------------------------------------------------------------------
' Background compiler query
' -------------------------------------------------------------------------

Sub FblintCompilerBooleanReplayWorkerMain(ByVal Parameter As Any Ptr)
    Dim As FblintBooleanReplayWorker Ptr Worker = _
        CPtr(FblintBooleanReplayWorker Ptr, Parameter)

    If Worker = 0 Then Exit Sub
    Worker->QuerySucceeded = 0
    Worker->ExitCode = -1
    Worker->FailureText = "compiler Boolean preprocessing failed"

    Do
        Dim As String TargetOverride
        If FblintLaunchPreprocessingCompiler(Worker->CompilerPath, _
           Worker->CompilationRoot, Worker->ModelPath, _
           Worker->ExpandedPath, Worker->CompilerOutput, _
           Worker->ExitCode) = 0 OrElse _
           Worker->ExitCode <> 0 Then Exit Do

        Worker->FailureText = "compiler Boolean expansion encoding failed"
        If PreserveBooleanReplayEncodingFile(Worker->ExpandedPath, _
           Worker->RequiresUtf8Bom) = 0 Then Exit Do

        Worker->FailureText = "compiler Boolean expansion query failed"
        If FblintLaunchReplayCompiler(Worker->CompilerPath, Worker->CompilationRoot, _
           Worker->ExpandedPath, Worker->ModelPath, Worker->OutputPath, _
           Worker->CompilerOutput, Worker->ExitCode) = 0 Then Exit Do
        If Worker->ExitCode <> 0 Then
            Worker->FailureText = "compiler Boolean expansion query failed " + _
                "with exit " + LTrim(Str(Worker->ExitCode))
            Dim As String Detail = _
                FblintBooleanCompilerOutputDetail(Worker->CompilerOutput)
            If Len(Detail) > 0 Then Worker->FailureText += ": " + Detail
            Exit Do
        End If

        Worker->FailureText = ""
        Worker->QuerySucceeded = -1
        Exit Do
    Loop

    Worker->CompletedAt = Timer
End Sub

Sub FblintWaitCompilerBooleanReplayWorker()
    If BooleanReplayWorker.Active = 0 OrElse _
       BooleanReplayWorker.ThreadHandle = 0 Then Exit Sub

    Dim As Double WaitStartedAt = Timer
#If __FB_MT__ <> 0
    ThreadWait BooleanReplayWorker.ThreadHandle
#EndIf
    Dim As Double WaitFinishedAt = Timer
    BooleanReplayWorker.ThreadHandle = 0

    If BooleanReplayWorker.CompletedAt = 0.0 Then _
        BooleanReplayWorker.CompletedAt = WaitFinishedAt

    Dim As Double TaskSeconds = FblintBooleanReplayElapsedSeconds( _
        BooleanReplayWorker.StartedAt, BooleanReplayWorker.CompletedAt)
    Dim As Double WaitSeconds = FblintBooleanReplayElapsedSeconds( _
        WaitStartedAt, WaitFinishedAt)
    If WaitSeconds > TaskSeconds Then WaitSeconds = TaskSeconds

    TimingBooleanReplayWorkerSeconds += TaskSeconds
    TimingBooleanReplayWaitSeconds += WaitSeconds
    TimingBooleanReplayOverlapSeconds += TaskSeconds - WaitSeconds
    EmitProgress "boolean-replay-worker", "complete", 0, 0, _
        BooleanReplayWorker.RootPath
End Sub

' -------------------------------------------------------------------------
' Main-thread scheduling and ownership transfer
' -------------------------------------------------------------------------

Sub FblintStartCompilerBooleanReplay(ByRef RootPath As String)
#If defined(__FB_WIN32__) And (__FB_MT__ <> 0)
    If Options.Jobs < 2 OrElse BooleanReplayWorker.Active <> 0 Then Exit Sub
    ' Only one compiler subprocess may run ahead. Semantic prefetch has
    ' priority because it removes a complete compiler wait from the next file.
    If FblintSemanticPrefetchWorkerActive() <> 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then Exit Sub

    Dim As Integer CheckMetric = _
        (SelectedRuleCount > 0 AndAlso _
         RuleIsEnabled("FBL-DESIGN-002", "design"))
    Dim As Integer CheckEager = RuleIsEnabled("FBL-NUM-007", "num")
    If CheckMetric = 0 AndAlso CheckEager = 0 AndAlso _
       CompilerBooleanConstantTestsEnabled() = 0 AndAlso _
       CompilerBooleanComparisonsEnabled() = 0 AndAlso _
       CompilerComparisonPoliciesEnabled() = 0 AndAlso _
       CompilerBooleanAlgebraEnabled() = 0 AndAlso _
       CompilerConditionalExpressionsEnabled() = 0 AndAlso _
       CompilerConditionalBranchesEnabled() = 0 Then Exit Sub

    Dim As BooleanReplayStatement Statements()
    Dim As BooleanReplayNode Nodes()
    Dim As LongInt StatementCount, NodeCount
    Dim As Integer NeedsReplay
    Dim As String FailureText

    ' This exact preflight runs on the main thread because it reads and updates
    ' schema scratch. The cache makes the later rule pass restore this work
    ' without rebuilding it, while the expensive compiler query runs aside it.
    If IndexCompilerBooleanExpressions(FailureText) = 0 Then Exit Sub
    If IndexBooleanReplayFrame(Statements(), StatementCount, Nodes(), _
       NodeCount, FailureText, 0) = 0 Then Exit Sub
    If PrepareBooleanReplayStatements(RootPath, Statements(), StatementCount, _
       CheckMetric, CheckEager, NeedsReplay, FailureText) = 0 OrElse _
       NeedsReplay = 0 Then Exit Sub

    Dim As String ContextCacheKey
    If Len(Options.SemanticRoot) > 0 AndAlso Len(ContextModelDigest) > 0 Then
        ContextCacheKey = ContextModelDigest + ":" + _
            LTrim(Str(CheckMetric)) + ":" + LTrim(Str(CheckEager))
        If ContextBooleanReplayKey = ContextCacheKey Then Exit Sub
    End If

    Dim As Integer RequiresUtf8Bom
    If BooleanReplayEncodingMode(RequiresUtf8Bom) = 0 Then Exit Sub

    Dim As String CompilerPath = FblintFindSemanticCompiler(RootPath)
    If Len(CompilerPath) = 0 Then Exit Sub

    Dim As String BasePath, ModelPath, OutputPath
    If FblintCreateSemanticPaths(BasePath, ModelPath, OutputPath) = 0 Then _
        Exit Sub

    With BooleanReplayWorker
        .Active = -1
        .RootPath = RootPath
        .QueryKey = BooleanReplayQueryKey(RootPath, CheckMetric, CheckEager)
        .CompilerPath = CompilerPath
        .CompilationRoot = RootPath
        If Len(Options.SemanticRoot) > 0 Then _
            .CompilationRoot = Options.SemanticRoot
        .BasePath = BasePath
        .ModelPath = ModelPath
        .OutputPath = OutputPath
        .ExpandedPath = BasePath + ".bas"
        .CompilerOutput = ""
        .FailureText = ""
        .ExitCode = -1
        .QuerySucceeded = 0
        .RequiresUtf8Bom = RequiresUtf8Bom
        .StartedAt = Timer
        .CompletedAt = 0.0
    End With

    EmitProgress "boolean-replay-worker", "start", 0, 0, RootPath
    BooleanReplayWorker.ThreadHandle = ThreadCreate( _
        @FblintCompilerBooleanReplayWorkerMain, @BooleanReplayWorker)
    If BooleanReplayWorker.ThreadHandle = 0 Then
        BooleanReplayWorkerFallbackCount += 1
        FblintDeleteSemanticTemps BooleanReplayWorker.BasePath, _
            BooleanReplayWorker.ModelPath, BooleanReplayWorker.ExpandedPath, _
            BooleanReplayWorker.OutputPath
        FblintResetCompilerBooleanReplayWorker
        Exit Sub
    End If

    BooleanReplayWorkerTaskCount += 1
#EndIf
End Sub

Function FblintClaimCompilerBooleanReplay(ByRef RootPath As String, _
    ByRef QueryKey As String, ByRef BasePath As String, _
    ByRef ModelPath As String, ByRef OutputPath As String, _
    ByRef ExpandedPath As String, ByRef CompilerOutput As String, _
    ByRef ExitCode As Long, ByRef QuerySucceeded As Integer, _
    ByRef FailureText As String) As Integer

    If BooleanReplayWorker.Active = 0 OrElse _
       BooleanReplayWorker.QueryKey <> QueryKey OrElse _
       ComparablePath(BooleanReplayWorker.RootPath) <> _
           ComparablePath(RootPath) Then Return 0

    FblintWaitCompilerBooleanReplayWorker
    With BooleanReplayWorker
        BasePath = .BasePath
        ModelPath = .ModelPath
        OutputPath = .OutputPath
        ExpandedPath = .ExpandedPath
        CompilerOutput = .CompilerOutput
        ExitCode = .ExitCode
        QuerySucceeded = .QuerySucceeded
        FailureText = .FailureText
    End With

    ' The caller now owns every temporary path and must delete it after model
    ' validation. Resetting here permits the next source to schedule safely.
    FblintResetCompilerBooleanReplayWorker
    Return -1
End Function

Sub FblintDiscardCompilerBooleanReplay()
    If BooleanReplayWorker.Active = 0 Then Exit Sub
    FblintWaitCompilerBooleanReplayWorker
    FblintDeleteSemanticTemps BooleanReplayWorker.BasePath, _
        BooleanReplayWorker.ModelPath, BooleanReplayWorker.ExpandedPath, _
        BooleanReplayWorker.OutputPath
    BooleanReplayWorkerDiscardCount += 1
    FblintResetCompilerBooleanReplayWorker
End Sub

#EndIf

' end of fb_linter_boolean_worker.bi
