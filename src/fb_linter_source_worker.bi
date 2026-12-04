' Project: fb-linter
' -----------------
'
' File: fb_linter_source_worker.bi
'
' Purpose:
'
'     Run independent physical-source checks against one frozen source cache.
'
' Responsibilities:
'
'     - assign read-only source checks to at most three background lanes
'     - capture bounded worker findings without touching global diagnostics
'     - replay findings on the main thread in the original rule-pass order
'     - discard partial worker output and rerun serially after any failure
'     - report worker, overlap, wait, overflow and fallback measurements
'
' Thread ownership:
'
'     ScanSourceFile has finished populating the selected SourceCacheFile before
'     this scheduler starts. Workers only read that file's immutable ranges and
'     immutable options. Each task owns a disjoint capture slice. The main
'     thread alone consumes suppressions, updates Findings and reports errors.
'
' Synchronization:
'
'     Thread synchronization needs no mutex lock because every running task owns
'     a disjoint slice.
'     ThreadWait is the publication barrier. The main thread does not inspect or
'     clear worker state until every started handle has crossed that barrier.
'
' This file intentionally does NOT contain:
'
'     - source loading or cache mutation
'     - semantic-model access
'     - parser, comprehensive or context-rule execution
'     - unbounded queues or external process scheduling
'
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
#Ifndef FB_LINTER_SOURCE_WORKER_BI
#Define FB_LINTER_SOURCE_WORKER_BI

' -------------------------------------------------------------------------
' Bounded capture storage
' -------------------------------------------------------------------------

Const SOURCE_RULE_TASK_ENDINGS As Integer = 0
Const SOURCE_RULE_TASK_WHITESPACE As Integer = 1
Const SOURCE_RULE_TASK_BUDGET As Integer = 2
Const SOURCE_RULE_TASK_INDENTATION As Integer = 3
Const SOURCE_RULE_TASK_LINE_LENGTH As Integer = 4
Const SOURCE_RULE_TASK_COUNT As Integer = 5
Const SOURCE_RULE_MAX_WORKERS As Integer = 3
Const SOURCE_RULE_FINDING_LIMIT As Integer = 16384
Const SOURCE_RULE_TEXT_LIMIT As LongInt = 4 * 1024 * 1024

Type FblintSourceRuleCapturedFinding
    LineNumber As Integer
    ColumnNumber As Integer
    Severity As Integer
    RuleId As String
    Category As String
    Message As String
End Type

Type FblintSourceRuleWorker
    Lane As Integer
    TaskMask As Integer
    CacheIndex As Integer
    FilePath As String
    ThreadHandle As Any Ptr
    ThreadIdentity As Any Ptr
    CurrentTask As Integer
    StartedAt As Double
    CompletedAt As Double
End Type

Dim Shared SourceRuleCapturedFindings() As FblintSourceRuleCapturedFinding
Dim Shared As Integer SourceRuleCaptureAllocated
Dim Shared As Integer SourceRuleCaptureCounts(0 To SOURCE_RULE_TASK_COUNT - 1)
Dim Shared As LongInt SourceRuleCaptureTextBytes(0 To SOURCE_RULE_TASK_COUNT - 1)
Dim Shared As Integer SourceRuleCaptureOverflow(0 To SOURCE_RULE_TASK_COUNT - 1)
Dim Shared As Integer SourceRuleCaptureFailures(0 To SOURCE_RULE_TASK_COUNT - 1)
Dim Shared As String SourceRuleCaptureFailureText(0 To SOURCE_RULE_TASK_COUNT - 1)
Dim Shared SourceRuleWorkers(0 To SOURCE_RULE_MAX_WORKERS - 1) As FblintSourceRuleWorker
Dim Shared As Integer SourceRuleCaptureActive
Dim Shared As Integer SourceRuleMainCaptureTask = -1
Dim Shared As Any Ptr SourceRuleMainThreadIdentity
Dim Shared As String SourceRuleCaptureFilePath

Dim Shared As LongInt SourceRuleWorkerBatchCount
Dim Shared As LongInt SourceRuleWorkerTaskCount
Dim Shared As LongInt SourceRuleWorkerFindingCount
Dim Shared As LongInt SourceRuleWorkerFallbackCount
Dim Shared As LongInt SourceRuleWorkerOverflowCount
Dim Shared As Double TimingSourceRuleWorkerSeconds
Dim Shared As Double TimingSourceRuleOverlapSeconds
Dim Shared As Double TimingSourceRuleWaitSeconds

Sub FblintPrepareSourceRuleCapture()
    If SourceRuleCaptureAllocated = 0 Then
        ReDim SourceRuleCapturedFindings(0 To _
            SOURCE_RULE_TASK_COUNT * SOURCE_RULE_FINDING_LIMIT - 1) _
            As FblintSourceRuleCapturedFinding
        SourceRuleCaptureAllocated = -1
    End If

    For TaskIndex As Integer = 0 To SOURCE_RULE_TASK_COUNT - 1
        Dim As Long BaseIndex = TaskIndex * SOURCE_RULE_FINDING_LIMIT
        For FindingIndex As Integer = 0 To SourceRuleCaptureCounts(TaskIndex) - 1
            With SourceRuleCapturedFindings(BaseIndex + FindingIndex)
                .RuleId = ""
                .Category = ""
                .Message = ""
            End With
        Next FindingIndex
        SourceRuleCaptureCounts(TaskIndex) = 0
        SourceRuleCaptureTextBytes(TaskIndex) = 0
        SourceRuleCaptureOverflow(TaskIndex) = 0
        SourceRuleCaptureFailures(TaskIndex) = 0
        SourceRuleCaptureFailureText(TaskIndex) = ""
    Next TaskIndex
End Sub

Function FblintSourceRuleCaptureTask() As Integer
#If __FB_MT__ <> 0
    If SourceRuleCaptureActive = 0 Then Return -1
    Dim As Any Ptr CurrentIdentity = ThreadSelf()
    If CurrentIdentity = SourceRuleMainThreadIdentity AndAlso _
       SourceRuleMainCaptureTask >= 0 Then Return SourceRuleMainCaptureTask

    For WorkerIndex As Integer = 0 To SOURCE_RULE_MAX_WORKERS - 1
        If SourceRuleWorkers(WorkerIndex).ThreadIdentity = CurrentIdentity _
           AndAlso SourceRuleWorkers(WorkerIndex).CurrentTask >= 0 Then
            Return SourceRuleWorkers(WorkerIndex).CurrentTask
        End If
    Next WorkerIndex
#EndIf
    Return -1
End Function

Function FblintCaptureSourceRuleFinding(ByRef FilePath As String, _
    ByVal LineNumber As Integer, ByVal ColumnNumber As Integer, _
    ByRef RuleId As String, ByVal Severity As Integer, _
    ByRef Category As String, ByRef Message As String) As Integer

    Dim As Integer TaskIndex = FblintSourceRuleCaptureTask()
    If TaskIndex < 0 Then Return 0
    If TaskIndex >= SOURCE_RULE_TASK_COUNT Then Return -1

    If FilePath <> SourceRuleCaptureFilePath Then
        SourceRuleCaptureOverflow(TaskIndex) = -1
        Return -1
    End If
    If SourceRuleCaptureOverflow(TaskIndex) <> 0 Then Return -1

    Dim As LongInt AddedBytes = Len(RuleId) + Len(Category) + Len(Message)
    Dim As Integer FindingIndex = SourceRuleCaptureCounts(TaskIndex)
    If FindingIndex >= SOURCE_RULE_FINDING_LIMIT OrElse _
       AddedBytes > SOURCE_RULE_TEXT_LIMIT - _
           SourceRuleCaptureTextBytes(TaskIndex) Then
        SourceRuleCaptureOverflow(TaskIndex) = -1
        Return -1
    End If

    Dim As Long CaptureIndex = _
        TaskIndex * SOURCE_RULE_FINDING_LIMIT + FindingIndex
    With SourceRuleCapturedFindings(CaptureIndex)
        .LineNumber = LineNumber
        .ColumnNumber = ColumnNumber
        .Severity = Severity
        .RuleId = RuleId
        .Category = Category
        .Message = Message
    End With
    SourceRuleCaptureCounts(TaskIndex) += 1
    SourceRuleCaptureTextBytes(TaskIndex) += AddedBytes
    Return -1
End Function

Function FblintCaptureSourceRuleFailure( _
    ByRef MessageText As String) As Integer

    Dim As Integer TaskIndex = FblintSourceRuleCaptureTask()
    If TaskIndex < 0 Then Return 0
    If TaskIndex >= SOURCE_RULE_TASK_COUNT Then Return -1
    SourceRuleCaptureFailures(TaskIndex) += 1
    If Len(SourceRuleCaptureFailureText(TaskIndex)) = 0 Then _
        SourceRuleCaptureFailureText(TaskIndex) = MessageText
    Return -1
End Function

' -------------------------------------------------------------------------
' Task execution
' -------------------------------------------------------------------------

Sub FblintRunSourceRuleTask(ByVal TaskIndex As Integer, _
    ByRef FilePath As String, ByVal CacheIndex As Integer)

    Select Case TaskIndex
    Case SOURCE_RULE_TASK_ENDINGS
        RunSourceEndingChecks FilePath, CacheIndex
    Case SOURCE_RULE_TASK_WHITESPACE
        RunSourceWhitespaceChecks FilePath, CacheIndex
    Case SOURCE_RULE_TASK_BUDGET
        RunSourceBudgetChecks FilePath, CacheIndex
    Case SOURCE_RULE_TASK_INDENTATION
        RunSourceIndentationChecks FilePath, CacheIndex
    Case SOURCE_RULE_TASK_LINE_LENGTH
        RunSourceLineLengthChecks FilePath, CacheIndex
    End Select
End Sub

Sub FblintRunSourceRuleChecksSerial(ByRef FilePath As String, _
    ByVal CacheIndex As Integer)

    For TaskIndex As Integer = 0 To SOURCE_RULE_TASK_COUNT - 1
        FblintRunSourceRuleTask TaskIndex, FilePath, CacheIndex
    Next TaskIndex
End Sub

Function FblintSourceRuleEnabledMask() As Integer
    Dim As Integer Result
    If SourceEndingRulesEnabled() Then _
        Result Or= 1 Shl SOURCE_RULE_TASK_ENDINGS
    If SourceWhitespaceRulesEnabled() Then _
        Result Or= 1 Shl SOURCE_RULE_TASK_WHITESPACE
    If SourceBudgetRulesEnabled() Then _
        Result Or= 1 Shl SOURCE_RULE_TASK_BUDGET
    If SourceIndentationRulesEnabled() Then _
        Result Or= 1 Shl SOURCE_RULE_TASK_INDENTATION
    If SourceLineLengthRulesEnabled() Then _
        Result Or= 1 Shl SOURCE_RULE_TASK_LINE_LENGTH
    Return Result
End Function

Function FblintSourceRuleTaskCount(ByVal TaskMask As Integer) As Integer
    Dim As Integer Result
    For TaskIndex As Integer = 0 To SOURCE_RULE_TASK_COUNT - 1
        If (TaskMask And (1 Shl TaskIndex)) <> 0 Then Result += 1
    Next TaskIndex
    Return Result
End Function

Sub FblintSourceRuleWorkerMain(ByVal Parameter As Any Ptr)
    Dim As FblintSourceRuleWorker Ptr Worker = _
        CPtr(FblintSourceRuleWorker Ptr, Parameter)
    If Worker = 0 Then Exit Sub

    Worker->ThreadIdentity = ThreadSelf()
    Worker->StartedAt = Timer
    For TaskIndex As Integer = 0 To SOURCE_RULE_TASK_COUNT - 1
        If (Worker->TaskMask And (1 Shl TaskIndex)) = 0 Then Continue For
        Worker->CurrentTask = TaskIndex
        FblintRunSourceRuleTask TaskIndex, Worker->FilePath, Worker->CacheIndex
        Worker->CurrentTask = -1
    Next TaskIndex
    Worker->CompletedAt = Timer
End Sub

Function FblintSourceRuleElapsedSeconds(ByVal StartedAt As Double, _
    ByVal FinishedAt As Double) As Double

    Dim As Double Result = FinishedAt - StartedAt
    If Result < 0.0 Then Result += 86400.0
    Return Result
End Function

' -------------------------------------------------------------------------
' Main-thread scheduling and ordered replay
' -------------------------------------------------------------------------

Sub FblintResetSourceRuleWorkers()
    For WorkerIndex As Integer = 0 To SOURCE_RULE_MAX_WORKERS - 1
        With SourceRuleWorkers(WorkerIndex)
            .Lane = WorkerIndex + 1
            .TaskMask = 0
            .CacheIndex = -1
            .FilePath = ""
            .ThreadHandle = 0
            .ThreadIdentity = 0
            .CurrentTask = -1
            .StartedAt = 0.0
            .CompletedAt = 0.0
        End With
    Next WorkerIndex
End Sub

Sub FblintAssignSourceRuleTasks(ByVal WorkerCount As Integer, _
    ByVal EnabledMask As Integer, ByRef MainTaskMask As Integer)

    If (EnabledMask And (1 Shl SOURCE_RULE_TASK_LINE_LENGTH)) <> 0 Then
        MainTaskMask = 1 Shl SOURCE_RULE_TASK_LINE_LENGTH
    ElseIf (EnabledMask And (1 Shl SOURCE_RULE_TASK_WHITESPACE)) <> 0 Then
        MainTaskMask = 1 Shl SOURCE_RULE_TASK_WHITESPACE
    ElseIf (EnabledMask And (1 Shl SOURCE_RULE_TASK_INDENTATION)) <> 0 Then
        MainTaskMask = 1 Shl SOURCE_RULE_TASK_INDENTATION
    ElseIf (EnabledMask And (1 Shl SOURCE_RULE_TASK_ENDINGS)) <> 0 Then
        MainTaskMask = 1 Shl SOURCE_RULE_TASK_ENDINGS
    Else
        MainTaskMask = EnabledMask And (1 Shl SOURCE_RULE_TASK_BUDGET)
    End If

    If (EnabledMask And (1 Shl SOURCE_RULE_TASK_WHITESPACE)) <> 0 AndAlso _
       (MainTaskMask And (1 Shl SOURCE_RULE_TASK_WHITESPACE)) = 0 Then _
        SourceRuleWorkers(0).TaskMask Or= 1 Shl SOURCE_RULE_TASK_WHITESPACE

    If (EnabledMask And (1 Shl SOURCE_RULE_TASK_INDENTATION)) <> 0 AndAlso _
       (MainTaskMask And (1 Shl SOURCE_RULE_TASK_INDENTATION)) = 0 Then
        Dim As Integer LaneIndex = IIf(WorkerCount >= 2, 1, 0)
        SourceRuleWorkers(LaneIndex).TaskMask Or= _
            1 Shl SOURCE_RULE_TASK_INDENTATION
    End If

    Dim As Integer SmallTaskLane = IIf(WorkerCount >= 3, 2, 0)
    For TaskIndex As Integer = SOURCE_RULE_TASK_ENDINGS To _
        SOURCE_RULE_TASK_BUDGET Step 2
        If (EnabledMask And (1 Shl TaskIndex)) = 0 Then Continue For
        If (MainTaskMask And (1 Shl TaskIndex)) <> 0 Then Continue For
        SourceRuleWorkers(SmallTaskLane).TaskMask Or= 1 Shl TaskIndex
    Next TaskIndex
End Sub

Sub FblintReplaySourceRuleFindings(ByRef FilePath As String)
    For TaskIndex As Integer = 0 To SOURCE_RULE_TASK_COUNT - 1
        Dim As Long BaseIndex = TaskIndex * SOURCE_RULE_FINDING_LIMIT
        For FindingIndex As Integer = 0 To SourceRuleCaptureCounts(TaskIndex) - 1
            With SourceRuleCapturedFindings(BaseIndex + FindingIndex)
                AddFinding FilePath, .LineNumber, .ColumnNumber, .RuleId, _
                    .Severity, .Category, .Message
            End With
        Next FindingIndex
        SourceRuleWorkerFindingCount += SourceRuleCaptureCounts(TaskIndex)
    Next TaskIndex
End Sub

Sub FblintRunSourceRuleChecks(ByRef FilePath As String, _
    ByVal CacheIndex As Integer)

    Dim As Double BatchStartedAt = Timer
    Dim As Integer EnabledMask = FblintSourceRuleEnabledMask()
    Dim As Integer EnabledCount = FblintSourceRuleTaskCount(EnabledMask)

#If __FB_MT__ = 0
    FblintRunSourceRuleChecksSerial FilePath, CacheIndex
    TimingSourceRuleSeconds += ElapsedTimerSeconds(BatchStartedAt)
    Exit Sub
#Else
    If Options.Jobs < 2 OrElse EnabledCount < 2 Then
        FblintRunSourceRuleChecksSerial FilePath, CacheIndex
        TimingSourceRuleSeconds += ElapsedTimerSeconds(BatchStartedAt)
        Exit Sub
    End If

    ' A semantic prefetch or Boolean compiler query already occupies one job
    ' slot. Reserve it so --jobs remains a process-wide bound, not a per-module
    ' promise that silently oversubscribes the machine.
    Dim As Integer ReservedWorkers
    If FblintSemanticPrefetchWorkerActive() <> 0 OrElse _
       FblintCompilerBooleanReplayWorkerActive() <> 0 Then ReservedWorkers = 1
    Dim As Integer WorkerCount = Options.Jobs - 1 - ReservedWorkers
    If WorkerCount < 1 Then
        FblintRunSourceRuleChecksSerial FilePath, CacheIndex
        TimingSourceRuleSeconds += ElapsedTimerSeconds(BatchStartedAt)
        Exit Sub
    End If
    If WorkerCount > SOURCE_RULE_MAX_WORKERS Then _
        WorkerCount = SOURCE_RULE_MAX_WORKERS

    FblintPrepareSourceRuleCapture
    FblintResetSourceRuleWorkers
    Dim As Integer MainTaskMask
    FblintAssignSourceRuleTasks WorkerCount, EnabledMask, MainTaskMask
    SourceRuleCaptureFilePath = FilePath
    SourceRuleMainThreadIdentity = ThreadSelf()
    SourceRuleMainCaptureTask = -1
    SourceRuleCaptureActive = -1

    Dim As Integer ParallelValid = -1
    Dim As Integer BackgroundTaskCount
    EmitProgress "source-rule-workers", "start", 0, 0, FilePath
    For WorkerIndex As Integer = 0 To WorkerCount - 1
        With SourceRuleWorkers(WorkerIndex)
            If .TaskMask = 0 Then Continue For
            .CacheIndex = CacheIndex
            .FilePath = FilePath
            BackgroundTaskCount += FblintSourceRuleTaskCount(.TaskMask)
            .ThreadHandle = ThreadCreate( _
                @FblintSourceRuleWorkerMain, @SourceRuleWorkers(WorkerIndex))
            If .ThreadHandle = 0 Then ParallelValid = 0
        End With
    Next WorkerIndex

    If ParallelValid <> 0 Then
        For TaskIndex As Integer = 0 To SOURCE_RULE_TASK_COUNT - 1
            If (MainTaskMask And (1 Shl TaskIndex)) = 0 Then Continue For
            SourceRuleMainCaptureTask = TaskIndex
            FblintRunSourceRuleTask TaskIndex, FilePath, CacheIndex
            SourceRuleMainCaptureTask = -1
        Next TaskIndex
    End If

    Dim As Double WaitStartedAt = Timer
    Dim As Double MaximumWorkerSeconds
    For WorkerIndex As Integer = 0 To WorkerCount - 1
        With SourceRuleWorkers(WorkerIndex)
            If .ThreadHandle = 0 Then Continue For
            ThreadWait .ThreadHandle
            .ThreadHandle = 0
            If .CompletedAt = 0.0 Then .CompletedAt = Timer
            Dim As Double WorkerSeconds = _
                FblintSourceRuleElapsedSeconds(.StartedAt, .CompletedAt)
            If WorkerSeconds > MaximumWorkerSeconds Then _
                MaximumWorkerSeconds = WorkerSeconds
        End With
    Next WorkerIndex
    Dim As Double WaitSeconds = ElapsedTimerSeconds(WaitStartedAt)
    If WaitSeconds > MaximumWorkerSeconds Then WaitSeconds = MaximumWorkerSeconds
    TimingSourceRuleWorkerSeconds += MaximumWorkerSeconds
    TimingSourceRuleWaitSeconds += WaitSeconds
    TimingSourceRuleOverlapSeconds += MaximumWorkerSeconds - WaitSeconds
    SourceRuleCaptureActive = 0
    SourceRuleMainCaptureTask = -1

    For TaskIndex As Integer = 0 To SOURCE_RULE_TASK_COUNT - 1
        If SourceRuleCaptureOverflow(TaskIndex) <> 0 Then
            SourceRuleWorkerOverflowCount += 1
            ParallelValid = 0
        End If
        If SourceRuleCaptureFailures(TaskIndex) <> 0 Then ParallelValid = 0
    Next TaskIndex

    If ParallelValid <> 0 Then
        SourceRuleWorkerBatchCount += 1
        SourceRuleWorkerTaskCount += BackgroundTaskCount
        FblintReplaySourceRuleFindings FilePath
    Else
        ' Captured attempts have not consumed suppressions or published errors.
        ' Clear their strings before repeating the original ordered calls.
        SourceRuleWorkerFallbackCount += 1
        FblintPrepareSourceRuleCapture
        FblintRunSourceRuleChecksSerial FilePath, CacheIndex
    End If

    EmitProgress "source-rule-workers", "complete", 0, 0, FilePath
    FblintPrepareSourceRuleCapture
    FblintResetSourceRuleWorkers
    SourceRuleCaptureFilePath = ""
    SourceRuleMainThreadIdentity = 0
    TimingSourceRuleSeconds += ElapsedTimerSeconds(BatchStartedAt)
#EndIf
End Sub

#EndIf
' end of fb_linter_source_worker.bi
