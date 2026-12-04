' Project: fb-linter configured API policy
' File: fb_linter_denied_api.bi
' Purpose: Review actual uses of configured forbidden fields and procedures.
' Responsibilities: Qualified identities, selected uses, source proof and bounds.
' This file intentionally does NOT resolve names, parse calls or rewrite APIs.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_DENIED_API_BI
#Define FB_LINTER_DENIED_API_BI

' Configuration is deliberately small; finding and ownership work is bounded
' independently. These are consumer limits, not FreeBASIC grammar limits.
Const DENIED_API_MAX_ENTRIES As Integer = 128
Const DENIED_API_MAX_CHARS As Integer = 16384
Const DENIED_API_WORK_LIMIT As LongInt = 8000000

Type DeniedApiEntry
    PathText As String
    ReasonText As String
    ReplacementText As String
    AllowInvalid As Integer
    RuleId As String
    FoundSymbol As Integer
End Type

' -------------------------------------------------------------------------
' Configuration and canonical identities
' -------------------------------------------------------------------------

Function DeniedApiPath(ByRef ValueText As String) As Integer
    If Len(ValueText) = 0 OrElse Len(ValueText) > 1024 Then Return 0
    Dim As Integer AtStart = -1
    For Position As Integer = 1 To Len(ValueText)
        Dim As String Ch = Mid(ValueText, Position, 1)
        If Ch = "." Then
            If AtStart Then Return 0
            AtStart = -1
        ElseIf (Ch >= "A" AndAlso Ch <= "Z") OrElse Ch = "_" Then
            AtStart = 0
        ElseIf Ch >= "0" AndAlso Ch <= "9" AndAlso AtStart = 0 Then
            Continue For
        Else
            Return 0
        End If
    Next Position
    Return (AtStart = 0)
End Function

Function DeniedApiEntries(ByRef ValueText As String, ByRef RuleId As String, _
    Entries() As DeniedApiEntry, ByRef EntryCount As Integer, ByRef FailureText As String) As Integer
    If Len(ValueText) > DENIED_API_MAX_CHARS Then FailureText = "list exceeds 16384 characters": Return 0
    If Len(Trim(ValueText)) = 0 OrElse Trim(ValueText) = ";" Then Return -1
    Dim As Integer First = 1, Added
    For Position As Integer = 1 To Len(ValueText) + 1
        If Position <= Len(ValueText) AndAlso Mid(ValueText, Position, 1) <> ";" Then Continue For
        Dim As String ItemText = Trim(Mid(ValueText, First, Position - First))
        First = Position + 1
        If Len(ItemText) = 0 Then FailureText = "empty API entry": Return 0
        If Added >= DENIED_API_MAX_ENTRIES Then FailureText = "list exceeds 128 entries": Return 0
        Dim As String Parts(0 To 3)
        Dim As Integer PartIndex, PartFirst = 1
        For EndPosition As Integer = 1 To Len(ItemText) + 1
            If EndPosition <= Len(ItemText) AndAlso Mid(ItemText, EndPosition, 1) <> "|" Then Continue For
            If PartIndex > UBound(Parts) Then FailureText = "API entry has more than four fields": Return 0
            Parts(PartIndex) = Trim(Mid(ItemText, PartFirst, EndPosition - PartFirst))
            PartIndex += 1: PartFirst = EndPosition + 1
        Next EndPosition
        Parts(0) = UCase(Parts(0))
        If DeniedApiPath(Parts(0)) = 0 Then FailureText = "invalid qualified API path": Return 0
        If Len(Parts(3)) > 0 AndAlso LCase(Parts(3)) <> "allow-invalid" Then
            FailureText = "fourth API field must be allow-invalid": Return 0
        End If
        For Index As Integer = 0 To EntryCount - 1
            If Entries(Index).RuleId = RuleId AndAlso Entries(Index).PathText = Parts(0) Then
                FailureText = "duplicate qualified API path": Return 0
            End If
        Next Index
        For Index As Integer = 1 To Len(ItemText)
            If Asc(ItemText, Index) < 32 Then FailureText = "API entry contains a control character": Return 0
        Next Index
        If EntryCount > UBound(Entries) Then ReDim Preserve Entries(0 To (UBound(Entries) + 1) * 2)
        With Entries(EntryCount)
            .PathText = Parts(0): .ReasonText = Parts(1): .ReplacementText = Parts(2)
            .AllowInvalid = Len(Parts(3)) > 0: .RuleId = RuleId
        End With
        EntryCount += 1: Added += 1
    Next Position
    Return -1
End Function

Function ParseDeniedApiList(ByRef OptionName As String, ByRef ValueText As String) As String
    Dim As DeniedApiEntry Entries(Any)
    ReDim Entries(0 To 15)
    Dim As Integer EntryCount
    Dim As String FailureText, RuleId = "configuration", Result
    If DeniedApiEntries(ValueText, RuleId, Entries(), EntryCount, FailureText) = 0 Then
        ' FB-LINTER: DISABLE-NEXT-LINE FBL012 REASON: this is user-facing option validation, not debug output
        Print "fb-linter: "; OptionName; " "; FailureText
        End 2
    End If
    For Index As Integer = 0 To EntryCount - 1
        If Index > 0 Then Result += ";"
        With Entries(Index)
            Result += .PathText
            If Len(.ReasonText) OrElse Len(.ReplacementText) OrElse .AllowInvalid Then
                Result += "|" + .ReasonText + "|" + .ReplacementText
                If .AllowInvalid Then Result += "|allow-invalid"
            End If
        End With
    Next Index
    Return Result
End Function

Function DeniedApiQualifiedName(ByVal SymbolId As LongInt, ByRef NameOut As String, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As String LeafName, OwnerName
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD AndAlso _
           .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Return 0
        LeafName = .NameText
        If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
            Select Case .ProcedureKind
            Case "procedure-pointer": Return 0
            Case "constructor": LeafName = "CONSTRUCTOR"
            Case "destructor": LeafName = "DESTRUCTOR"
            Case "operator": LeafName = "OPERATOR." + UCase(.OperatorText)
            End Select
        End If
        If DeniedApiPath(LeafName) = 0 Then Return 0
        If .OwnerId > 0 AndAlso AncestorQualifiedName(.OwnerId, OwnerName, WorkLeft, -1) = 0 Then
            WorkLeft = -1: Return 0
        End If
    End With
    NameOut = LeafName
    If Len(OwnerName) Then NameOut = OwnerName + "." + LeafName
    Return -1
End Function

Function DeniedApiCanonical(ByVal SymbolId As LongInt, Aliases() As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt Visits
    Do While SymbolId > 0 AndAlso SymbolId <= UBound(Aliases)
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse Visits > UBound(Aliases) Then WorkLeft = -1: Return 0
        If Aliases(SymbolId) = 0 Then Return SymbolId
        SymbolId = Aliases(SymbolId)
    Loop
    WorkLeft = -1
    Return 0
End Function

Function DeniedApiMacroSite(ByVal ExpansionId As LongInt, ByRef LocationRow As LongInt, _
    ByRef NameText As String, ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal AllowEvaluation As Integer = 0) As Integer
    Dim As LongInt Visits, InvocationRow
    Do While ExpansionId > 0
        WorkLeft -= 1: Visits += 1
        InvocationRow = Schema27Find("MI", LTrim(Str(ExpansionId)))
        If WorkLeft < 0 OrElse Visits > Schema27Count("MI") OrElse InvocationRow = 0 Then
            FailureText = "API expansion ancestry is missing or cyclic": Return 0
        End If
        If Schema27Value(InvocationRow, 7) <> "normal" AndAlso _
           (AllowEvaluation = 0 OrElse Schema27Value(InvocationRow, 7) <> "evaluation") Then
            FailureText = "API reference has no normal source expansion": Return 0
        End If
        LocationRow = Schema27Find("LOC", "macro-attempt", LTrim(Str(ExpansionId)), "name")
        If Schema27Value(LocationRow, 11) = "mapped" Then
            Dim As LongInt DefinitionRow = Schema27Find("MD", Schema27Value(InvocationRow, 3))
            NameText = UCase(Schema27Value(DefinitionRow, 5))
            Return -1
        End If
        ExpansionId = Schema27Number(InvocationRow, 2)
    Loop
    FailureText = "API expansion has no physical invocation anchor"
    Return 0
End Function

' -------------------------------------------------------------------------
' Source-owned staging and publication
' -------------------------------------------------------------------------

Function DeniedApiConstructionSite(ByRef CoordinateText As String, ByRef Site As FormalSpanFinding, _
    VerifiedFiles() As LongInt, SourceBytes() As String, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Values(0 To 6)
    If Len(CoordinateText) > 256 Then FailureText = "API construction coordinate exceeds its bound": Return 0
    If FblintTsvFieldCount(CoordinateText) <> 8 OrElse FblintTsvField(CoordinateText, 7) <> "mapped" Then
        FailureText = "API construction physical coordinates are unavailable": Return 0
    End If
    For Index As Integer = 0 To UBound(Values)
        Dim As String NumberText = FblintTsvField(CoordinateText, Index)
        If FblintParseSemanticInteger(NumberText, Values(Index)) = 0 Then
            FailureText = "API construction coordinate is invalid": Return 0
        End If
    Next Index
    Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(Values(0))))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As Integer FileSlot = 1
    Do While FileSlot <= FileCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "API construction source budget exceeded": Return 0
        If VerifiedFiles(FileSlot) = FileRow Then Exit Do
        FileSlot += 1
    Loop
    If FileRow = 0 OrElse FileSlot > FileCount Then FailureText = "API construction source is unavailable": Return 0
    If Values(1) < 1 OrElse Values(3) < Values(1) OrElse _
       (Values(1) = Values(3) AndAlso Values(4) <= Values(2)) OrElse _
       Values(5) >= Values(6) OrElse Values(6) > Len(SourceBytes(FileSlot)) OrElse _
       Values(1) > CONSTRUCT_METRIC_POSITION_LIMIT OrElse Values(2) >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "API construction range is invalid": Return 0
    End If
    Site.Path = Schema27Value(FileRow, 2)
    Site.LineNumber = CInt(Values(1)): Site.ColumnNumber = CInt(Values(2) + 1)
    Return -1
End Function

Sub RunDisallowedApiChecks(ByRef RootPath As String)
    If SemanticDeniedApiRulesEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    Dim As String FailureText, FieldRule = "FBL-API-021", MethodRule = "FBL-API-022"
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: configured API policy requires complete compiler ownership for " + RootPath
        Exit Sub
    End If
    TraceLog "configured API retained symbols: " + LTrim(Str(UBound(ContractSymbols)))
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As LongInt CapabilityRow = Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "macro-reference-origins")
        If Schema27Value(CapabilityRow, 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: configured API policy requires macro-reference-origins for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As DeniedApiEntry Entries(Any)
    ReDim Entries(0 To 15)
    Dim As Integer EntryCount
    If RuleIsEnabled(FieldRule, "api") AndAlso DeniedApiEntries(Options.DisallowedFields, FieldRule, Entries(), EntryCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: field configuration " + FailureText: Exit Sub
    End If
    If RuleIsEnabled(MethodRule, "api") AndAlso DeniedApiEntries(Options.DisallowedMethods, MethodRule, Entries(), EntryCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: method configuration " + FailureText: Exit Sub
    End If
    Dim As LongInt WorkLeft = DENIED_API_WORK_LIMIT, ByteCount
    Dim As LongInt Aliases(), PolicyBySymbol()
    ReDim Aliases(0 To UBound(ContractSymbols))
    ReDim PolicyBySymbol(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then
            Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "API identity work budget exceeded": Exit For
        Dim As String QualifiedName
        If DeniedApiQualifiedName(SymbolId, QualifiedName, WorkLeft) = 0 Then
            If WorkLeft < 0 Then FailureText = "API ownership is cyclic or unsupported": Exit For
            Continue For
        End If
        For Index As Integer = 0 To EntryCount - 1
            WorkLeft -= Len(QualifiedName) + Len(Entries(Index).PathText) + 1
            If Entries(Index).PathText <> QualifiedName Then Continue For
            If (Entries(Index).RuleId = FieldRule) <> _
               (ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD) Then Continue For
            PolicyBySymbol(SymbolId) = Index + 1: Entries(Index).FoundSymbol = -1
        Next Index
        If WorkLeft < 0 Then FailureText = "API identity work budget exceeded": Exit For
    Next SymbolId
    For Index As Integer = 0 To EntryCount - 1
        If Len(FailureText) Then Exit For
        If Entries(Index).FoundSymbol = 0 AndAlso Entries(Index).AllowInvalid = 0 Then
            FailureText = "configured API path is not declared: " + Entries(Index).PathText
            Exit For
        End If
    Next Index
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending(Any)
    Dim As Integer PendingPolicies(Any)
    ReDim Pending(0 To 31): ReDim PendingPolicies(0 To 31)
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    ' B names are selected references, including lvalues and procedure addresses.
    ' Declaration rows and indirect calls do not prove a forbidden API use.
    Dim As LongInt BindingOrdinal, CallOrdinal
    For Pass As Integer = 0 To 2
        Dim As String TagText
        Select Case Pass
        Case 0: TagText = "B"
        Case 1: TagText = "MR"
        Case 2: TagText = "I"
        End Select
        RowIndex = Schema27First(TagText)
        Do While RowIndex > 0 AndAlso Len(FailureText) = 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "API reference work budget exceeded": Exit Do
            Dim As LongInt SymbolId, ExpansionId, LocationRow
            Dim As String NameText, CoordinateText
            If Pass = 0 Then
                BindingOrdinal += 1
                If Schema27Value(RowIndex, 2) <> "reference" Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
                SymbolId = Schema27Number(RowIndex, 1)
            ElseIf Pass = 1 Then
                NameText = Schema27Value(RowIndex, 4)
                If Schema27Value(RowIndex, 1) <> "symbol" OrElse _
                   (Left(NameText, 10) <> "reference-" AndAlso Left(NameText, 13) <> "construction-") Then
                    RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
                End If
                SymbolId = Schema27Number(RowIndex, 2): ExpansionId = Schema27Number(RowIndex, 3)
            Else
                CallOrdinal += 1
                If InStr(Schema27Value(RowIndex, 4), "constructor") = 0 Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
                SymbolId = Schema27Number(RowIndex, 2)
            End If
            SymbolId = DeniedApiCanonical(SymbolId, Aliases(), WorkLeft)
            If SymbolId = 0 Then FailureText = "API reference identity is invalid": Exit Do
            Dim As Integer PolicyIndex = CInt(PolicyBySymbol(SymbolId)) - 1
            If PolicyIndex < 0 Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            If PendingCount > UBound(Pending) Then
                ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
                ReDim Preserve PendingPolicies(0 To UBound(Pending))
            End If
            If Pass = 0 Then
                Dim As LongInt MacroRow = Schema27Find("MR", "binding", LTrim(Str(BindingOrdinal)), "name")
                ExpansionId = Schema27Number(MacroRow, 3)
                LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
                NameText = ContractSymbols(SymbolId).NameText
            ElseIf Pass = 2 Then
                Dim As String TargetId = Schema27Value(RowIndex, 2), Occurrence = LTrim(Str(CallOrdinal))
                Dim As LongInt CapabilityRow = Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), "implicit-call-coordinates")
                If Schema27Value(CapabilityRow, 3) <> "available" Then FailureText = "API construction coordinates are unsupported": Exit Do
                Dim As LongInt CoordinateRow = Schema27Find("K", "symbol", TargetId, "implicit-call-coordinate-" + Occurrence)
                Dim As LongInt OriginRow = Schema27Find("K", "symbol", TargetId, "implicit-call-origin-" + Occurrence)
                If CoordinateRow = 0 OrElse OriginRow = 0 Then FailureText = "API construction receipt is missing": Exit Do
                CoordinateText = Schema27Value(CoordinateRow, 4)
                Dim As String OriginText = Schema27Value(OriginRow, 4)
                If FblintParseSemanticInteger(OriginText, ExpansionId) = 0 Then
                    FailureText = "API construction origin is invalid": Exit Do
                End If
            End If
            If ExpansionId > 0 Then
                If DeniedApiMacroSite(ExpansionId, LocationRow, NameText, WorkLeft, FailureText) = 0 Then Exit Do
            End If
            If Pass = 2 AndAlso ExpansionId = 0 Then
                If DeniedApiConstructionSite(CoordinateText, Pending(PendingCount), VerifiedFiles(), SourceBytes(), _
                    FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            Else
                Pending(PendingCount).NameText = NameText
                If DeniedNameAtLocation(LocationRow, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), _
                    FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            End If
            PendingPolicies(PendingCount) = PolicyIndex
            PendingCount += 1
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    Next Pass
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String CategoryText = "api", MessageText
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As Integer = 0 To PendingCount - 1
            With Entries(PendingPolicies(Slot))
                MessageText = "Use of configured forbidden API '" + .PathText + "'."
                If Len(.ReasonText) Then MessageText += " " + .ReasonText
                If Len(.ReplacementText) Then MessageText += " Review replacement: " + .ReplacementText + "."
                If PlanFindingPublication(Pending(Slot).Path, _
                   Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
                   .RuleId, MessageText) = 0 Then Exit For
            End With
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: API finding publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        With Entries(PendingPolicies(Slot))
            MessageText = "Use of configured forbidden API '" + .PathText + "'."
            If Len(.ReasonText) Then MessageText += " " + .ReasonText
            If Len(.ReplacementText) Then MessageText += " Review replacement: " + .ReplacementText + "."
            ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
                .RuleId, MessageText, CategoryText
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_denied_api.bi
