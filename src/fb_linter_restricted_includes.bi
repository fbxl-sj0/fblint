' Project: fb-linter SDK include restrictions
' File: fb_linter_restricted_includes.bi
' Purpose: Apply explicit SDK allowlists to compiler-resolved physical headers.
' Responsibilities: Host directory identity, counted requests and atomic advice.
' This file intentionally does NOT guess SDK paths or remove include directives.
#Ifndef FB_LINTER_RESTRICTED_INCLUDES_BI
#Define FB_LINTER_RESTRICTED_INCLUDES_BI

Const RESTRICTED_INCLUDE_LIST_LIMIT As Integer = 128
Const RESTRICTED_INCLUDE_MEMORY_LIMIT As LongInt = 128ll * 1024 * 1024
Const RESTRICTED_INCLUDE_TARGET_LIMIT As Integer = 100000
Const RESTRICTED_INCLUDE_BUCKETS As Integer = 8191

Type RestrictedIncludeRoot
    RequestedPath As String
    CanonicalPath As String
    PrefixKey As String
End Type

Type RestrictedIncludeTarget
    ResolvedPath As String
    CanonicalPath As String
    PathKey As String
    NextSlot As Integer
End Type

Type RestrictedIncludeFinding
    Site As FormalSpanFinding
    TargetSlot As Integer
    RootSlot As Integer
    RequestRow As LongInt
End Type

' -------------------------------------------------------------------------
' Bounded host path and project allowlist configuration
' -------------------------------------------------------------------------

Private Function RestrictedIncludeSlashes(ByVal PathText As String) As String
#Ifdef __FB_WIN32__
    For Position As Integer = 1 To Len(PathText)
        If Mid(PathText, Position, 1) = Chr(92) Then Mid(PathText, Position, 1) = "/"
    Next Position
#EndIf
    Return PathText
End Function

Private Function RestrictedIncludePathKey(ByRef CanonicalPath As String) As String
    Return RestrictedIncludeSlashes(NativeIncludeCanonicalKey(CanonicalPath))
End Function

Private Function RestrictedIncludeAbsolute(ByRef PathText As String) As Integer
#Ifdef __FB_WIN32__
    If Left(PathText, 2) = Chr(92) + Chr(92) OrElse Left(PathText, 2) = "//" Then Return -1
    If Len(PathText) < 3 Then Return 0
    Dim As String DriveLetter = UCase(Left(PathText, 1))
    Return DriveLetter >= "A" AndAlso DriveLetter <= "Z" AndAlso Mid(PathText, 2, 1) = ":" AndAlso _
        (Mid(PathText, 3, 1) = "/" OrElse Mid(PathText, 3, 1) = Chr(92))
#Else
    Return Left(PathText, 1) = "/"
#EndIf
End Function

Private Function RestrictedIncludeList(ByRef ValueText As String, Entries() As String, ByRef Count As Integer, _
    ByRef FailureText As String) As Integer
    ReDim Entries(0 To RESTRICTED_INCLUDE_LIST_LIMIT - 1): Count = 0
    If Len(ValueText) > 32768 Then FailureText = "SDK include policy exceeds its input limit": Return 0
    For Position As Integer = 1 To Len(ValueText)
        If Asc(ValueText, Position) < 32 OrElse Asc(ValueText, Position) = 127 Then
            FailureText = "SDK include policy contains a control character": Return 0
        End If
    Next Position
    If Len(ValueText) = 0 Then Return -1
    Dim As Integer First = 1
    Do
        Dim As Integer Last = InStr(First, ValueText, ";")
        If Last = 0 Then Last = Len(ValueText) + 1
        Dim As String Piece = Trim(Mid(ValueText, First, Last - First))
        If Len(Piece) = 0 OrElse Len(Piece) > 4096 OrElse Count >= RESTRICTED_INCLUDE_LIST_LIMIT Then
            FailureText = "SDK include policy count or entry length is invalid": Return 0
        End If
        For Previous As Integer = 0 To Count - 1
            If Entries(Previous) = Piece Then FailureText = "duplicate SDK include policy entry": Return 0
        Next Previous
        Entries(Count) = Piece: Count += 1
        If Last > Len(ValueText) Then Exit Do
        First = Last + 1
    Loop
    Return -1
End Function

Private Function RestrictedIncludeRoots(ByRef ValueText As String, Roots() As RestrictedIncludeRoot, ByRef Count As Integer, _
    ByRef FailureText As String) As Integer
    Dim As String Entries()
    If RestrictedIncludeList(ValueText, Entries(), Count, FailureText) = 0 Then Return 0
    ReDim Roots(0 To RESTRICTED_INCLUDE_LIST_LIMIT - 1)
    For Slot As Integer = 0 To Count - 1
        If RestrictedIncludeAbsolute(Entries(Slot)) = 0 Then FailureText = "restricted SDK roots require absolute host directory paths": Return 0
        Dim As String CanonicalPath = NativeIncludeCanonicalPath(Entries(Slot), FailureText, -1)
        If Len(FailureText) Then Return 0
        Roots(Slot).RequestedPath = Entries(Slot)
        Roots(Slot).CanonicalPath = CanonicalPath
        Roots(Slot).PrefixKey = RestrictedIncludePathKey(CanonicalPath)
        If Right(Roots(Slot).PrefixKey, 1) <> "/" Then Roots(Slot).PrefixKey += "/"
        For Previous As Integer = 0 To Slot - 1
            If Roots(Previous).PrefixKey = Roots(Slot).PrefixKey Then FailureText = "duplicate physical SDK include root": Return 0
        Next Previous
    Next Slot
    Return -1
End Function

Function ParseRestrictedIncludeRoots(ByRef OptionName As String, ByRef ValueText As String) As String
    Dim As RestrictedIncludeRoot Roots()
    Dim As Integer Count
    Dim As String FailureText
    If RestrictedIncludeRoots(ValueText, Roots(), Count, FailureText) = 0 Then
        Print "fb-linter: "; OptionName; ": "; FailureText: End 2
    End If
    Return ValueText
End Function

Function ParseAllowedSdkIncludes(ByRef OptionName As String, ByRef ValueText As String) As String
    Dim As String Entries(), FailureText
    Dim As Integer Count
    If RestrictedIncludeList(ValueText, Entries(), Count, FailureText) = 0 Then
        Print "fb-linter: "; OptionName; ": "; FailureText: End 2
    End If
    For Slot As Integer = 0 To Count - 1
        If Entries(Slot) = "!" Then Print "fb-linter: "; OptionName; ": empty negated SDK include pattern": End 2
    Next Slot
    Return ValueText
End Function

' A star can consume any number of native path bytes, including separators.
' Retain one retry point and spend work for every comparison. Later matching
' entries override earlier ones; ! excludes an otherwise allowed header.
Private Function RestrictedIncludeGlob(ByRef PathText As String, ByRef PatternText As String, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As Integer PathPosition = 1, PatternPosition = 1, StarPosition, RetryPosition
    Do While PathPosition <= Len(PathText)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If PatternPosition <= Len(PatternText) Then
            Dim As String PatternByte = Mid(PatternText, PatternPosition, 1)
            If PatternByte = "?" OrElse PatternByte = Mid(PathText, PathPosition, 1) Then
                PathPosition += 1: PatternPosition += 1: Continue Do
            End If
            If PatternByte = "*" Then
                StarPosition = PatternPosition: PatternPosition += 1: RetryPosition = PathPosition: Continue Do
            End If
        End If
        If StarPosition = 0 Then Return 0
        RetryPosition += 1: PathPosition = RetryPosition: PatternPosition = StarPosition + 1
    Loop
    Do While PatternPosition <= Len(PatternText)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Mid(PatternText, PatternPosition, 1) <> "*" Then Return 0
        PatternPosition += 1
    Loop
    Return -1
End Function

Private Function RestrictedIncludeAllowed(ByRef RelativePath As String, Patterns() As String, ByVal Count As Integer, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As String PathKey = RelativePath
#Ifdef __FB_WIN32__
    PathKey = UCase(PathKey)
#EndIf
    Dim As Integer Allowed
    For Slot As Integer = 0 To Count - 1
        Dim As String PatternText = RestrictedIncludeSlashes(Patterns(Slot))
        Dim As Integer Negated = (Left(PatternText, 1) = "!")
        If Negated Then PatternText = Mid(PatternText, 2)
#Ifdef __FB_WIN32__
        PatternText = UCase(PatternText)
#EndIf
        If RestrictedIncludeGlob(PathKey, PatternText, WorkLeft) Then Allowed = (Negated = 0)
        If WorkLeft < 0 Then Exit For
    Next Slot
    Return Allowed
End Function

' -------------------------------------------------------------------------
' Canonical file targets, cached within one serial model invocation
' -------------------------------------------------------------------------

Private Function RestrictedIncludeTargetSlot(ByRef ResolvedPath As String, Targets() As RestrictedIncludeTarget, _
    Heads() As Integer, ByRef Count As Integer, ByRef ScratchBytes As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As UInteger HashValue
    For Position As Integer = 1 To Len(ResolvedPath)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        HashValue = (HashValue * 131u + CUInt(Asc(ResolvedPath, Position))) Mod RESTRICTED_INCLUDE_BUCKETS
    Next Position
    Dim As Integer Slot = Heads(HashValue)
    Do While Slot > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Targets(Slot).ResolvedPath = ResolvedPath Then Return Slot
        Slot = Targets(Slot).NextSlot
    Loop
    If Count >= UBound(Targets) Then FailureText = "SDK include target limit exceeded": Return 0
    Dim As String CanonicalPath = NativeIncludeCanonicalPath(ResolvedPath, FailureText)
    If Len(FailureText) Then Return 0
    Dim As String PathKey = RestrictedIncludePathKey(CanonicalPath)
    ScratchBytes += Len(ResolvedPath) + Len(CanonicalPath) + Len(PathKey)
    If ScratchBytes > RESTRICTED_INCLUDE_MEMORY_LIMIT Then FailureText = "SDK include target storage exceeds its limit": Return 0
    Count += 1
    Targets(Count).ResolvedPath = ResolvedPath: Targets(Count).CanonicalPath = RestrictedIncludeSlashes(CanonicalPath)
    Targets(Count).PathKey = PathKey: Targets(Count).NextSlot = Heads(HashValue): Heads(HashValue) = Count
    Return Count
End Function

Private Function RestrictedIncludeRootSlot(ByRef PathKey As String, Roots() As RestrictedIncludeRoot, ByVal Count As Integer, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As Integer Best = -1, BestLength
    For Slot As Integer = 0 To Count - 1
        WorkLeft -= Len(PathKey) + Len(Roots(Slot).PrefixKey) + 1
        If WorkLeft < 0 Then Return -1
        Dim As Integer PrefixLength = Len(Roots(Slot).PrefixKey)
        If PrefixLength > BestLength AndAlso Left(PathKey, PrefixLength) = Roots(Slot).PrefixKey Then Best = Slot: BestLength = PrefixLength
    Next Slot
    Return Best
End Function

' -------------------------------------------------------------------------
' Complete native request proof and atomic project advice
' -------------------------------------------------------------------------

Sub RunRestrictedIncludeChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-INC-027"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse Len(Options.RestrictedIncludeRoots) = 0 OrElse _
       RuleIsEnabled(RuleId, "include-policy") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse Schema27FactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: SDK include restrictions require complete native facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "counted-include-requests") = 0 Then
            RecordAnalysisFailure "fb-linter: SDK include restrictions require counted requests for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt SourceTotal = Schema27Count("SRC"), RequestTotal = Schema27Count("INC"), WorkLeft = INCLUDE_NAME_WORK_LIMIT
    If SourceTotal < 1 OrElse SourceTotal > INCLUDE_NAME_SOURCE_LIMIT OrElse RequestTotal > RESTRICTED_INCLUDE_TARGET_LIMIT Then
        RecordAnalysisFailure "fb-linter: SDK include source/request limit exceeded": Exit Sub
    End If
    Dim As String FailureText, Patterns(), SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As RestrictedIncludeRoot Roots()
    Dim As Integer RootCount, PatternCount, SourceCount, FileCount, TargetCount, PendingCount
    If RestrictedIncludeRoots(Options.RestrictedIncludeRoots, Roots(), RootCount, FailureText) = 0 OrElse _
       RestrictedIncludeList(Options.AllowedSdkIncludes, Patterns(), PatternCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText: Exit Sub
    End If
    Dim As IncludeNameSource Sources()
    Dim As RestrictedIncludeTarget Targets()
    Dim As RestrictedIncludeFinding Pending()
    ReDim Sources(0 To SourceTotal), Targets(0 To RequestTotal), Pending(0 To RequestTotal)
    If @Sources(0) = 0 OrElse @Targets(0) = 0 OrElse @Pending(0) = 0 OrElse _
       UBound(Sources) <> SourceTotal OrElse UBound(Targets) <> RequestTotal OrElse UBound(Pending) <> RequestTotal Then
        RecordAnalysisFailure "fb-linter: SDK include storage allocation failed": Exit Sub
    End If
    Dim As Integer SourceHeads(0 To INCLUDE_NAME_BUCKETS - 1), TargetHeads(0 To RESTRICTED_INCLUDE_BUCKETS - 1)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    If IncludeNameSources(Sources(), SourceHeads(), SourceCount, WorkLeft) = 0 Then FailureText = "SDK include source closure unavailable"
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As LongInt ScratchBytes = ByteCount + (SourceTotal + 1) * SizeOf(IncludeNameSource) + _
        (RequestTotal + 1) * (SizeOf(RestrictedIncludeTarget) + SizeOf(RestrictedIncludeFinding))
    If ScratchBytes > RESTRICTED_INCLUDE_MEMORY_LIMIT Then FailureText = "SDK include scratch limit exceeded"
    Dim As LongInt RowIndex = Schema27First("INC")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As Integer SourceSlot = IncludeNameFind(Sources(), SourceHeads(), Schema27Number(RowIndex, 2), WorkLeft)
        If SourceSlot = 0 Then FailureText = "SDK include request has no source occurrence": Exit Do
        With Sources(SourceSlot)
            .SeenRequests += 1
            If .SeenRequests > .ExpectedRequests OrElse Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(.RowIndex).ModuleOrdinal Then
                FailureText = "SDK include request count disagrees": Exit Do
            End If
            Dim As String IdentityText = Schema27Value(RowIndex, 1)
            Dim As LongInt OriginRow = Schema27Find("K", "symbol", .OwnerIdentity, "include-request-origin:" + IdentityText)
            Dim As String OriginText = Schema27Value(OriginRow, 4), OutcomeText = Schema27Value(RowIndex, 5)
            If OriginRow = 0 OrElse Schema20Choice(OriginText, "|source|compiler|") = 0 OrElse _
               Schema27Rows(OriginRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               Schema20Choice(OutcomeText, "|opened|include-once|pragma-once|") = 0 Then
                FailureText = "SDK include request origin/outcome unavailable": Exit Do
            End If
            Dim As Integer TargetSlot = RestrictedIncludeTargetSlot(Schema27Value(RowIndex, 4), Targets(), TargetHeads(), TargetCount, ScratchBytes, WorkLeft, FailureText)
            If TargetSlot = 0 Then Exit Do
            If OriginText = "compiler" Then
                If Schema27Number(RowIndex, 6) OrElse Len(Schema27Value(RowIndex, 7)) OrElse Schema27Number(RowIndex, 8) OrElse _
                   Schema27Number(RowIndex, 9) OrElse Schema27Number(RowIndex, 10) OrElse Schema27Number(RowIndex, 11) OrElse _
                   Schema27Find("LOC", "include", IdentityText, "directive") OrElse Schema27Find("LOC", "include", IdentityText, "invocation") Then
                    FailureText = "SDK compiler preinclude contradicts physical source": Exit Do
                End If
            Else
                Dim As FormalSpanFinding Site
                If PreferredIncludeSite(RowIndex, Site, SourceBytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                Dim As Integer RootSlot = RestrictedIncludeRootSlot(Targets(TargetSlot).PathKey, Roots(), RootCount, WorkLeft)
                If RootSlot >= 0 Then
                    Dim As String RelativePath = Mid(Targets(TargetSlot).CanonicalPath, Len(Roots(RootSlot).PrefixKey) + 1)
                    If RestrictedIncludeAllowed(RelativePath, Patterns(), PatternCount, WorkLeft) = 0 Then
                        Pending(PendingCount).Site = Site: Pending(PendingCount).TargetSlot = TargetSlot
                        Pending(PendingCount).RootSlot = RootSlot: Pending(PendingCount).RequestRow = RowIndex
                        ScratchBytes += Len(Site.Path)
                        If ScratchBytes > RESTRICTED_INCLUDE_MEMORY_LIMIT Then FailureText = "SDK include finding storage exceeds its limit": Exit Do
                        PendingCount += 1
                    End If
                End If
            End If
        End With
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As Integer = 1 To SourceCount
        If Sources(Slot).SeenRequests <> Sources(Slot).ExpectedRequests Then FailureText = "SDK include request closure is incomplete": Exit For
    Next Slot
    For Slot As Integer = 1 To TargetCount
        If Len(FailureText) OrElse WorkLeft < 0 Then Exit For
        Dim As String CanonicalPath = NativeIncludeCanonicalPath(Targets(Slot).ResolvedPath, FailureText)
        If RestrictedIncludePathKey(CanonicalPath) <> Targets(Slot).PathKey Then FailureText = "SDK include target identity changed during analysis"
    Next Slot
    For Slot As Integer = 0 To RootCount - 1
        If Len(FailureText) OrElse WorkLeft < 0 Then Exit For
        Dim As String CanonicalPath = NativeIncludeCanonicalPath(Roots(Slot).RequestedPath, FailureText, -1)
        If RestrictedIncludePathKey(CanonicalPath) <> RestrictedIncludePathKey(Roots(Slot).CanonicalPath) Then FailureText = "SDK include root identity changed during analysis"
    Next Slot
    FileCount = 0: ByteCount = 0
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    If WorkLeft < 0 Then FailureText = "SDK include work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String Messages()
    ScratchBytes += (CLngInt(PendingCount) + 1) * SizeOf(String)
    If ScratchBytes > RESTRICTED_INCLUDE_MEMORY_LIMIT Then RecordAnalysisFailure "fb-linter: SDK include message storage exceeds its limit": Exit Sub
    ReDim Messages(0 To PendingCount)
    For Slot As Integer = 0 To PendingCount - 1
        Dim As String RelativePath = Mid(Targets(Pending(Slot).TargetSlot).CanonicalPath, Len(Roots(Pending(Slot).RootSlot).PrefixKey) + 1)
        WorkLeft -= Len(RelativePath) + Len(Schema27Value(Pending(Slot).RequestRow, 3)) + 1
        If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: SDK include message work limit exceeded": Exit Sub
        Dim As String MessageText = "SDK header '" + RelativePath + "' is outside the configured allowed includes (requested '" + _
            Schema27Value(Pending(Slot).RequestRow, 3) + "'). Review portability; no automatic removal."
        ScratchBytes += Len(MessageText)
        If ScratchBytes > RESTRICTED_INCLUDE_MEMORY_LIMIT Then RecordAnalysisFailure "fb-linter: SDK include message storage exceeds its limit": Exit Sub
        Messages(Slot) = MessageText
    Next Slot
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, RuleId, Messages(Slot)) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: SDK include publication limit exceeded": Exit Sub
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, RuleId, Messages(Slot), "include-policy"
    Next Slot
End Sub

#EndIf
' end of fb_linter_restricted_includes.bi
