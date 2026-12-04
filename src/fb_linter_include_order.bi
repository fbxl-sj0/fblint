' Project: fb-linter native include ordering
' File: fb_linter_include_order.bi
' Purpose: Review adjacent include runs using native request and barrier journals.
' Responsibilities: Explicit groups, exact request paths, source closure and advice.
' This file intentionally does NOT infer include syntax or reorder dependencies.
#Ifndef FB_LINTER_INCLUDE_ORDER_BI
#Define FB_LINTER_INCLUDE_ORDER_BI

Const INCLUDE_ORDER_GROUP_LIMIT As Integer = 128
Const INCLUDE_ORDER_MEMORY_LIMIT As LongInt = 128ll * 1024 * 1024

Type IncludeOrderSource
    CloseRow As LongInt
    FirstRequest As LongInt
    LastRequest As LongInt
    Requests As LongInt
    Phases As LongInt
    Events As LongInt
    Properties As LongInt
End Type

Type IncludeOrderEntry
    RequestedPath As String
    GroupRank As Integer
    Site As FormalSpanFinding
End Type

' -------------------------------------------------------------------------
' Explicit native request groups
' -------------------------------------------------------------------------

Private Function IncludeOrderGroups(ByRef ValueText As String, Groups() As String, ByRef Count As Integer, _
    ByRef FailureText As String) As Integer
    Count = 0: ReDim Groups(0 To INCLUDE_ORDER_GROUP_LIMIT - 1)
    If Len(ValueText) > 32768 Then FailureText = "include ordering groups exceed their input limit": Return 0
    For Position As Integer = 1 To Len(ValueText)
        If Asc(ValueText, Position) < 32 OrElse Asc(ValueText, Position) = 127 Then
            FailureText = "include ordering groups contain a control character": Return 0
        End If
    Next Position
    If Len(ValueText) = 0 Then Return -1
    Dim As Integer First = 1
    Do
        Dim As Integer Last = InStr(First, ValueText, ";")
        If Last = 0 Then Last = Len(ValueText) + 1
        Dim As String Piece = Trim(Mid(ValueText, First, Last - First))
        If Len(Piece) = 0 OrElse Len(Piece) > PREFERRED_INCLUDE_PATH_LIMIT OrElse Count >= INCLUDE_ORDER_GROUP_LIMIT Then
            FailureText = "include ordering group count or path is invalid": Return 0
        End If
        If InStr(Piece, "*") AndAlso Piece <> "*" Then FailureText = "only a whole fallback '*' is supported": Return 0
        For Previous As Integer = 0 To Count - 1
            If Groups(Previous) = Piece Then FailureText = "duplicate include ordering group": Return 0
            If Groups(Previous) = "*" Then FailureText = "include ordering fallback must be last": Return 0
        Next Previous
        Groups(Count) = Piece: Count += 1
        If Last > Len(ValueText) Then Exit Do
        First = Last + 1
    Loop
    Return -1
End Function

Function ParseIncludeOrderGroups(ByRef OptionName As String, ByRef ValueText As String) As String
    Dim As String Groups(), FailureText
    Dim As Integer Count
    If IncludeOrderGroups(ValueText, Groups(), Count, FailureText) = 0 Then
        Print "fb-linter: "; OptionName; ": "; FailureText: End 2
    End If
    Return ValueText
End Function

Private Function IncludeOrderRank(ByRef RequestedPath As String, Groups() As String, ByVal Count As Integer, _
    ByRef WorkLeft As LongInt) As Integer
    If Count = 0 Then Return 0
    For Slot As Integer = 0 To Count - 1
        WorkLeft -= Len(RequestedPath) + Len(Groups(Slot)) + 1
        If WorkLeft < 0 Then Return -1
        If Groups(Slot) = "*" OrElse RequestedPath = Groups(Slot) Then Return Slot
        If Right(Groups(Slot), 1) = "/" OrElse Right(Groups(Slot), 1) = Chr(92) Then
            If Left(RequestedPath, Len(Groups(Slot))) = Groups(Slot) Then Return Slot
        End If
    Next Slot
    ' An unclassified include is a run boundary unless a fallback was explicit.
    Return -1
End Function

Private Function IncludeOrderLess(ByVal Rank As Integer, ByRef RequestedPath As String, ByRef Previous As IncludeOrderEntry, _
    ByRef WorkLeft As LongInt) As Integer
    WorkLeft -= Len(RequestedPath) + Len(Previous.RequestedPath) + 1
    If Rank <> Previous.GroupRank Then Return Rank < Previous.GroupRank
    Return RequestedPath < Previous.RequestedPath
End Function

' -------------------------------------------------------------------------
' Closed source-owned event journals
' -------------------------------------------------------------------------

Private Function IncludeOrderKey(ByRef KeyText As String, ByRef Kind As String, ByRef SourceId As LongInt, _
    ByRef Ordinal As LongInt) As Integer
    If Left(KeyText, 14) <> "include-order-" Then Return 0
    If Len(KeyText) > 112 Then Return -1
    Dim As String Parts = KeyText
    For Position As Integer = 1 To Len(Parts)
        If Mid(Parts, Position, 1) = ":" Then Mid(Parts, Position, 1) = Chr(9)
    Next Position
    Kind = FblintTsvField(Parts, 0): Ordinal = 0
    If Schema20Choice(Kind, "|include-order-close|include-order-request|include-order-event|include-order-barrier|") = 0 Then Return -1
    Dim As Integer Expected = IIf(Kind = "include-order-close", 2, 3)
    If FblintTsvFieldCount(Parts) <> Expected OrElse AssignmentInputDecimal(FblintTsvField(Parts, 1), 1, SourceId) = 0 Then Return -1
    If Expected = 3 Then
        If AssignmentInputDecimal(FblintTsvField(Parts, 2), 1, Ordinal) = 0 Then Return -1
    End If
    Return 1
End Function

Private Function IncludeOrderProperty(ByRef Source As IncludeNameSource, ByRef Kind As String, ByVal Ordinal As LongInt = 0) As LongInt
    Dim As String KeyText = "include-order-" + Kind + ":" + LTrim(Str(Source.Identity))
    If Ordinal > 0 Then KeyText += ":" + LTrim(Str(Ordinal))
    Return Schema27Find("K", "symbol", Source.OwnerIdentity, KeyText)
End Function

Private Function IncludeOrderInputs(Sources() As IncludeNameSource, Heads() As Integer, ByVal SourceCount As Integer, _
    States() As IncludeOrderSource, NextRequests() As Long, ByRef PathBytes As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3), Kind
        Dim As LongInt SourceId, Ordinal
        Dim As Integer KeyResult = IncludeOrderKey(KeyText, Kind, SourceId, Ordinal)
        If KeyResult < 0 Then FailureText = "invalid include ordering property key": Return 0
        If KeyResult > 0 Then
            Dim As Integer Slot = IncludeNameFind(Sources(), Heads(), SourceId, WorkLeft)
            If Slot = 0 Then FailureText = "include ordering source is unavailable": Return 0
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 2) <> Sources(Slot).OwnerIdentity OrElse _
               Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(Sources(Slot).RowIndex).ModuleOrdinal Then
                FailureText = "include ordering property owner disagrees": Return 0
            End If
            States(Slot).Properties += 1
            If Kind = "include-order-close" Then
                If States(Slot).CloseRow Then FailureText = "duplicate include ordering close": Return 0
                States(Slot).CloseRow = RowIndex
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("INC")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As Integer Slot = IncludeNameFind(Sources(), Heads(), Schema27Number(RowIndex, 2), WorkLeft)
        If Slot = 0 OrElse Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(Sources(Slot).RowIndex).ModuleOrdinal Then
            FailureText = "include ordering request has no source owner": Return 0
        End If
        With States(Slot)
            .Requests += 1
            If .FirstRequest = 0 Then .FirstRequest = RowIndex Else NextRequests(.LastRequest) = CLng(RowIndex)
            .LastRequest = RowIndex
        End With
        Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(Sources(Slot).RowIndex, 3))
        PathBytes += Len(Schema27Value(FileRow, 2)) + Len(Schema27Value(RowIndex, 3))
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As Integer = 1 To SourceCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With States(Slot)
            Dim As String Payload = Schema27Value(.CloseRow, 4)
            Dim As LongInt Requests, Phases, Events
            If .CloseRow = 0 OrElse FblintTsvFieldCount(Payload) <> 3 OrElse _
               AssignmentInputDecimal(FblintTsvField(Payload, 0), 0, Requests) = 0 OrElse _
               AssignmentInputDecimal(FblintTsvField(Payload, 1), 0, Phases) = 0 OrElse _
               AssignmentInputDecimal(FblintTsvField(Payload, 2), 0, Events) = 0 OrElse _
               Requests <> .Requests OrElse Requests <> Sources(Slot).ExpectedRequests OrElse Phases > Requests OrElse _
               Events <> Requests + Phases OrElse .Properties <> 1 + Requests + Phases + Events Then
                FailureText = "include ordering source journal is not closed": Return 0
            End If
            .Phases = Phases: .Events = Events
            Dim As LongInt SeenRequests, SeenPhases
            Dim As Integer LastWasRequest
            For EventIndex As LongInt = 1 To Events
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                Dim As LongInt EventRow = IncludeOrderProperty(Sources(Slot), "event", EventIndex)
                Dim As String Target = Schema27Value(EventRow, 4)
                If Left(Target, 8) = "request:" Then
                    SeenRequests += 1
                    LastWasRequest = -1
                    If Target <> "request:" + LTrim(Str(SeenRequests)) Then FailureText = "include ordering request event disagrees": Return 0
                    Dim As LongInt RequestRow = IncludeOrderProperty(Sources(Slot), "request", SeenRequests)
                    Dim As String RequestText = Schema27Value(RequestRow, 4)
                    Dim As LongInt PhaseValue, EventValue, MacroValue
                    If RequestRow = 0 OrElse FblintTsvFieldCount(RequestText) <> 3 OrElse _
                       AssignmentInputDecimal(FblintTsvField(RequestText, 0), 0, PhaseValue) = 0 OrElse _
                       AssignmentInputDecimal(FblintTsvField(RequestText, 1), 1, EventValue) = 0 OrElse _
                       AssignmentInputDecimal(FblintTsvField(RequestText, 2), 0, MacroValue) = 0 OrElse _
                       MacroValue > 1 OrElse PhaseValue <> SeenPhases OrElse EventValue <> EventIndex Then
                        FailureText = "include ordering request snapshot disagrees": Return 0
                    End If
                ElseIf Left(Target, 8) = "barrier:" Then
                    SeenPhases += 1
                    If LastWasRequest = 0 OrElse Target <> "barrier:" + LTrim(Str(SeenPhases)) Then FailureText = "include ordering barrier event disagrees": Return 0
                    LastWasRequest = 0
                    Dim As LongInt BarrierRow = IncludeOrderProperty(Sources(Slot), "barrier", SeenPhases)
                    If BarrierRow = 0 OrElse Schema20Choice(Schema27Value(BarrierRow, 4), "|statement|directive|") = 0 Then
                        FailureText = "include ordering barrier is unavailable": Return 0
                    End If
                Else
                    FailureText = "include ordering event is unavailable": Return 0
                End If
            Next EventIndex
            If SeenRequests <> Requests OrElse SeenPhases <> Phases Then FailureText = "include ordering journal totals disagree": Return 0
        End With
    Next Slot
    Return -1
End Function

' -------------------------------------------------------------------------
' Adjacent physical runs and their first misplaced request
' -------------------------------------------------------------------------

Sub RunIncludeOrderChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-INC-026"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "include-policy") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse Schema27FactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: include ordering requires complete native facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "counted-include-requests") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "include-order-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "macro-reference-origins") = 0 Then
            RecordAnalysisFailure "fb-linter: include ordering requires native request, order and origin facts for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = INCLUDE_NAME_WORK_LIMIT, SourceTotal = Schema27Count("SRC"), RequestTotal = Schema27Count("INC")
    If SourceTotal < 1 OrElse SourceTotal > INCLUDE_NAME_SOURCE_LIMIT OrElse RequestTotal > INCLUDE_NAME_FINDING_LIMIT Then
        RecordAnalysisFailure "fb-linter: include ordering source/request limit exceeded": Exit Sub
    End If
    Dim As String FailureText, Groups(), SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer GroupCount, Heads(0 To INCLUDE_NAME_BUCKETS - 1), SourceCount, FileCount
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount, PathBytes
    If IncludeOrderGroups(Options.IncludeOrderGroups, Groups(), GroupCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText: Exit Sub
    End If
    Dim As IncludeNameSource Sources()
    Dim As IncludeOrderSource States()
    Dim As Long NextRequests()
    ReDim Sources(0 To SourceTotal), States(0 To SourceTotal), NextRequests(0 To Schema27RowCount)
    If UBound(Sources) <> SourceTotal OrElse UBound(States) <> SourceTotal OrElse UBound(NextRequests) <> Schema27RowCount OrElse _
       @Sources(0) = 0 OrElse @States(0) = 0 OrElse @NextRequests(0) = 0 Then
        RecordAnalysisFailure "fb-linter: include ordering source allocation failed": Exit Sub
    End If
    If IncludeNameSources(Sources(), Heads(), SourceCount, WorkLeft) = 0 Then FailureText = "include ordering request counts unavailable"
    If Len(FailureText) = 0 Then IncludeOrderInputs Sources(), Heads(), SourceCount, States(), NextRequests(), PathBytes, WorkLeft, FailureText
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    ' Bound retained path copies and all request/source tables before allocating
    ' the largest two arrays. The shared schema reader retains the originals.
    Dim As LongInt ScratchBytes = ByteCount + 2 * PathBytes + (RequestTotal + 1) * (SizeOf(IncludeOrderEntry) + SizeOf(FormalSpanFinding)) + _
        (SourceTotal + 1) * (SizeOf(IncludeNameSource) + SizeOf(IncludeOrderSource)) + (CLngInt(Schema27RowCount) + 1) * SizeOf(Long)
    If ScratchBytes > INCLUDE_ORDER_MEMORY_LIMIT Then FailureText = "include ordering scratch limit exceeded"
    If Len(FailureText) OrElse WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As IncludeOrderEntry Prefix()
    Dim As FormalSpanFinding Pending()
    ReDim Prefix(0 To RequestTotal), Pending(0 To RequestTotal)
    If UBound(Prefix) <> RequestTotal OrElse UBound(Pending) <> RequestTotal OrElse @Prefix(0) = 0 OrElse @Pending(0) = 0 Then
        RecordAnalysisFailure "fb-linter: include ordering run allocation failed": Exit Sub
    End If
    Dim As LongInt PendingCount
    For SourceSlot As Integer = 1 To SourceCount
        Dim As LongInt RowIndex = States(SourceSlot).FirstRequest, RequestOrdinal, PrefixCount, PreviousPhase = -1, PreviousEndLine = -1
        Dim As Integer HasWarning, HasPrevious
        Dim As FormalSpanFinding WarningSite
        Do
            WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit Do
            Dim As Integer NewRun = -1, Eligible
            Dim As LongInt PhaseValue, EndLine
            Dim As String RequestedPath
            Dim As FormalSpanFinding Site
            Dim As Integer RankValue = -1
            If RowIndex > 0 Then
                RequestOrdinal += 1
                Dim As LongInt RequestRow = IncludeOrderProperty(Sources(SourceSlot), "request", RequestOrdinal)
                Dim As String Payload = Schema27Value(RequestRow, 4), IdentityText = Schema27Value(RowIndex, 1)
                PhaseValue = ValLng(FblintTsvField(Payload, 0))
                Dim As LongInt MacroFlag = ValLng(FblintTsvField(Payload, 2))
                Dim As LongInt OriginRow = Schema27Find("K", "symbol", Sources(SourceSlot).OwnerIdentity, "include-request-origin:" + IdentityText)
                Dim As String OriginText = Schema27Value(OriginRow, 4), OutcomeText = Schema27Value(RowIndex, 5)
                If Schema20Choice(OriginText, "|source|compiler|") = 0 OrElse Schema20Choice(OutcomeText, "|opened|include-once|pragma-once|") = 0 OrElse _
                   Schema27Rows(OriginRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then
                    FailureText = "include ordering request origin/outcome unavailable": Exit Do
                End If
                Dim As LongInt LocationRow = Schema27Find("LOC", "include", IdentityText, "directive")
                If OriginText = "compiler" Then
                    If MacroFlag OrElse Schema27Number(RowIndex, 6) OrElse Len(Schema27Value(RowIndex, 7)) OrElse _
                       Schema27Number(RowIndex, 8) OrElse Schema27Number(RowIndex, 9) OrElse Schema27Number(RowIndex, 10) OrElse _
                       Schema27Number(RowIndex, 11) OrElse LocationRow OrElse Schema27Find("LOC", "include", IdentityText, "invocation") Then
                        FailureText = "include ordering compiler origin contradicts physical source": Exit Do
                    End If
                Else
                    If PreferredIncludeSite(RowIndex, Site, SourceBytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    Dim As Integer HasLiteralLocation = (Schema27Value(LocationRow, 11) = "mapped")
                    If (MacroFlag = 0 AndAlso HasLiteralLocation = 0) OrElse (MacroFlag <> 0 AndAlso HasLiteralLocation <> 0) Then
                        FailureText = "include ordering macro origin contradicts its physical receipt": Exit Do
                    End If
                    RequestedPath = Schema27Value(RowIndex, 3)
                    RankValue = IncludeOrderRank(RequestedPath, Groups(), GroupCount, WorkLeft)
                    If Schema27Value(LocationRow, 11) = "mapped" Then EndLine = Schema27Number(LocationRow, 7)
                    Eligible = (MacroFlag = 0 AndAlso RankValue >= 0 AndAlso EndLine = Site.LineNumber)
                End If
                NewRun = (Eligible = 0 OrElse HasPrevious = 0 OrElse PhaseValue <> PreviousPhase OrElse Site.LineNumber <> PreviousEndLine + 1)
            End If
            If NewRun Then
                If HasWarning Then Pending(PendingCount) = WarningSite: PendingCount += 1
                For Slot As LongInt = 0 To PrefixCount - 1
                    WorkLeft -= 1: Prefix(Slot).RequestedPath = "": Prefix(Slot).Site.Path = ""
                Next Slot
                PrefixCount = 0: HasWarning = 0: WarningSite.Path = "": HasPrevious = 0
            End If
            If RowIndex = 0 Then Exit Do
            If Eligible Then
                ' The retained prefix is sorted. On an inversion, binary search
                ' for the first entry greater than the new key, then shrink the
                ' prefix. Later smaller keys can move that first mismatch left.
                ' This finds the first changed position without sorting strings
                ' or storing a second permutation of the complete include run.
                If PrefixCount > 0 AndAlso IncludeOrderLess(RankValue, RequestedPath, Prefix(PrefixCount - 1), WorkLeft) Then
                    Dim As LongInt Low = 0, High = PrefixCount
                    Do While Low < High
                        Dim As LongInt Middle = Low + (High - Low) \ 2
                        If IncludeOrderLess(RankValue, RequestedPath, Prefix(Middle), WorkLeft) Then High = Middle Else Low = Middle + 1
                    Loop
                    WarningSite = Prefix(Low).Site: HasWarning = -1
                    For Slot As LongInt = Low To PrefixCount - 1
                        WorkLeft -= 1: Prefix(Slot).RequestedPath = "": Prefix(Slot).Site.Path = ""
                    Next Slot
                    PrefixCount = Low
                ElseIf HasWarning = 0 Then
                    Prefix(PrefixCount).RequestedPath = RequestedPath: Prefix(PrefixCount).GroupRank = RankValue
                    Prefix(PrefixCount).Site = Site: PrefixCount += 1
                End If
                HasPrevious = -1: PreviousPhase = PhaseValue: PreviousEndLine = EndLine
            End If
            RowIndex = NextRequests(RowIndex)
        Loop
        If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
    Next SourceSlot
    If WorkLeft < 0 Then FailureText = "include ordering work budget exceeded"
    FileCount = 0: ByteCount = 0
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "Include block is not ordered by native requested path and configured groups. Review header dependencies; no automatic reorder."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: include ordering publication limit exceeded": Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText, "include-policy"
    Next Slot
End Sub

#EndIf
' end of fb_linter_include_order.bi
