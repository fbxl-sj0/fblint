' Project: fb-linter
' -----------------
'
' File: fb_linter_semantic_worker.bi
'
' Purpose:
'
'     Compile the next independent FreeBASIC root while the main thread
'     analyzes the current source file.
'
' Responsibilities:
'
'     - reserve unique compiler output paths on the main thread
'     - run one primary semantic compiler request on a FreeBASIC worker
'     - join before model validation or diagnostic publication
'     - preserve the serial compiler path as the exact fallback
'     - report worker execution, overlap and wait time separately
'
' Thread ownership:
'
'     The worker exclusively owns the task fields and reserved temporary
'     files until ThreadWait returns. Compiler options and rule-selection
'     capture switches are copied before ThreadCreate. The worker never reads
'     or changes semantic-model arrays, the source cache, findings,
'     suppressions, configuration, progress output or report streams.
'
' This file intentionally does NOT contain:
'
'     - semantic-model validation
'     - source scanning or rule evaluation
'     - more than one speculative compiler request
'     - semantic-root or caller-owned bundle handling
'
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
#Ifndef FB_LINTER_SEMANTIC_WORKER_BI
#Define FB_LINTER_SEMANTIC_WORKER_BI

' -------------------------------------------------------------------------
' Worker state and accounting
' -------------------------------------------------------------------------

Type FblintSemanticPrefetchWorker
    Active As Integer
    ThreadHandle As Any Ptr
    RequestedPath As String
    SourcePath As String
    CompilerPath As String
    BasePath As String
    ModelPath As String
    OutputPath As String
    DiagnosticPath As String
    CompilerOutput As String
    ExitCode As Long
    LaunchSucceeded As Integer
    DiagnosticsUnsupported As Integer
    IntegerDivisionCapture As Integer
    ByRefAstCapture As Integer
    ConstWarningCapture As Integer
    StartedAt As Double
    CompletedAt As Double
End Type

Dim Shared SemanticPrefetchWorker As FblintSemanticPrefetchWorker
Dim Shared As LongInt SemanticPrefetchWorkerTaskCount
Dim Shared As LongInt SemanticPrefetchWorkerHitCount
Dim Shared As LongInt SemanticPrefetchWorkerFallbackCount
Dim Shared As LongInt SemanticPrefetchWorkerDiscardCount
Dim Shared As LongInt SemanticPrefetchLargeModelSkipCount
Dim Shared As Double TimingSemanticPrefetchWorkerSeconds
Dim Shared As Double TimingSemanticPrefetchOverlapSeconds
Dim Shared As Double TimingSemanticPrefetchWaitSeconds

' Two simultaneous compiler/model working sets lost time to memory traffic on
' the measured large-project workload. Small models can still overlap usefully.
' Base this guard on the last accepted model, never on a source-size guess.
Const SEMANTIC_PREFETCH_MODEL_BYTE_LIMIT As LongInt = 64 * 1024 * 1024

Function FblintSemanticPrefetchElapsedSeconds(ByVal StartedAt As Double, _
    ByVal FinishedAt As Double) As Double

    Dim As Double Result = FinishedAt - StartedAt

    ' Timer wraps at local midnight. A single lint can cross midnight, so use
    ' the same bounded correction as the main timing path.
    If Result < 0.0 Then Result += 86400.0
    Return Result
End Function

Sub FblintResetSemanticPrefetchWorker()
    With SemanticPrefetchWorker
        .Active = 0
        .ThreadHandle = 0
        .RequestedPath = ""
        .SourcePath = ""
        .CompilerPath = ""
        .BasePath = ""
        .ModelPath = ""
        .OutputPath = ""
        .DiagnosticPath = ""
        .CompilerOutput = ""
        .ExitCode = -1
        .LaunchSucceeded = 0
        .DiagnosticsUnsupported = 0
        .IntegerDivisionCapture = 0
        .ByRefAstCapture = 0
        .ConstWarningCapture = 0
        .StartedAt = 0.0
        .CompletedAt = 0.0
    End With
End Sub

Function FblintSemanticPrefetchWorkerActive() As Integer
    Return SemanticPrefetchWorker.Active
End Function

' -------------------------------------------------------------------------
' Background compiler request
' -------------------------------------------------------------------------

Sub FblintSemanticPrefetchWorkerMain(ByVal Parameter As Any Ptr)
    Dim As FblintSemanticPrefetchWorker Ptr Worker = _
        CPtr(FblintSemanticPrefetchWorker Ptr, Parameter)
    Dim As String TargetOverride
    Dim As String LinkPath

    If Worker = 0 Then Exit Sub
    Worker->ExitCode = -1
    Worker->LaunchSucceeded = FblintLaunchCompiler( _
        Worker->CompilerPath, Worker->SourcePath, Worker->ModelPath, _
        Worker->OutputPath, Worker->CompilerOutput, Worker->ExitCode, 0, _
        TargetOverride, 0, Worker->DiagnosticPath, LinkPath, _
        Worker->IntegerDivisionCapture, Worker->ByRefAstCapture, _
        Worker->ConstWarningCapture)

    If Worker->LaunchSucceeded <> 0 AndAlso _
       Len(Worker->DiagnosticPath) > 0 AndAlso _
       InStr(UCase(Worker->CompilerOutput), "SEMANTIC-DIAGNOSTICS") > 0 Then
        Dim As String DiagnosticProbeText = ReplaceAll( _
            UCase(Worker->CompilerOutput), "SEMANTIC-DIAGNOSTICS", _
            "SEMANTIC-MODEL")
        If FblintCompilerOptionUnsupported(DiagnosticProbeText) <> 0 Then
            Worker->DiagnosticsUnsupported = -1
            Worker->DiagnosticPath = ""
            Worker->LaunchSucceeded = FblintLaunchCompiler( _
                Worker->CompilerPath, Worker->SourcePath, Worker->ModelPath, _
                Worker->OutputPath, Worker->CompilerOutput, _
                Worker->ExitCode, 0, TargetOverride, 0, _
                Worker->DiagnosticPath, LinkPath, _
                Worker->IntegerDivisionCapture, Worker->ByRefAstCapture, _
                Worker->ConstWarningCapture)
        End If
    End If

    Worker->CompletedAt = Timer
End Sub

Sub FblintWaitSemanticPrefetchWorker()
    If SemanticPrefetchWorker.Active = 0 OrElse _
       SemanticPrefetchWorker.ThreadHandle = 0 Then Exit Sub

    Dim As Double WaitStartedAt = Timer
#If __FB_MT__ <> 0
    ThreadWait SemanticPrefetchWorker.ThreadHandle
#EndIf
    Dim As Double WaitFinishedAt = Timer
    SemanticPrefetchWorker.ThreadHandle = 0

    If SemanticPrefetchWorker.CompletedAt = 0.0 Then _
        SemanticPrefetchWorker.CompletedAt = WaitFinishedAt

    Dim As Double TaskSeconds = FblintSemanticPrefetchElapsedSeconds( _
        SemanticPrefetchWorker.StartedAt, _
        SemanticPrefetchWorker.CompletedAt)
    Dim As Double WaitSeconds = FblintSemanticPrefetchElapsedSeconds( _
        WaitStartedAt, WaitFinishedAt)
    If WaitSeconds > TaskSeconds Then WaitSeconds = TaskSeconds

    TimingSemanticPrefetchWorkerSeconds += TaskSeconds
    TimingSemanticPrefetchWaitSeconds += WaitSeconds
    TimingSemanticPrefetchOverlapSeconds += TaskSeconds - WaitSeconds
    EmitProgress "semantic-prefetch-worker", "complete", 0, 0, _
        SemanticPrefetchWorker.RequestedPath
End Sub

' -------------------------------------------------------------------------
' Main-thread scheduling and ownership transfer
' -------------------------------------------------------------------------

Sub FblintStartSemanticPrefetch(ByRef FilePath As String)
#If defined(__FB_WIN32__) And (__FB_MT__ <> 0)
    If Options.Jobs < 2 OrElse SemanticPrefetchWorker.Active <> 0 Then Exit Sub
    If Options.SemanticAnalysis = 0 OrElse Options.StdinMode <> 0 OrElse _
       Len(Options.SemanticRoot) > 0 OrElse _
       Len(Options.SemanticBundle) > 0 Then Exit Sub
    If FileExtensionLower(FilePath) <> ".bas" OrElse _
       FblintSemanticCompilerUnsupported <> 0 Then Exit Sub
    If FblintSemanticLastModelBytes <= 0 Then Exit Sub
    If FblintSemanticLastModelBytes > SEMANTIC_PREFETCH_MODEL_BYTE_LIMIT Then
        SemanticPrefetchLargeModelSkipCount += 1
        Exit Sub
    End If

    Dim As String CompilerPath = FblintFindSemanticCompiler(FilePath)
    If Len(CompilerPath) = 0 Then Exit Sub
    If Len(FblintSemanticCachedCompiler) > 0 AndAlso _
       ComparablePath(CompilerPath) <> _
           ComparablePath(FblintSemanticCachedCompiler) Then Exit Sub

    Dim As String SourcePath = SourceReadPath(FilePath)
    If Len(SourcePath) = 0 Then Exit Sub

    Dim As String BasePath, ModelPath, OutputPath
    If FblintCreateSemanticPaths(BasePath, ModelPath, OutputPath) = 0 Then
        SemanticPrefetchWorkerFallbackCount += 1
        Exit Sub
    End If

    With SemanticPrefetchWorker
        .Active = -1
        .RequestedPath = FilePath
        .SourcePath = SourcePath
        .CompilerPath = CompilerPath
        .BasePath = BasePath
        .ModelPath = ModelPath
        .OutputPath = OutputPath
        .DiagnosticPath = ""
        If CompilerDiagnosticsUnsupported = 0 Then _
            .DiagnosticPath = BasePath + SEMANTIC_DIAGNOSTIC_EXT
        .CompilerOutput = ""
        .ExitCode = -1
        .LaunchSucceeded = 0
        .DiagnosticsUnsupported = 0
        .IntegerDivisionCapture = _
            FblintSemanticIntegerDivisionCaptureEnabled
        .ByRefAstCapture = FblintSemanticByRefAstCaptureEnabled
        .ConstWarningCapture = FblintSemanticConstWarningCaptureEnabled
        .StartedAt = Timer
        .CompletedAt = 0.0
    End With

    SemanticPrefetchWorker.ThreadHandle = ThreadCreate( _
        @FblintSemanticPrefetchWorkerMain, @SemanticPrefetchWorker)
    If SemanticPrefetchWorker.ThreadHandle = 0 Then
        Dim As String ExpressionModelPath = BasePath + SEMANTIC_EXPRESSION_EXT
        SemanticPrefetchWorkerFallbackCount += 1
        FblintDeleteSemanticTemps BasePath, ModelPath, _
            ExpressionModelPath, OutputPath
        FblintResetSemanticPrefetchWorker
        Exit Sub
    End If

    SemanticPrefetchWorkerTaskCount += 1
    EmitProgress "semantic-prefetch-worker", "start", 0, 0, FilePath
#EndIf
End Sub

Function FblintClaimSemanticPrefetch(ByRef SourcePath As String, _
    ByRef CompilerPath As String, ByRef BasePath As String, _
    ByRef ModelPath As String, ByRef OutputPath As String, _
    ByRef DiagnosticPath As String, ByRef CompilerOutput As String, _
    ByRef ExitCode As Long, ByRef LaunchSucceeded As Integer, _
    ByRef DiagnosticsUnsupported As Integer) As Integer

    If SemanticPrefetchWorker.Active = 0 OrElse _
       ComparablePath(SemanticPrefetchWorker.SourcePath) <> _
           ComparablePath(SourcePath) OrElse _
       ComparablePath(SemanticPrefetchWorker.CompilerPath) <> _
           ComparablePath(CompilerPath) Then Return 0

    FblintWaitSemanticPrefetchWorker
    With SemanticPrefetchWorker
        BasePath = .BasePath
        ModelPath = .ModelPath
        OutputPath = .OutputPath
        DiagnosticPath = .DiagnosticPath
        CompilerOutput = .CompilerOutput
        ExitCode = .ExitCode
        LaunchSucceeded = .LaunchSucceeded
        DiagnosticsUnsupported = .DiagnosticsUnsupported
    End With

    ' The semantic analyzer now owns every reserved path. It validates source
    ' digests and deletes the files through the ordinary serial cleanup path.
    SemanticPrefetchWorkerHitCount += 1
    FblintResetSemanticPrefetchWorker
    Return -1
End Function

Sub FblintDiscardSemanticPrefetchForPath(ByRef FilePath As String)
    If SemanticPrefetchWorker.Active = 0 OrElse _
       ComparablePath(SemanticPrefetchWorker.RequestedPath) <> _
           ComparablePath(FilePath) Then Exit Sub

    FblintWaitSemanticPrefetchWorker
    Dim As String ExpressionModelPath = _
        SemanticPrefetchWorker.BasePath + SEMANTIC_EXPRESSION_EXT
    FblintDeleteSemanticTemps SemanticPrefetchWorker.BasePath, _
        SemanticPrefetchWorker.ModelPath, ExpressionModelPath, _
        SemanticPrefetchWorker.OutputPath
    SemanticPrefetchWorkerDiscardCount += 1
    FblintResetSemanticPrefetchWorker
End Sub

Sub FblintDiscardSemanticPrefetch()
    If SemanticPrefetchWorker.Active = 0 Then Exit Sub
    FblintWaitSemanticPrefetchWorker
    Dim As String ExpressionModelPath = _
        SemanticPrefetchWorker.BasePath + SEMANTIC_EXPRESSION_EXT
    FblintDeleteSemanticTemps SemanticPrefetchWorker.BasePath, _
        SemanticPrefetchWorker.ModelPath, ExpressionModelPath, _
        SemanticPrefetchWorker.OutputPath
    SemanticPrefetchWorkerDiscardCount += 1
    FblintResetSemanticPrefetchWorker
End Sub

#EndIf

' end of fb_linter_semantic_worker.bi
