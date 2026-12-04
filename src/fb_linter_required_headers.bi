' Project: fb-linter configured include policy
' File: fb_linter_required_headers.bi
' Purpose: Require configured headers in the compiler's opened dependency set.
' Responsibilities: Canonical host identity, complete observations and atomic advice.
' This file intentionally does NOT insert includes or infer symbol visibility.
#Ifndef FB_LINTER_REQUIRED_HEADERS_BI
#Define FB_LINTER_REQUIRED_HEADERS_BI

Const REQUIRED_HEADER_LIMIT As Integer = 64
Const REQUIRED_HEADER_PATH_LIMIT As Integer = 32767

' Like compiler include directories, relative configuration paths use the
' process working directory. Resolve links before storing them; lexical ..
' removal alone is not file identity when a parent component is a link.
Function RequiredHeaderAppend(ByRef Existing As String, ByRef EntryText As String) As String
    If Len(EntryText) = 0 OrElse Len(EntryText) > REQUIRED_HEADER_PATH_LIMIT OrElse _
       InStr(EntryText, Chr(0)) OrElse InStr(EntryText, Chr(10)) OrElse InStr(EntryText, Chr(13)) Then
        Print "fb-linter: required-include needs a nonempty single-line host file path": End 2
    End If
    Dim As String FailureText, CanonicalPath = NativeIncludeCanonicalPath(EntryText, FailureText)
    If Len(FailureText) Then Print "fb-linter: required-include: "; FailureText; ": "; EntryText: End 2
    If PathIsDirectory(CanonicalPath) Then Print "fb-linter: required-include needs a file, not a directory": End 2
    Dim As String CanonicalKey = NativeIncludeCanonicalKey(CanonicalPath)
    Dim As Integer Position = 1, Count = 0
    Do While Position <= Len(Existing)
        Dim As Integer Ending = InStr(Position, Existing, Chr(10))
        If Ending = 0 Then Print "fb-linter: required-include configuration is inconsistent": End 2
        Dim As String PriorPath = Mid(Existing, Position, Ending - Position)
        If NativeIncludeCanonicalKey(PriorPath) = CanonicalKey Then Return Existing
        Count += 1: Position = Ending + 1
    Loop
    If Count >= REQUIRED_HEADER_LIMIT Then Print "fb-linter: required-include supports at most 64 distinct files": End 2
    Return Existing + CanonicalPath + Chr(10)
End Function

Private Function RequiredHeaderMeaningfulModule(ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Schema27Count("ST") > 0 OrElse Schema27Count("INC") > 0 OrElse Schema27Count("MD") > 0 Then Return -1
    ' Source declarations need not create executable statements. Do not treat
    ' a constant/type-only module as a comment-only file merely for that reason.
    Dim As LongInt RowIndex = Schema27First("B")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "required header declaration budget exceeded", FailureText) = 0 Then Return 0
        If Schema27Value(RowIndex, 2) = "definition" Then
            Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(RowIndex, 1))
            Dim As LongInt TypeRow = Schema27Find("T", Schema27Value(RowIndex, 1))
            If Schema27Value(TypeRow, 18) = "source" AndAlso Schema27Number(SymbolRow, 3) <> 8 Then Return -1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return 0
End Function

Sub RunRequiredHeaderChecks(ByRef RootPath As String)
    If Len(Options.RequiredIncludePaths) = 0 OrElse Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled("FBL-INC-017", "inc") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse CompilerConstructMetricsAvailable() = 0 OrElse _
       Schema27Count("M") <> 1 OrElse IncludeDependenciesComplete = 0 OrElse _
       IncludeDependencyCount < 1 OrElse IncludeDependencyCount > INCLUDE_MAX_DEPENDENCIES Then
        RecordAnalysisFailure "fb-linter: required headers need a complete native opened-dependency set for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = NATIVE_INCLUDE_WORK_LIMIT, ByteCount, KeyBytes
    Dim As String FailureText
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As Integer Meaningful = RequiredHeaderMeaningfulModule(WorkLeft, FailureText)
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If Meaningful = 0 Then Exit Sub
    ' Resolve each dependency once, rather than reopening it for every policy
    ' entry. The complete compiler D list includes the root and real preincludes;
    ' comments and inactive directives cannot manufacture an opened dependency.
    Dim As String OpenedKeys()
    ReDim OpenedKeys(0 To IncludeDependencyCount - 1)
    For Slot As Integer = 0 To IncludeDependencyCount - 1
        If SemanticValueSpendWork(WorkLeft, "required header dependency budget exceeded", FailureText) = 0 Then Exit For
        Dim As String CanonicalPath = NativeIncludeCanonicalPath(IncludeDependencies(Slot).SourcePath, FailureText)
        If Len(FailureText) Then Exit For
        OpenedKeys(Slot) = NativeIncludeCanonicalKey(CanonicalPath)
        KeyBytes += Len(OpenedKeys(Slot))
        If KeyBytes > NATIVE_INCLUDE_KEY_LIMIT Then FailureText = "required header key budget exceeded": Exit For
    Next Slot
    Dim As String MissingPaths(0 To REQUIRED_HEADER_LIMIT - 1)
    Dim As Integer Position = 1, MissingCount = 0, RequirementCount = 0
    Do While Len(FailureText) = 0 AndAlso Position <= Len(Options.RequiredIncludePaths)
        Dim As Integer Ending = InStr(Position, Options.RequiredIncludePaths, Chr(10))
        RequirementCount += 1
        If Ending = 0 OrElse RequirementCount > REQUIRED_HEADER_LIMIT Then FailureText = "required header configuration is inconsistent": Exit Do
        Dim As String RequiredPath = Mid(Options.RequiredIncludePaths, Position, Ending - Position)
        Dim As String CanonicalPath = NativeIncludeCanonicalPath(RequiredPath, FailureText)
        If Len(FailureText) Then Exit Do
        Dim As String RequiredKey = NativeIncludeCanonicalKey(CanonicalPath)
        Dim As Integer Found = 0
        For Slot As Integer = 0 To IncludeDependencyCount - 1
            If SemanticValueSpendWork(WorkLeft, "required header matching budget exceeded", FailureText) = 0 Then Exit For
            If OpenedKeys(Slot) = RequiredKey Then Found = -1: Exit For
        Next Slot
        If Found = 0 Then MissingPaths(MissingCount) = CanonicalPath: MissingCount += 1
        Position = Ending + 1
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-INC-017"
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To MissingCount - 1
        Dim As String MessageText = "Required project header '" + MissingPaths(Slot) + _
            "' was not opened for this compilation root. Direct, transitive and command-line preincludes satisfy this configured dependency policy. " + _
            "Inactive directives do not. No automatic insertion/reordering or global symbol-visibility claim."
        If PlanFindingPublication(RootPath, 1, 1, RuleId, MessageText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: required header publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As Integer = 0 To MissingCount - 1
        Dim As String MessageText = "Required project header '" + MissingPaths(Slot) + _
            "' was not opened for this compilation root. Direct, transitive and command-line preincludes satisfy this configured dependency policy. " + _
            "Inactive directives do not. No automatic insertion/reordering or global symbol-visibility claim."
        ConstantReportAt RootPath, 1, 1, RuleId, MessageText, "inc", SEVERITY_WARNING
    Next Slot
End Sub

#EndIf
' end of fb_linter_required_headers.bi
