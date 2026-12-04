' Project: fb-linter explicit temporary construction policy
' File: fb_linter_temporary_construction_rules.bi
' Purpose: Enforce exact configured type restrictions on source construction.
' Responsibilities: Native selections, complete coverage and fresh physical sites.
' This file intentionally does NOT infer lifetimes, inheritance or safe rewrites.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_TEMPORARY_CONSTRUCTION_RULES_BI
#Define FB_LINTER_TEMPORARY_CONSTRUCTION_RULES_BI

Const TEMPORARY_CONSTRUCTION_PREFIX As String = "temporary-construction:"
Const TEMPORARY_CONSTRUCTION_CLOSURE As String = "temporary-construction-count:"
Const TEMPORARY_CONSTRUCTION_LIMIT As LongInt = 1000000

Type TemporaryConstructionInput
    TypeId As LongInt
    StatementRow As LongInt
    SourceRow As LongInt
    LocationRow As LongInt
    MacroId As LongInt
    RoleText As String
End Type

Type TemporaryConstructionFinding
    Site As FormalSpanFinding
    MessageText As String
End Type

Private Function TemporaryConstructionSymbol(ByVal RawId As LongInt) As LongInt
    If RawId < 1 OrElse RawId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt Identity = ContractSymbols(RawId).CanonicalId
    If Identity < 1 OrElse Identity > UBound(ContractSymbols) Then Return 0
    Return Identity
End Function

Function SemanticTemporaryConstructionEnabled() As Integer
    Return (Len(Options.DisallowedTemporaryTypes) > 0 AndAlso RuleIsEnabled("FBL-UDT-001", "udt"))
End Function

' A syntactic temporary can initialize a named object directly. Retain the
' parser's source selection, not the final temporary variable or destructor.
' LOC and MR receipts independently retain every observed opening; a balanced
' removal of a selection and its count must not silently remove a finding.
Private Function TemporaryConstructionRead(Inputs() As TemporaryConstructionInput, _
    ByRef InputCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ModuleCount = Schema27Count("M"), Counts(), Closures()
    ReDim Counts(0 To ModuleCount): ReDim Closures(0 To ModuleCount)
    Dim As Byte Claimed()
    ReDim Claimed(0 To UBound(Schema27Rows))
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        Closures(ModuleOrdinal) = -1
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "temporary-construction-inputs"), 3) <> "available" Then
            FailureText = "complete explicit temporary construction inputs are unavailable": Return 0
        End If
    Next ModuleOrdinal
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As Integer IsInput = (Left(KeyText, Len(TEMPORARY_CONSTRUCTION_PREFIX)) = TEMPORARY_CONSTRUCTION_PREFIX)
        Dim As Integer IsClosure = (Left(KeyText, Len(TEMPORARY_CONSTRUCTION_CLOSURE)) = TEMPORARY_CONSTRUCTION_CLOSURE)
        If IsInput OrElse IsClosure Then
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal, Ordinal
            Dim As LongInt RawOwner = Schema27Number(RowIndex, 2), TypeId = TemporaryConstructionSymbol(RawOwner)
            Dim As String Payload = Schema27Value(RowIndex, 4)
            WorkLeft -= Len(KeyText) + Len(Payload)
            If WorkLeft < 0 OrElse Len(KeyText) > 64 OrElse Len(Payload) > 128 OrElse _
               Schema27Value(RowIndex, 1) <> "symbol" OrElse TypeId < 1 OrElse ModuleOrdinal < 1 OrElse ModuleOrdinal > ModuleCount Then
                FailureText = "temporary construction has an invalid owner or shape": Return 0
            End If
            If IsClosure Then
                If AssignmentInputDecimal(Mid(KeyText, Len(TEMPORARY_CONSTRUCTION_CLOSURE) + 1), 1, Ordinal) = 0 OrElse _
                   Ordinal <> ModuleOrdinal OrElse Closures(ModuleOrdinal) <> -1 OrElse _
                   AssignmentInputDecimal(Payload, 0, Closures(ModuleOrdinal)) = 0 OrElse Closures(ModuleOrdinal) > TEMPORARY_CONSTRUCTION_LIMIT OrElse _
                   ContractSymbols(TypeId).ClassId <> 8 OrElse ContractSymbols(TypeId).OwnerId <> 0 Then
                    FailureText = "temporary construction module closure is invalid": Return 0
                End If
            Else
                If AssignmentInputDecimal(Mid(KeyText, Len(TEMPORARY_CONSTRUCTION_PREFIX) + 1), 1, Ordinal) = 0 OrElse _
                   Ordinal <> Counts(ModuleOrdinal) + 1 OrElse Ordinal > TEMPORARY_CONSTRUCTION_LIMIT OrElse _
                   FblintTsvFieldCount(Payload) <> 4 OrElse InputCount >= TEMPORARY_CONSTRUCTION_LIMIT Then
                    FailureText = "temporary construction observations are reordered, repeated or excessive": Return 0
                End If
                Dim As LongInt Values(0 To 3)
                For FieldIndex As Integer = 0 To 3
                    If AssignmentInputDecimal(FblintTsvField(Payload, FieldIndex), IIf(FieldIndex = 3, 0, 1), Values(FieldIndex)) = 0 Then
                        FailureText = "temporary construction identity is invalid": Return 0
                    End If
                Next FieldIndex
                Dim As LongInt TargetId = TemporaryConstructionSymbol(Values(0))
                Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(Values(1))))
                Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(Values(2))))
                If TargetId < 1 OrElse ContractSymbols(TypeId).ClassId <> 10 OrElse _
                   ContractSymbols(TargetId).ClassId <> 3 OrElse (ContractSymbols(TargetId).ProcedureAttributes And 4) = 0 OrElse _
                   ContractSymbols(TargetId).OwnerId <> TypeId OrElse _
                   Schema27Rows(Schema27Find("S", LTrim(Str(Values(0))))).ModuleOrdinal <> ModuleOrdinal OrElse _
                   StatementRow < 1 OrElse SourceRow < 1 OrElse Schema27Number(StatementRow, 7) <> ModuleOrdinal OrElse _
                   Schema27Number(StatementRow, 5) <> Values(2) OrElse Schema27Number(SourceRow, 4) <> ModuleOrdinal Then
                    FailureText = "temporary construction contradicts its native selection or source": Return 0
                End If
                Dim As LongInt LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(Values(2))), KeyText)
                Dim As LongInt MacroRow = Schema27Find("MR", "symbol", LTrim(Str(RawOwner)), KeyText)
                If LocationRow > 0 Then
                    If Schema27Number(LocationRow, 4) <> Values(2) OrElse Claimed(LocationRow) Then
                        FailureText = "temporary construction location belongs to another source": Return 0
                    End If
                    Claimed(LocationRow) = -1
                End If
                If Values(3) > 0 Then
                    Dim As LongInt InvocationRow = Schema27Find("MI", LTrim(Str(Values(3))))
                    If MacroRow < 1 OrElse InvocationRow < 1 OrElse Claimed(MacroRow) OrElse _
                       Schema27Number(MacroRow, 3) <> Values(3) OrElse Schema27Number(InvocationRow, 4) <> Values(2) Then
                        FailureText = "temporary construction has no matching macro origin": Return 0
                    End If
                    Claimed(MacroRow) = -1
                ElseIf LocationRow < 1 OrElse MacroRow > 0 Then
                    FailureText = "temporary construction lacks its physical opening": Return 0
                End If
                If InputCount > UBound(Inputs) Then
                    Dim As LongInt Capacity = (UBound(Inputs) + 1) * 2
                    If Capacity > TEMPORARY_CONSTRUCTION_LIMIT Then Capacity = TEMPORARY_CONSTRUCTION_LIMIT
                    ReDim Preserve Inputs(0 To Capacity - 1)
                End If
                With Inputs(InputCount)
                    .TypeId = TypeId: .StatementRow = StatementRow: .SourceRow = SourceRow
                    .LocationRow = LocationRow: .MacroId = Values(3): .RoleText = KeyText
                End With
                InputCount += 1: Counts(ModuleOrdinal) += 1
            End If
        End If
        If WorkLeft < 0 Then FailureText = "temporary construction input budget exceeded": Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If Counts(ModuleOrdinal) <> Closures(ModuleOrdinal) Then
            FailureText = "temporary construction coverage is incomplete": Return 0
        End If
    Next ModuleOrdinal
    For RowIndex = 1 To UBound(Schema27Rows)
        WorkLeft -= 1
        Dim As String KeyText
        Select Case Schema27Value(RowIndex, 0)
        Case "LOC": KeyText = Schema27Value(RowIndex, 3)
        Case "MR": KeyText = Schema27Value(RowIndex, 4)
        Case Else: Continue For
        End Select
        If Left(KeyText, Len(TEMPORARY_CONSTRUCTION_PREFIX)) = TEMPORARY_CONSTRUCTION_PREFIX AndAlso Claimed(RowIndex) = 0 Then
            FailureText = "temporary construction omits an independently retained opening": Return 0
        End If
    Next RowIndex
    If WorkLeft < 0 Then FailureText = "temporary construction coverage budget exceeded": Return 0
    Return -1
End Function

Sub RunTemporaryConstructionChecks(ByRef RootPath As String)
    If SemanticTemporaryConstructionEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If FileExtensionLower(RootPath) <> ".bas" AndAlso Len(Options.SemanticRoot) = 0 Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: temporary construction requires a completed compiler model for " + RootPath: Exit Sub
    End If
    Dim As TemporaryConstructionInput Inputs()
    ReDim Inputs(0 To 31)
    Dim As LongInt InputCount, WorkLeft = FormalSpanWorkBudget()
    TemporaryConstructionRead Inputs(), InputCount, WorkLeft, FailureText
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As TemporaryConstructionFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    For Slot As LongInt = 0 To InputCount - 1
        If Len(FailureText) Then Exit For
        Dim As String QualifiedName
        If AncestorQualifiedName(Inputs(Slot).TypeId, QualifiedName, WorkLeft) = 0 Then
            FailureText = "temporary construction type has no bounded qualified name": Exit For
        End If
        WorkLeft -= Len(QualifiedName) + Len(Options.DisallowedTemporaryTypes)
        If WorkLeft < 0 Then FailureText = "temporary construction name budget exceeded": Exit For
        If InStr(";" + Options.DisallowedTemporaryTypes + ";", ";" + UCase(QualifiedName) + ";") = 0 Then Continue For
        Dim As LongInt LocationRow = Inputs(Slot).LocationRow
        Dim As String MacroName, AnchorText
        If Inputs(Slot).MacroId > 0 AndAlso _
           DeniedApiMacroSite(Inputs(Slot).MacroId, LocationRow, MacroName, WorkLeft, FailureText, -1) = 0 Then Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        If UnusedRoundingLocation(LocationRow, Pending(PendingCount).Site, AnchorText, _
            SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
        Pending(PendingCount).MessageText = "explicit temporary construction of " + QualifiedName + _
            " is prohibited by project policy; use named construction when the object's scope is intended."
        PendingCount += 1
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            If PlanFindingPublication(Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, _
                "FBL-UDT-001", Pending(Slot).MessageText) = 0 Then Exit For
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: temporary construction publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, _
            "FBL-UDT-001", Pending(Slot).MessageText, "udt"
    Next Slot
End Sub

#EndIf
' end of fb_linter_temporary_construction_rules.bi
