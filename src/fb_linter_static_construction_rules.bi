' Project: fb-linter static construction policy
' File: fb_linter_static_construction_rules.bi
' Purpose: Review actual runtime construction of globally persistent objects.
' Responsibilities: Complete native selections, storage owners and physical sites.
' This file intentionally does NOT guess from type names or rewrite initialization.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_STATIC_CONSTRUCTION_RULES_BI
#Define FB_LINTER_STATIC_CONSTRUCTION_RULES_BI

Const STATIC_CONSTRUCTION_LIMIT As LongInt = 1000000
Const STATIC_CONSTRUCTION_PREFIX As String = "construction-observation:"
Const STATIC_CONSTRUCTION_CLOSURE As String = "construction-observation-count:"

Type StaticConstructionObservation
    OwnerId As LongInt
    TargetId As LongInt
    TypeId As LongInt
    StatementRow As LongInt
    SourceRow As LongInt
    MacroId As LongInt
    KindText As String
    ModuleOrdinal As LongInt
    NextOwner As LongInt
    NextTarget As LongInt
    LegacyUsed As Integer
End Type

Type StaticConstructionFinding
    LocationRow As LongInt
    Site As FormalSpanFinding
End Type

Private Function StaticConstructionSymbol(ByVal RawId As LongInt) As LongInt
    If RawId < 1 OrElse RawId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt Identity = ContractSymbols(RawId).CanonicalId
    If Identity < 1 OrElse Identity > UBound(ContractSymbols) Then Return 0
    Return Identity
End Function

Private Function StaticConstructionKind(ByRef KindText As String) As Integer
    Select Case KindText
    Case "default-constructor", "initializer-constructor", "new-constructor", _
         "argument-constructor", "return-constructor", "redim-constructor": Return -1
    End Select
    Return 0
End Function

' Native global and shared storage also have static duration. The exporter's
' STATIC spelling denotes an attribute, not all statically allocated objects.
' In particular PUBLIC DIM without SHARED has global storage and may construct
' in the main body; it is not an automatic local or necessarily pre-main work.
Private Function StaticConstructionStorage(ByRef StorageText As String) As Integer
    Select Case StorageText
    Case "static", "shared", "global": Return -1
    End Select
    Return 0
End Function

' Closure ordinals belong to modules, not symbols. Never allocate from the
' advertised count: grow from observations in the already bounded model.
Private Function StaticConstructionRead(Observations() As StaticConstructionObservation, _
    ByRef ObservationCount As LongInt, ByOwner() As LongInt, ByTarget() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ModuleCount = Schema27Count("M")
    Dim As LongInt Counts(), Closures()
    ReDim Counts(0 To ModuleCount): ReDim Closures(0 To ModuleCount)
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        Closures(ModuleOrdinal) = -1
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "implicit-construction-inputs"), 3) <> "available" Then
            FailureText = "complete implicit construction inputs are unavailable": Return 0
        End If
    Next ModuleOrdinal
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "construction input budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As Integer IsObservation = (Left(KeyText, Len(STATIC_CONSTRUCTION_PREFIX)) = STATIC_CONSTRUCTION_PREFIX)
        Dim As Integer IsClosure = (Left(KeyText, Len(STATIC_CONSTRUCTION_CLOSURE)) = STATIC_CONSTRUCTION_CLOSURE)
        If IsObservation OrElse IsClosure Then
            Dim As String Payload = Schema27Value(RowIndex, 4)
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            Dim As LongInt RawOwner = Schema27Number(RowIndex, 2), OwnerId = StaticConstructionSymbol(RawOwner), Ordinal
            WorkLeft -= Len(KeyText) + Len(Payload)
            If WorkLeft < 0 OrElse Len(KeyText) > 64 OrElse Len(Payload) > 256 OrElse _
               Schema27Value(RowIndex, 1) <> "symbol" OrElse OwnerId < 1 OrElse ModuleOrdinal < 1 OrElse ModuleOrdinal > ModuleCount Then
                FailureText = "construction receipt has an invalid owner or shape": Return 0
            End If
            If IsClosure Then
                If AssignmentInputDecimal(Mid(KeyText, Len(STATIC_CONSTRUCTION_CLOSURE) + 1), 1, Ordinal) = 0 OrElse _
                   Ordinal <> ModuleOrdinal OrElse Closures(ModuleOrdinal) <> -1 OrElse _
                   AssignmentInputDecimal(Payload, 0, Closures(ModuleOrdinal)) = 0 OrElse Closures(ModuleOrdinal) > STATIC_CONSTRUCTION_LIMIT OrElse _
                   ContractSymbols(OwnerId).ClassId <> 8 OrElse ContractSymbols(OwnerId).OwnerId <> 0 Then
                    FailureText = "construction module closure is invalid": Return 0
                End If
            Else
                If AssignmentInputDecimal(Mid(KeyText, Len(STATIC_CONSTRUCTION_PREFIX) + 1), 1, Ordinal) = 0 OrElse _
                   Ordinal <> Counts(ModuleOrdinal) + 1 OrElse Ordinal > STATIC_CONSTRUCTION_LIMIT OrElse _
                   FblintTsvFieldCount(Payload) <> 6 OrElse ObservationCount >= STATIC_CONSTRUCTION_LIMIT Then
                    FailureText = "construction observations are reordered, repeated or excessive": Return 0
                End If
                Dim As LongInt Values(0 To 4)
                For Slot As Integer = 0 To UBound(Values)
                    Dim As Integer FieldIndex = IIf(Slot < 2, Slot, Slot + 1)
                    If AssignmentInputDecimal(FblintTsvField(Payload, FieldIndex), IIf(Slot < 2, 1, 0), Values(Slot)) = 0 Then
                        FailureText = "construction identity is not canonical": Return 0
                    End If
                Next Slot
                Dim As LongInt TargetId = StaticConstructionSymbol(Values(0)), TypeId = StaticConstructionSymbol(Values(1))
                Dim As String KindText = FblintTsvField(Payload, 2)
                If KindText = "redim-constructor" AndAlso (Values(2) < 1 OrElse Values(3) < 1) Then
                    FailureText = "REDIM construction lacks source ownership": Return 0
                End If
                Dim As LongInt NativeType = ContractSymbols(OwnerId).SubTypeId
                If ContractSymbols(OwnerId).ClassId = 10 Then NativeType = OwnerId
                If TargetId < 1 OrElse TypeId < 1 OrElse StaticConstructionKind(KindText) = 0 OrElse _
                   ContractSymbols(TargetId).ClassId <> 3 OrElse (ContractSymbols(TargetId).ProcedureAttributes And 4) = 0 OrElse _
                   ContractSymbols(TypeId).ClassId <> 10 OrElse NativeType <> TypeId OrElse ContractSymbols(TargetId).OwnerId <> TypeId OrElse _
                   Schema27Rows(Schema27Find("S", LTrim(Str(Values(0))))).ModuleOrdinal <> ModuleOrdinal OrElse _
                   Schema27Rows(Schema27Find("S", LTrim(Str(Values(1))))).ModuleOrdinal <> ModuleOrdinal Then
                    FailureText = "construction selection contradicts its native types": Return 0
                End If
                Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(Values(2))))
                Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(Values(3))))
                ' A missing statement cannot prove that a source STATIC is
                ' procedure-local rather than the top-level main exception.
                If ContractSymbols(OwnerId).ClassId = 1 AndAlso ContractSymbols(OwnerId).OriginText = "source" AndAlso _
                   StaticConstructionStorage(ContractSymbols(OwnerId).StorageText) AndAlso _
                   (KindText = "default-constructor" OrElse KindText = "initializer-constructor") AndAlso _
                   (StatementRow < 1 OrElse SourceRow < 1) Then
                    FailureText = "static source construction lacks its declaration ownership": Return 0
                End If
                If (Values(2) > 0 AndAlso (StatementRow < 1 OrElse Schema27Number(StatementRow, 7) <> ModuleOrdinal OrElse _
                    Schema27Number(StatementRow, 5) <> Values(3))) OrElse _
                   (Values(3) > 0 AndAlso (SourceRow < 1 OrElse Schema27Number(SourceRow, 4) <> ModuleOrdinal)) Then
                    FailureText = "construction statement or source belongs to another module": Return 0
                End If
                If Values(4) > 0 Then
                    Dim As LongInt InvocationRow = Schema27Find("MI", LTrim(Str(Values(4))))
                    If InvocationRow < 1 OrElse Schema27Number(InvocationRow, 4) <> Values(3) Then
                        FailureText = "construction macro has no matching source invocation": Return 0
                    End If
                End If
                If ObservationCount > UBound(Observations) Then
                    Dim As LongInt Capacity = (UBound(Observations) + 1) * 2
                    If Capacity > STATIC_CONSTRUCTION_LIMIT Then Capacity = STATIC_CONSTRUCTION_LIMIT
                    ReDim Preserve Observations(0 To Capacity - 1)
                End If
                With Observations(ObservationCount)
                    .OwnerId = OwnerId: .TargetId = TargetId: .TypeId = TypeId: .KindText = KindText
                    .StatementRow = StatementRow: .SourceRow = SourceRow: .MacroId = Values(4): .ModuleOrdinal = ModuleOrdinal
                    .NextOwner = ByOwner(OwnerId): .NextTarget = ByTarget(TargetId)
                End With
                ByOwner(OwnerId) = ObservationCount + 1: ByTarget(TargetId) = ObservationCount + 1
                ObservationCount += 1: Counts(ModuleOrdinal) += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If Counts(ModuleOrdinal) <> Closures(ModuleOrdinal) Then
            FailureText = "construction observation coverage is incomplete": Return 0
        End If
    Next ModuleOrdinal
    ' I and MR selections are independent of the new completion count. A
    ' dropped observation must not disappear merely by reducing that count.
    RowIndex = Schema27First("I")
    Do While RowIndex > 0
        WorkLeft -= 1
        Dim As String KindText = Schema27Value(RowIndex, 4)
        If StaticConstructionKind(KindText) Then
            Dim As LongInt OwnerId = StaticConstructionSymbol(Schema27Number(RowIndex, 1))
            Dim As LongInt TargetId = StaticConstructionSymbol(Schema27Number(RowIndex, 2))
            Dim As LongInt TypeId = StaticConstructionSymbol(Schema27Number(RowIndex, 3)), ObservationLink, Found
            If OwnerId > 0 Then ObservationLink = ByOwner(OwnerId)
            Do While ObservationLink > 0
                WorkLeft -= 1
                If WorkLeft < 0 Then Exit Do
                With Observations(ObservationLink - 1)
                    If .TargetId = TargetId AndAlso .TypeId = TypeId AndAlso .KindText = KindText AndAlso .LegacyUsed = 0 Then
                        .LegacyUsed = -1: Found = -1: Exit Do
                    End If
                    ObservationLink = .NextOwner
                End With
            Loop
            If Found = 0 Then FailureText = "construction observation omits a selected implicit call": Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 13) = "construction-" Then
            Dim As LongInt TargetId = StaticConstructionSymbol(Schema27Number(RowIndex, 2)), ObservationLink, Found
            If TargetId > 0 Then ObservationLink = ByTarget(TargetId)
            Do While ObservationLink > 0
                WorkLeft -= 1
                If WorkLeft < 0 Then Exit Do
                With Observations(ObservationLink - 1)
                    If .MacroId = Schema27Number(RowIndex, 3) Then Found = -1: Exit Do
                    ObservationLink = .NextTarget
                End With
            Loop
            If Found = 0 Then FailureText = "construction observation omits a selected macro call": Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "construction selection budget exceeded": Return 0
    Return -1
End Function

' STATIC is storage, not necessarily global scope. A procedure-local STATIC
' remains a local declaration. The compiler's main procedure is the deliberate
' exception for a top-level STATIC; its MAINPROC/GLOBALCTOR bits prove ownership.
Private Function StaticConstructionGlobal(ByRef Observation As StaticConstructionObservation) As Integer
    With ContractSymbols(Observation.OwnerId)
        If .ClassId <> 1 OrElse .OriginText <> "source" OrElse StaticConstructionStorage(.StorageText) = 0 OrElse .OwnerId < 1 Then Return 0
        Select Case ContractSymbols(.OwnerId).ClassId
        Case 8, 10: Return -1
        Case 3
            If Observation.StatementRow < 1 Then Return 0
            With ContractSymbols(.OwnerId)
                Return (.OriginText = "compiler" AndAlso (.StatusFlags And &H11000) <> 0 AndAlso _
                    Schema27Number(Observation.StatementRow, 2) = 0 AndAlso Schema27Number(Observation.StatementRow, 3) = 0)
            End With
        End Select
    End With
    Return 0
End Function

Sub RunStaticConstructionChecks(ByRef RootPath As String)
    If (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled("FBL-GLOB-011", "udt") = 0 Then Exit Sub
    If FileExtensionLower(RootPath) <> ".bas" AndAlso Len(Options.SemanticRoot) = 0 Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: static construction requires a completed compiler model for " + RootPath: Exit Sub
    End If
    Dim As StaticConstructionObservation Observations()
    ReDim Observations(0 To 31)
    Dim As LongInt ByOwner(), ByTarget(), ObservationCount, WorkLeft = FormalSpanWorkBudget()
    ReDim ByOwner(0 To UBound(ContractSymbols)): ReDim ByTarget(0 To UBound(ContractSymbols))
    StaticConstructionRead Observations(), ObservationCount, ByOwner(), ByTarget(), WorkLeft, FailureText
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As StaticConstructionFinding Pending()
    ReDim Pending(0 To 31)
    Dim As Byte Selected()
    ReDim Selected(0 To UBound(ContractSymbols))
    Dim As LongInt PendingCount
    For Slot As LongInt = 0 To ObservationCount - 1
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "static construction site budget exceeded": Exit For
        With Observations(Slot)
            If .KindText <> "default-constructor" AndAlso .KindText <> "initializer-constructor" Then Continue For
            If StaticConstructionGlobal(Observations(Slot)) = 0 OrElse Selected(.OwnerId) Then Continue For
            If .StatementRow < 1 OrElse .SourceRow < 1 Then FailureText = "global construction has no accepted declaration": Exit For
            Dim As LongInt LocationRow = Schema27Find("LOC", "statement", Schema27Value(.StatementRow, 1), "opening-token")
            Dim As String MacroName, AnchorText
            ' A macro in an initializer or declarator does not move a written
            ' DIM. Only expansion of the opening itself changes its anchor.
            Dim As LongInt OpeningMacro = Schema27Number(Schema27Find("MR", "statement", Schema27Value(.StatementRow, 1), "start"), 3)
            If OpeningMacro > 0 AndAlso DeniedApiMacroSite(OpeningMacro, LocationRow, MacroName, WorkLeft, FailureText, -1) = 0 Then Exit For
            If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
            If UnusedRoundingLocation(LocationRow, Pending(PendingCount).Site, AnchorText, _
                SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
            If OpeningMacro <= 0 Then
                Select Case UCase(AnchorText)
                Case "DIM", "STATIC", "VAR", "PUBLIC", "PRIVATE"
                Case Else: FailureText = "global construction opening bytes disagree with the native declaration": Exit For
                End Select
            End If
            Pending(PendingCount).LocationRow = LocationRow
            PendingCount += 1: Selected(.OwnerId) = -1
        End With
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "globally persistent object requires runtime construction; prefer explicitly managed local or dynamic storage when static-lifetime construction is outside project policy."
    If PendingCount Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            If PlanFindingPublication(Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, _
                "FBL-GLOB-011", MessageText) = 0 Then Exit For
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: static construction publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, _
            "FBL-GLOB-011", MessageText, "udt"
    Next Slot
End Sub

#EndIf
' end of fb_linter_static_construction_rules.bi
