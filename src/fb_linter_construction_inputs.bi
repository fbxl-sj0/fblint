' Project: fb-linter compiler input infrastructure
' File: fb_linter_construction_inputs.bi
' Purpose: Validate compiler-selected named-object construction.
' Responsibilities: Counted coverage, native ownership and legacy selection agreement.
' This file intentionally does NOT decide which constructions merit diagnostics.

#Ifndef FB_LINTER_CONSTRUCTION_INPUTS_BI
#Define FB_LINTER_CONSTRUCTION_INPUTS_BI

Const NATIVE_CONSTRUCTION_LIMIT As LongInt = 1000000

Type NativeConstructionObservation
    OwnerId As LongInt
    TargetId As LongInt
    TypeId As LongInt
    StatementRow As LongInt
    SourceRow As LongInt
    MacroId As LongInt
    ModuleOrdinal As LongInt
    LegacyUsed As Integer
End Type

Private Function NativeConstructionSymbol(ByVal RawId As LongInt) As LongInt
    If RawId < 1 OrElse RawId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt SymbolId = ContractSymbols(RawId).CanonicalId
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Return SymbolId
End Function

'' The compiler publishes a counted observation stream in addition to legacy
'' I records. Validate both so a damaged model cannot silence this rule by
'' dropping the selected constructor or reducing a claimed count.
Private Function NativeConstructionRead(Observations() As NativeConstructionObservation, _
    ByRef ObservationCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ObservationCount = 0
    Dim As LongInt OwnerHeads(), NextOwner()
    ReDim OwnerHeads(0 To UBound(ContractSymbols))
    ReDim Observations(0 To 63), NextOwner(0 To 63)
    Dim As LongInt ModuleCount = Schema27Count("M"), Counts(), Closures()
    ReDim Counts(0 To ModuleCount), Closures(0 To ModuleCount)
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        Closures(ModuleOrdinal) = -1
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
           "implicit-construction-inputs"), 3) <> "available" Then
            FailureText = "native construction selections are unavailable": Return 0
        End If
    Next ModuleOrdinal

    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "native construction observation budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As Integer IsObservation = (Left(KeyText, Len("construction-observation:")) = _
            "construction-observation:")
        Dim As Integer IsClosure = (Left(KeyText, Len("construction-observation-count:")) = _
            "construction-observation-count:")
        If IsObservation OrElse IsClosure Then
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal, Ordinal
            Dim As String Payload = Schema27Value(RowIndex, 4)
            If ModuleOrdinal < 1 OrElse ModuleOrdinal > ModuleCount OrElse _
               Schema27Value(RowIndex, 1) <> "symbol" Then
                FailureText = "native construction observation has invalid ownership": Return 0
            End If
            If IsClosure Then
                If AssignmentInputDecimal(Mid(KeyText, _
                   Len("construction-observation-count:") + 1), 1, Ordinal) = 0 OrElse _
                   Ordinal <> ModuleOrdinal OrElse Closures(ModuleOrdinal) <> -1 OrElse _
                   AssignmentInputDecimal(Payload, 0, Closures(ModuleOrdinal)) = 0 OrElse _
                   Closures(ModuleOrdinal) > NATIVE_CONSTRUCTION_LIMIT Then
                    FailureText = "native construction observation closure is invalid": Return 0
                End If
            Else
                If AssignmentInputDecimal(Mid(KeyText, _
                   Len("construction-observation:") + 1), 1, Ordinal) = 0 OrElse _
                   Ordinal <> Counts(ModuleOrdinal) + 1 OrElse Ordinal > NATIVE_CONSTRUCTION_LIMIT OrElse _
                   FblintTsvFieldCount(Payload) <> 6 Then
                    FailureText = "native construction observations are incomplete": Return 0
                End If
                Counts(ModuleOrdinal) += 1
                Dim As String KindText = FblintTsvField(Payload, 2)
                If KindText = "initializer-constructor" Then
                    If ObservationCount >= NATIVE_CONSTRUCTION_LIMIT Then _
                        FailureText = "native construction observation limit exceeded": Return 0
                    Dim As LongInt Values(0 To 4)
                    For FieldSlot As Integer = 0 To UBound(Values)
                        Dim As Integer FieldIndex = IIf(FieldSlot < 2, FieldSlot, FieldSlot + 1)
                        If AssignmentInputDecimal(FblintTsvField(Payload, FieldIndex), _
                           IIf(FieldSlot < 2, 1, 0), Values(FieldSlot)) = 0 Then
                            FailureText = "native construction observation identity is invalid": Return 0
                        End If
                    Next FieldSlot
                    Dim As LongInt OwnerId = NativeConstructionSymbol(Schema27Number(RowIndex, 2))
                    Dim As LongInt TargetId = NativeConstructionSymbol(Values(0))
                    Dim As LongInt TypeId = NativeConstructionSymbol(Values(1))
                    Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(Values(2))))
                    Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(Values(3))))
                    If OwnerId < 1 OrElse TargetId < 1 OrElse TypeId < 1 OrElse _
                       ContractSymbols(OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
                       ContractSymbols(TargetId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
                       ContractSymbols(TypeId).ClassId <> 10 OrElse _
                       ContractSymbols(TargetId).OwnerId <> TypeId OrElse _
                       ContractSymbols(OwnerId).SubTypeId <> TypeId OrElse _
                       StatementRow < 1 OrElse SourceRow < 1 OrElse _
                       Schema27Number(StatementRow, 5) <> Values(3) OrElse _
                       Schema27Number(StatementRow, 7) <> ModuleOrdinal OrElse _
                       Schema27Number(SourceRow, 4) <> ModuleOrdinal Then
                        FailureText = "native construction observation contradicts native facts": Return 0
                    End If
                    If Values(4) > 0 Then
                        Dim As LongInt MacroRow = Schema27Find("MI", LTrim(Str(Values(4))))
                        If MacroRow < 1 OrElse Schema27Number(MacroRow, 4) <> Values(3) Then _
                            FailureText = "native construction macro ownership is invalid": Return 0
                    End If
                    If ObservationCount > UBound(Observations) Then _
                        ReDim Preserve Observations(0 To (UBound(Observations) + 1) * 2 - 1)
                    If UBound(NextOwner) < UBound(Observations) Then _
                        ReDim Preserve NextOwner(0 To UBound(Observations))
                    With Observations(ObservationCount)
                        .OwnerId = OwnerId: .TargetId = TargetId: .TypeId = TypeId
                        .StatementRow = StatementRow: .SourceRow = SourceRow
                        .MacroId = Values(4): .ModuleOrdinal = ModuleOrdinal
                    End With
                    NextOwner(ObservationCount) = OwnerHeads(OwnerId)
                    OwnerHeads(OwnerId) = ObservationCount + 1
                    ObservationCount += 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If Counts(ModuleOrdinal) <> Closures(ModuleOrdinal) Then _
            FailureText = "native construction observation coverage is incomplete": Return 0
    Next ModuleOrdinal

    ' Match within one destination instead of rescanning every construction
    ' for every legacy record. Each visited link consumes the shared budget.
    RowIndex = Schema27First("I")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "native construction selection budget exceeded": Return 0
        If Schema27Value(RowIndex, 4) = "initializer-constructor" Then
            Dim As LongInt OwnerId = NativeConstructionSymbol(Schema27Number(RowIndex, 1))
            Dim As LongInt TargetId = NativeConstructionSymbol(Schema27Number(RowIndex, 2))
            Dim As LongInt TypeId = NativeConstructionSymbol(Schema27Number(RowIndex, 3)), Found
            Dim As LongInt LinkSlot
            If OwnerId > 0 Then LinkSlot = OwnerHeads(OwnerId)
            Do While LinkSlot > 0
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "native construction selection budget exceeded": Return 0
                Dim As LongInt Slot = LinkSlot - 1
                If Observations(Slot).OwnerId = OwnerId AndAlso _
                   Observations(Slot).TargetId = TargetId AndAlso _
                   Observations(Slot).TypeId = TypeId AndAlso _
                   Observations(Slot).LegacyUsed = 0 Then
                    Observations(Slot).LegacyUsed = 1: Found = 1: Exit Do
                End If
                LinkSlot = NextOwner(Slot)
            Loop
            If Found = 0 Then _
                FailureText = "native construction observation omits a selected call": Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 0 To ObservationCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "native construction closure budget exceeded": Return 0
        If Observations(Slot).LegacyUsed = 0 Then _
            FailureText = "native construction selection lacks its legacy receipt": Return 0
    Next Slot
    Return -1
End Function

#EndIf
' end of fb_linter_construction_inputs.bi
