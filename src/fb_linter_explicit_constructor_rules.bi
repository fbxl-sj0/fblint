' Project: fb-linter implicit conversion construction policy
' File: fb_linter_explicit_constructor_rules.bi
' Purpose: Report compiler-selected single-argument conversion construction.
' Responsibilities: Validate native constructor selections, distinguish written
'     construction, and publish fresh physical use sites.
' This file intentionally does NOT infer conversions from declaration spelling,
'     change interfaces, or rewrite source code.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_EXPLICIT_CONSTRUCTOR_RULES_BI
#Define FB_LINTER_EXPLICIT_CONSTRUCTOR_RULES_BI

Const EXPLICIT_CONSTRUCTOR_SITE_LIMIT As LongInt = 1000000

Type ExplicitConstructorSelection
    ObservationIndex As LongInt
    InputRow As LongInt
    InputOrdinal As LongInt
End Type

Type ExplicitConstructorFinding
    Site As FormalSpanFinding
    TargetId As LongInt
    MessageText As String
End Type

Function SemanticExplicitConstructorEnabled() As Integer
    Return (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-CTOR-006", "ctor"))
End Function

Private Function ExplicitConstructorKind(ByRef KindText As String) As Integer
    Select Case KindText
    Case "initializer-constructor", "argument-constructor", "return-constructor"
        Return -1
    End Select
    Return 0
End Function

' FreeBASIC has no EXPLICIT constructor modifier. The useful analogue is an
' actual implicit conversion selected by the compiler. A constructor qualifies
' when one argument is sufficient; optional trailing parameters do not make the
' conversion intentional. Copy construction is excluded independently.
Private Function ExplicitConstructorCandidate(ByVal TargetId As LongInt, ByVal TypeId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If TargetId < 1 OrElse TargetId > UBound(ContractSymbols) OrElse _
       TypeId < 1 OrElse TypeId > UBound(ContractSymbols) Then
        FailureText = "implicit conversion constructor identity is invalid": Return 0
    End If
    With ContractSymbols(TargetId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .ProcedureKind <> "constructor" OrElse _
           .OwnerId <> TypeId OrElse .ExplicitCount < 1 Then
            FailureText = "implicit conversion target is not a retained constructor": Return 0
        End If
        If TargetId = ContractSymbols(TypeId).CopyConstructorId OrElse _
           TargetId = ContractSymbols(TypeId).ConstCopyConstructorId Then Return 0
        Dim As LongInt ParameterSlot = .FirstParameter, ParameterCount, RequiredCount, FirstSymbol, Visits
        Do While ParameterSlot > 0
            WorkLeft -= 1: Visits += 1
            If WorkLeft < 0 OrElse ParameterSlot > ContractParameterCount OrElse Visits > .ExplicitCount Then
                FailureText = "conversion constructor parameter chain is invalid": Return 0
            End If
            With ContractParameters(ParameterSlot - 1)
                ParameterCount += 1
                If ParameterCount = 1 Then FirstSymbol = .SymbolId
                If .OptionalFlag = 0 Then RequiredCount += 1
                ParameterSlot = .NextParameter
            End With
        Loop
        If ParameterCount <> .ExplicitCount Then
            FailureText = "conversion constructor parameter count is incomplete": Return 0
        End If
        If .ExplicitCount = 1 AndAlso FirstSymbol > 0 AndAlso FirstSymbol <= UBound(ContractSymbols) AndAlso _
           ContractSymbols(FirstSymbol).SubTypeId = TypeId Then Return 0
        Return (RequiredCount <= 1)
    End With
End Function

Private Function ExplicitConstructorWritten(ByRef Observation As StaticConstructionObservation, _
    Inputs() As TemporaryConstructionInput, ByVal InputCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    For Slot As LongInt = 0 To InputCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "explicit construction comparison budget exceeded": Return 0
        With Inputs(Slot)
            If .TypeId = Observation.TypeId AndAlso .StatementRow = Observation.StatementRow AndAlso _
               .SourceRow = Observation.SourceRow AndAlso .MacroId = Observation.MacroId Then Return -1
        End With
    Next Slot
    Return 0
End Function

Private Function ExplicitConstructorLineBytes(ByRef SourceText As String, ByVal WantedLine As LongInt, _
    ByRef LineBytes As LongInt, ByRef WorkLeft As LongInt) As Integer
    If WantedLine < 1 Then Return 0
    Dim As LongInt CurrentLine = 1, LineStart, Position = 1
    Do While Position <= Len(SourceText) AndAlso CurrentLine < WantedLine
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Asc(SourceText, Position) = 10 Then CurrentLine += 1: LineStart = Position
        Position += 1
    Loop
    If CurrentLine <> WantedLine Then Return 0
    Position = LineStart + 1
    Do While Position <= Len(SourceText)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As Integer ByteValue = Asc(SourceText, Position)
        If ByteValue = 10 OrElse ByteValue = 13 Then Exit Do
        Position += 1
    Loop
    LineBytes = Position - LineStart - 1
    Return -1
End Function

' Argument conversions currently retain an exact I-row range but no separate
' implicit-call coordinate. This fallback accepts only a fresh verified FILE
' and proves both physical line lengths before publishing that compiler range.
Private Function ExplicitConstructorInputSite(ByVal InputRow As LongInt, ByRef Site As FormalSpanFinding, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If InputRow < 1 OrElse Schema27Value(InputRow, 5) <> "1" Then
        FailureText = "implicit conversion input has no physical range": Return 0
    End If
    Dim As String InputPath = Schema27Value(InputRow, 6), InputKey = ProjectIndexPathKey(InputPath)
    Dim As Integer FileSlot = 1
    Do While FileSlot <= FileCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "implicit conversion source budget exceeded": Return 0
        If ProjectIndexPathKey(Schema27Value(VerifiedFiles(FileSlot), 2)) = InputKey Then Exit Do
        FileSlot += 1
    Loop
    If Len(InputKey) = 0 OrElse FileSlot > FileCount Then
        FailureText = "implicit conversion source is unavailable": Return 0
    End If
    Dim As LongInt StartLine = Schema27Number(InputRow, 7), StartColumn = Schema27Number(InputRow, 8)
    Dim As LongInt EndLine = Schema27Number(InputRow, 9), EndColumn = Schema27Number(InputRow, 10)
    Dim As LongInt StartBytes, EndBytes
    If StartLine < 1 OrElse EndLine < StartLine OrElse StartColumn < 0 OrElse EndColumn < 0 OrElse _
       ExplicitConstructorLineBytes(SourceBytes(FileSlot), StartLine, StartBytes, WorkLeft) = 0 OrElse _
       ExplicitConstructorLineBytes(SourceBytes(FileSlot), EndLine, EndBytes, WorkLeft) = 0 OrElse _
       StartColumn >= StartBytes OrElse EndColumn > EndBytes OrElse _
       (StartLine = EndLine AndAlso EndColumn <= StartColumn) Then
        FailureText = "implicit conversion input range is invalid": Return 0
    End If
    Site.Path = Schema27Value(VerifiedFiles(FileSlot), 2)
    Site.LineNumber = CInt(StartLine): Site.ColumnNumber = CInt(StartColumn + 1)
    Return -1
End Function

Private Function ExplicitConstructorDuplicate(Pending() As ExplicitConstructorFinding, _
    ByVal PendingCount As LongInt, ByRef Candidate As ExplicitConstructorFinding, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    For Slot As LongInt = 0 To PendingCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "implicit conversion deduplication budget exceeded": Return 0
        With Pending(Slot)
            If .TargetId = Candidate.TargetId AndAlso .Site.LineNumber = Candidate.Site.LineNumber AndAlso _
               .Site.ColumnNumber = Candidate.Site.ColumnNumber AndAlso _
               ProjectIndexPathKey(.Site.Path) = ProjectIndexPathKey(Candidate.Site.Path) Then Return -1
        End With
    Next Slot
    Return 0
End Function

Sub RunExplicitConstructorChecks(ByRef RootPath As String)
    If SemanticExplicitConstructorEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If FileExtensionLower(RootPath) <> ".bas" AndAlso Len(Options.SemanticRoot) = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: explicit constructor policy requires a completed compiler model for " + RootPath
        Exit Sub
    End If
    Dim As String FailureText
    Dim As LongInt WorkLeft = FormalSpanWorkBudget()
    Dim As StaticConstructionObservation Observations()
    ReDim Observations(0 To 31)
    Dim As LongInt ByOwner(), ByTarget(), ObservationCount
    ReDim ByOwner(0 To UBound(ContractSymbols)): ReDim ByTarget(0 To UBound(ContractSymbols))
    If StaticConstructionRead(Observations(), ObservationCount, ByOwner(), ByTarget(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As TemporaryConstructionInput Written()
    ReDim Written(0 To 31)
    Dim As LongInt WrittenCount
    If TemporaryConstructionRead(Written(), WrittenCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As ExplicitConstructorSelection Selections()
    Dim As Byte Claimed()
    ReDim Selections(0 To ObservationCount): ReDim Claimed(0 To ObservationCount)
    Dim As LongInt RowIndex = Schema27First("I"), InputOrdinal
    Do While RowIndex > 0
        WorkLeft -= 1: InputOrdinal += 1
        If WorkLeft < 0 Then FailureText = "implicit conversion selection budget exceeded": Exit Do
        Dim As String KindText = Schema27Value(RowIndex, 4)
        If ExplicitConstructorKind(KindText) Then
            Dim As LongInt OwnerId = StaticConstructionSymbol(Schema27Number(RowIndex, 1))
            Dim As LongInt TargetId = StaticConstructionSymbol(Schema27Number(RowIndex, 2))
            Dim As LongInt TypeId = StaticConstructionSymbol(Schema27Number(RowIndex, 3)), MatchIndex = -1
            For Slot As LongInt = 0 To ObservationCount - 1
                WorkLeft -= 1
                If WorkLeft < 0 Then Exit For
                With Observations(Slot)
                    If Claimed(Slot) = 0 AndAlso .OwnerId = OwnerId AndAlso .TargetId = TargetId AndAlso _
                       .TypeId = TypeId AndAlso .KindText = KindText Then MatchIndex = Slot: Exit For
                End With
            Next Slot
            If WorkLeft < 0 Then FailureText = "implicit conversion pairing budget exceeded": Exit Do
            If MatchIndex < 0 Then FailureText = "implicit conversion has no construction observation": Exit Do
            Claimed(MatchIndex) = -1
            With Selections(MatchIndex)
                .ObservationIndex = MatchIndex + 1: .InputRow = RowIndex: .InputOrdinal = InputOrdinal
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 0 To ObservationCount - 1
        If Len(FailureText) Then Exit For
        If ExplicitConstructorKind(Observations(Slot).KindText) AndAlso Selections(Slot).ObservationIndex = 0 Then _
            FailureText = "conversion construction observation has no selected call"
    Next Slot
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then _
        DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As ExplicitConstructorFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    For Slot As LongInt = 0 To ObservationCount - 1
        If Len(FailureText) Then Exit For
        With Observations(Slot)
            If ExplicitConstructorKind(.KindText) = 0 Then Continue For
            Dim As Integer IsCandidate = ExplicitConstructorCandidate(.TargetId, .TypeId, WorkLeft, FailureText)
            If Len(FailureText) Then Exit For
            If IsCandidate = 0 Then Continue For
            If ExplicitConstructorWritten(Observations(Slot), Written(), WrittenCount, WorkLeft, FailureText) Then Continue For
            If Len(FailureText) Then Exit For
            If PendingCount >= EXPLICIT_CONSTRUCTOR_SITE_LIMIT Then
                FailureText = "implicit conversion site limit exceeded": Exit For
            End If
            Dim As LongInt InputRow = Selections(Slot).InputRow, Ordinal = Selections(Slot).InputOrdinal
            Dim As String TargetText = Schema27Value(InputRow, 2), OrdinalText = LTrim(Str(Ordinal))
            Dim As LongInt CoordinateRow = Schema27Find("K", "symbol", TargetText, "implicit-call-coordinate-" + OrdinalText)
            Dim As LongInt OriginRow = Schema27Find("K", "symbol", TargetText, "implicit-call-origin-" + OrdinalText)
            Dim As LongInt ExpansionId
            If CoordinateRow < 1 OrElse OriginRow < 1 OrElse _
               FblintParseSemanticInteger(Schema27Value(OriginRow, 4), ExpansionId) = 0 OrElse ExpansionId <> .MacroId Then
                FailureText = "implicit conversion coordinate or origin is inconsistent": Exit For
            End If
            Dim As ExplicitConstructorFinding Candidate
            Candidate.TargetId = .TargetId
            Dim As LongInt LocationRow
            Dim As String MacroName, AnchorText, CoordinateText = Schema27Value(CoordinateRow, 4)
            If ExpansionId > 0 Then
                If DeniedApiMacroSite(ExpansionId, LocationRow, MacroName, WorkLeft, FailureText, -1) = 0 OrElse _
                   UnusedRoundingLocation(LocationRow, Candidate.Site, AnchorText, SourceBytes(), VerifiedFiles(), _
                       FileCount, WorkLeft, FailureText) = 0 Then Exit For
            ElseIf Len(CoordinateText) Then
                If DeniedApiConstructionSite(CoordinateText, Candidate.Site, VerifiedFiles(), SourceBytes(), _
                    FileCount, WorkLeft, FailureText) = 0 Then Exit For
            Else
                If .KindText <> "argument-constructor" Then
                    FailureText = "implicit conversion lacks its required physical coordinate": Exit For
                End If
                If ExplicitConstructorInputSite(InputRow, Candidate.Site, SourceBytes(), VerifiedFiles(), _
                    FileCount, WorkLeft, FailureText) = 0 Then Exit For
            End If
            Dim As String TypeName
            If AncestorQualifiedName(.TypeId, TypeName, WorkLeft) = 0 OrElse Len(TypeName) = 0 Then
                FailureText = "implicit conversion type has no bounded qualified name": Exit For
            End If
            Candidate.MessageText = "compiler selected an implicit conversion constructor for " + TypeName + _
                "; write " + TypeName + "(...) when the conversion is intentional, or change the interface to prevent it."
            Dim As Integer IsDuplicate = ExplicitConstructorDuplicate(Pending(), PendingCount, Candidate, _
                WorkLeft, FailureText)
            If Len(FailureText) Then Exit For
            If IsDuplicate = 0 Then
                If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                Pending(PendingCount) = Candidate: PendingCount += 1
            End If
        End With
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            With Pending(Slot)
                If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, _
                    "FBL-CTOR-006", .MessageText) = 0 Then Exit For
            End With
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: explicit constructor publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, _
                "FBL-CTOR-006", .MessageText, "ctor"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_explicit_constructor_rules.bi
