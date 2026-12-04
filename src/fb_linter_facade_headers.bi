' Project: fb-linter configured facade header policy
' File: fb_linter_facade_headers.bi
' Purpose: Review own native code in explicitly designated aggregation headers.
' Responsibilities: Canonical file roles, visit-relative scope and atomic advice.
' This file intentionally does NOT infer public headers or prove include purity.
#Ifndef FB_LINTER_FACADE_HEADERS_BI
#Define FB_LINTER_FACADE_HEADERS_BI

Const FACADE_HEADER_LIMIT As Integer = 64
Const FACADE_SOURCE_LIMIT As LongInt = 100000
' FB_TK_USING in core/fbint.bi; actual accepted syntax, not a text match.
Const FACADE_USING_KEYWORD As LongInt = 287

Type FacadeSourceVisit
    Identity As LongInt
    FileSlot As Integer
    LastMacroRow As LongInt
End Type

Function FacadeHeaderAppend(ByRef Existing As String, ByRef EntryText As String) As String
    If Len(EntryText) = 0 OrElse Len(EntryText) > 32767 OrElse InStr(EntryText, Chr(0)) OrElse _
       InStr(EntryText, Chr(10)) OrElse InStr(EntryText, Chr(13)) Then
        Print "fb-linter: facade-header needs a nonempty single-line host file path": End 2
    End If
    Dim As String FailureText, CanonicalPath = NativeIncludeCanonicalPath(EntryText, FailureText)
    If Len(FailureText) Then Print "fb-linter: facade-header: "; FailureText; ": "; EntryText: End 2
    If PathIsDirectory(CanonicalPath) Then Print "fb-linter: facade-header needs a file, not a directory": End 2
    Dim As String CanonicalKey = NativeIncludeCanonicalKey(CanonicalPath)
    Dim As Integer Position = 1, Count
    Do While Position <= Len(Existing)
        Dim As Integer Ending = InStr(Position, Existing, Chr(10))
        If Ending = 0 Then Print "fb-linter: facade-header configuration is inconsistent": End 2
        Dim As String PriorPath = Mid(Existing, Position, Ending - Position)
        If NativeIncludeCanonicalKey(PriorPath) = CanonicalKey Then Return Existing
        Count += 1: Position = Ending + 1
    Loop
    If Count >= FACADE_HEADER_LIMIT Then Print "fb-linter: facade-header supports at most 64 distinct files": End 2
    Return Existing + CanonicalPath + Chr(10)
End Function

Sub FacadeHeaderPrintSettings()
    Dim As Integer Position = 1
    Do While Position <= Len(Options.FacadeHeaderPaths)
        Dim As Integer Ending = InStr(Position, Options.FacadeHeaderPaths, Chr(10))
        If Ending = 0 Then Exit Do
        Print "facade-header="; Mid(Options.FacadeHeaderPaths, Position, Ending - Position)
        Position = Ending + 1
    Loop
    Print "strict-facade-headers="; IIf(Options.StrictFacadeHeaders, "true", "false")
End Sub

Private Function FacadeSourceAt(ByVal Identity As LongInt, Visits() As FacadeSourceVisit, ByVal Count As LongInt) As LongInt
    Dim As LongInt First = 0, Last = Count - 1
    Do While First <= Last
        Dim As LongInt Middle = First + ((Last - First) \ 2)
        If Visits(Middle).Identity = Identity Then Return Middle
        If Visits(Middle).Identity < Identity Then First = Middle + 1 Else Last = Middle - 1
    Loop
    Return -1
End Function

Private Function FacadeFileAt(ByVal Identity As LongInt, FileIds() As LongInt, ByVal Count As Integer) As Integer
    Dim As Integer First = 1, Last = Count
    Do While First <= Last
        Dim As Integer Middle = First + ((Last - First) \ 2)
        If FileIds(Middle) = Identity Then Return Middle
        If FileIds(Middle) < Identity Then First = Middle + 1 Else Last = Middle - 1
    Loop
    Return 0
End Function

' Top level is relative to a real visit of this file, not to the compilation
' root. A facade included inside its caller's procedure still has own content.
' Bodies of constructs introduced by that visit are covered by their header
' diagnostic instead of producing one finding for every descendant statement.
Private Function FacadeOwnTopLevel(ByVal SourceId As LongInt, ByVal ParentStatement As LongInt, _
    ByVal ParentBlock As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt RowIndex = Schema27Find("ST", LTrim(Str(ParentStatement)))
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "facade statement ancestry budget exceeded", FailureText) = 0 Then Return 0
        If Schema27Number(RowIndex, 5) = SourceId Then Return 0
        RowIndex = Schema27Find("ST", Schema27Value(RowIndex, 2))
    Loop
    RowIndex = Schema27Find("BLK", LTrim(Str(ParentBlock)))
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "facade block ancestry budget exceeded", FailureText) = 0 Then Return 0
        Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
        If HeaderRow = 0 Then FailureText = "facade construct header is missing": Return 0
        If Schema27Number(HeaderRow, 5) = SourceId Then Return 0
        RowIndex = Schema27Find("BLK", Schema27Value(RowIndex, 2))
    Loop
    Return -1
End Function

Private Sub FacadeAppendFinding(ByRef Site As FormalSpanFinding, ByRef MessageText As String, _
    Pending() As FormalSpanFinding, Messages() As String, ByRef Count As LongInt, ByRef FailureText As String)
    If Count >= FACADE_SOURCE_LIMIT Then FailureText = "facade finding limit exceeded": Exit Sub
    If Count > UBound(Pending) Then
        ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        ReDim Preserve Messages(0 To UBound(Pending))
    End If
    Pending(Count) = Site: Messages(Count) = MessageText: Count += 1
End Sub

Sub RunFacadeHeaderChecks(ByRef RootPath As String)
    If Len(Options.FacadeHeaderPaths) = 0 OrElse Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-INC-018", "inc") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse IncludeDependenciesComplete = 0 Then
        RecordAnalysisFailure "fb-linter: facade headers need complete native source/include observations for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = NATIVE_INCLUDE_WORK_LIMIT, ByteCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), FileIds(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As UByte SelectedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As String RequiredKeys(0 To FACADE_HEADER_LIMIT - 1)
    Dim As Integer Position = 1, RequiredCount
    Do While Position <= Len(Options.FacadeHeaderPaths)
        Dim As Integer Ending = InStr(Position, Options.FacadeHeaderPaths, Chr(10))
        If Ending = 0 OrElse RequiredCount >= FACADE_HEADER_LIMIT Then FailureText = "facade configuration is inconsistent": Exit Do
        Dim As String ConfiguredPath = Mid(Options.FacadeHeaderPaths, Position, Ending - Position)
        Dim As String CanonicalPath = NativeIncludeCanonicalPath(ConfiguredPath, FailureText)
        If Len(FailureText) Then Exit Do
        RequiredKeys(RequiredCount) = NativeIncludeCanonicalKey(CanonicalPath): RequiredCount += 1
        Position = Ending + 1
    Loop
    For Slot As Integer = 1 To FileCount
        If Len(FailureText) Then Exit For
        If SemanticValueSpendWork(WorkLeft, "facade file identity budget exceeded", FailureText) = 0 Then Exit For
        FileIds(Slot) = Schema27Number(VerifiedFiles(Slot), 1)
        If Slot > 1 AndAlso FileIds(Slot) <= FileIds(Slot - 1) Then FailureText = "facade native file identities are not ordered": Exit For
        Dim As String CanonicalPath = NativeIncludeCanonicalPath(Schema27Value(VerifiedFiles(Slot), 2), FailureText)
        If Len(FailureText) Then Exit For
        Dim As String CanonicalKey = NativeIncludeCanonicalKey(CanonicalPath)
        For RequiredSlot As Integer = 0 To RequiredCount - 1
            If SemanticValueSpendWork(WorkLeft, "facade file matching budget exceeded", FailureText) = 0 Then Exit For
            If CanonicalKey = RequiredKeys(RequiredSlot) Then SelectedFiles(Slot) = 1: Exit For
        Next RequiredSlot
    Next Slot
    Dim As LongInt SourceCount = Schema27Count("SRC")
    If SourceCount < 1 OrElse SourceCount > FACADE_SOURCE_LIMIT Then FailureText = "facade source visit limit exceeded"
    Dim As FacadeSourceVisit Visits()
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ReDim Visits(0 To SourceCount - 1)
    Dim As LongInt RowIndex = Schema27First("SRC"), SourceSlot
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "facade source indexing budget exceeded", FailureText) = 0 Then Exit Do
        Visits(SourceSlot).Identity = Schema27Number(RowIndex, 1)
        Visits(SourceSlot).FileSlot = FacadeFileAt(Schema27Number(RowIndex, 3), FileIds(), FileCount)
        If Visits(SourceSlot).FileSlot = 0 OrElse _
           (SourceSlot > 0 AndAlso Visits(SourceSlot).Identity <= Visits(SourceSlot - 1).Identity) Then
            FailureText = "facade native source identity is inconsistent": Exit Do
        End If
        SourceSlot += 1: RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As FormalSpanFinding Pending()
    Dim As String Messages()
    Dim As LongInt PendingCount, CurrentBlockRow
    ReDim Pending(0 To 31): ReDim Messages(0 To 31)
    For RowIndex = 1 To Schema27RowCount
        If Len(FailureText) Then Exit For
        If SemanticValueSpendWork(WorkLeft, "facade source walk budget exceeded", FailureText) = 0 Then Exit For
        Dim As String TagText = Schema27Value(RowIndex, 0)
        Select Case TagText
        Case "BLK": CurrentBlockRow = RowIndex
        Case "BEND"
            If CurrentBlockRow = 0 OrElse Schema27Value(CurrentBlockRow, 1) <> Schema27Value(RowIndex, 1) Then FailureText = "facade source block stack is inconsistent": Exit For
            CurrentBlockRow = Schema27Find("BLK", Schema27Value(CurrentBlockRow, 2))
        Case "MI"
            If Schema27Value(RowIndex, 2) = "0" AndAlso Schema27Value(RowIndex, 7) = "normal" Then
                SourceSlot = FacadeSourceAt(Schema27Number(RowIndex, 4), Visits(), SourceCount)
                If SourceSlot < 0 Then FailureText = "facade macro source visit is missing": Exit For
                Visits(SourceSlot).LastMacroRow = RowIndex
            End If
        Case "ST", "INC"
            If TagText = "INC" AndAlso (Options.StrictFacadeHeaders = 0 OrElse Len(Schema27Value(RowIndex, 7)) = 0) Then Continue For
            Dim As LongInt SourceId = Schema27Number(RowIndex, IIf(TagText = "ST", 5, 2))
            SourceSlot = FacadeSourceAt(SourceId, Visits(), SourceCount)
            If SourceSlot < 0 Then FailureText = "facade statement source visit is missing": Exit For
            If SelectedFiles(Visits(SourceSlot).FileSlot) = 0 Then Continue For
            Dim As LongInt ParentStatement, ParentBlock
            If TagText = "ST" Then
                ParentStatement = Schema27Number(RowIndex, 2): ParentBlock = Schema27Number(RowIndex, 3)
            ElseIf CurrentBlockRow > 0 Then
                ParentBlock = Schema27Number(CurrentBlockRow, 1)
            End If
            If FacadeOwnTopLevel(SourceId, ParentStatement, ParentBlock, WorkLeft, FailureText) = 0 Then Continue For
            Dim As FormalSpanFinding Site
            Dim As String MessageText
            If TagText = "ST" Then
                Dim As String StatementId = Schema27Value(RowIndex, 1)
                If Schema27Value(Schema27Find("STE", StatementId), 3) <> "parsed" Then FailureText = "facade native statement was not accepted": Exit For
                If Options.StrictFacadeHeaders = 0 AndAlso Schema27Number(RowIndex, 9) = FACADE_USING_KEYWORD Then Continue For
                Dim As AssignmentStorage Origin
                Origin.LocationRow = Schema27Find("LOC", "statement", StatementId, "opening-token")
                Origin.MacroOriginRow = Schema27Find("MR", "statement", StatementId, "start")
                If SelfAssignmentSite(Origin, Site, WorkLeft, FailureText) = 0 Then Exit For
                MessageText = "Configured facade header introduces its own native definition or statement instead of only aggregating APIs. "
                If Options.StrictFacadeHeaders Then MessageText = "Strict configured facade header contains an active native construct. "
            Else
                If Schema20Choice(Schema27Value(RowIndex, 5), "|opened|include-once|pragma-once|") = 0 Then FailureText = "facade include was not successful": Exit For
                If NativeIncludeSite(RowIndex, Visits(SourceSlot).LastMacroRow, Site, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
                MessageText = "Strict configured facade header contains an active include directive. "
            End If
            MessageText += "Preprocessor-only guards/metadata remain allowed. This is a file-role policy, not a purity proof or Python import model; no automatic removal."
            FacadeAppendFinding Site, MessageText, Pending(), Messages(), PendingCount, FailureText
        End Select
    Next RowIndex
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, "FBL-INC-018", Messages(Slot)) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: facade publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, "FBL-INC-018", Messages(Slot), "inc", SEVERITY_WARNING
    Next Slot
End Sub

#EndIf
' end of fb_linter_facade_headers.bi
