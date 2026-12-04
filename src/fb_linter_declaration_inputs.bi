' Project: fb-linter compiler declarations
' File: fb_linter_declaration_inputs.bi
' Purpose: Validate and index original declaration grammar choices.
' Responsibilities: Complete groups, accepted symbols, formal types and bounds.
' This file intentionally does NOT parse declarations or report style findings.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_DECLARATION_INPUTS_BI
#Define FB_LINTER_DECLARATION_INPUTS_BI

' Group identities are positions in the bounded detail stream. Ordinals
' share a prefix-sum table, so sparse or repeated input numbers are rejected
' without quadratic searches or allocations controlled by an unchecked count.
Const DECLARATION_INPUT_WORK_LIMIT As LongInt = SCHEMA27_ROW_LIMIT

Type DeclarationInputGroup
    PropertyRow As LongInt
    StatementRow As LongInt
    OwnerId As LongInt
    KindText As String
    Count As LongInt
    Offset As LongInt
    EndCount As Integer
    HasImplicit As Integer
    HasExplicit As Integer
    HasInitializer As Integer
End Type

Type DeclarationTypeInput
    PropertyRow As LongInt
    GroupSlot As LongInt
    SymbolRow As LongInt
    WrittenType As String
    InitializerKind As Integer
    SourceId As LongInt
End Type

' Scalar initializer checks use the module's exported names because the
' compiler can place floating types at different native dtype numbers.
Private Function DeclarationInputScalarBase(ByVal DataType As LongInt, ByVal ModuleOrdinal As LongInt) As Integer
    Dim As String PrimitiveName = Schema27PrimitiveName(DataType, ModuleOrdinal)
    If Len(PrimitiveName) = 0 Then Return 0
    For TypeId As Integer = 1 To 16
        If Schema20PrimitiveName(TypeId) = PrimitiveName Then Return -1
    Next TypeId
    Return 0
End Function

Private Function DeclarationInputInteger(ByRef TextValue As String, ByRef Result As LongInt, _
    ByVal Minimum As LongInt = 1) As Integer
    If Schema20Decimal(TextValue, 0) = 0 OrElse FblintParseSemanticInteger(TextValue, Result) = 0 Then Return 0
    Return Result >= Minimum AndAlso Result <= Schema27RowCount
End Function

Function IndexDeclarationTypes(Groups() As DeclarationInputGroup, ByRef GroupCount As LongInt, _
    Inputs() As DeclarationTypeInput, ByRef InputCount As LongInt) As Integer
    GroupCount = 0: InputCount = 0
    Dim As Long GroupSlots(), StatementSlots()
    Dim As UByte FormalSeen(), ArraySeen(), ProcedureStatement()
    ReDim GroupSlots(0 To Schema27RowCount)
    ReDim StatementSlots(0 To Schema27RowCount)
    ReDim FormalSeen(0 To Schema27RowCount)
    ReDim ArraySeen(0 To Schema27RowCount)
    ReDim ProcedureStatement(0 To Schema27RowCount)
    ' The property table also contains many unrelated facts. Allocate group
    ' records as declaration groups are found, while retaining the property
    ' count as the upper bound for malformed input.
    ReDim Groups(0 To 0)
    Dim As LongInt WorkLeft = DECLARATION_INPUT_WORK_LIMIT
    Dim As LongInt RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        ' STATIC and CONST can introduce procedures as well as variables. The
        ' parser gives procedure bodies a BLK receipt, so those statements must
        ' not be mistaken for missing variable-declaration groups below.
        If Schema27Value(RowIndex, 5) = "procedure" Then
            Dim As LongInt ProcedureStatementRow = _
                Schema27Find("ST", Schema27Value(RowIndex, 3))
            If ProcedureStatementRow = 0 Then Return 0
            ProcedureStatement(ProcedureStatementRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("A")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(RowIndex, 1))
        If SymbolRow = 0 Then Return 0
        ArraySeen(SymbolRow) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len("declaration-type-group:")) = "declaration-type-group:" Then
            Dim As LongInt GroupId, StatementId
            Dim As String Payload = Schema27Value(RowIndex, 4)
            If DeclarationInputInteger(Mid(KeyText, Len("declaration-type-group:") + 1), GroupId) = 0 OrElse _
               GroupSlots(GroupId) <> 0 OrElse Schema27Value(RowIndex, 1) <> "symbol" OrElse FblintTsvFieldCount(Payload) <> 2 Then Return 0
            If DeclarationInputInteger(FblintTsvField(Payload, 0), StatementId) = 0 Then Return 0
            Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
            Dim As LongInt OwnerRow = Schema27Find("S", Schema27Value(RowIndex, 2))
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            Dim As String KindText = FblintTsvField(Payload, 1)
            If StatementRow = 0 OrElse OwnerRow = 0 OrElse StatementSlots(StatementRow) <> 0 OrElse _
               Schema20Choice(KindText, "|dim|static|common|extern|const|var|") = 0 OrElse _
               Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "declaration-typing-inputs"), 3) <> "available" Then Return 0
            Dim As LongInt OwnerId = Schema27Number(RowIndex, 2), OwnerClass = Schema27Number(OwnerRow, 3)
            If OwnerClass <> 3 AndAlso OwnerClass <> 8 Then Return 0
            Dim As LongInt StatementOwner = Schema27Number(StatementRow, 4)
            If StatementOwner <> OwnerId AndAlso (StatementOwner <> 0 OrElse OwnerClass <> 8) Then Return 0
            Dim As LongInt EndRow = Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), "declaration-type-end:" + LTrim(Str(GroupId)))
            Dim As LongInt CountValue
            If EndRow = 0 OrElse DeclarationInputInteger(Schema27Value(EndRow, 4), CountValue) = 0 OrElse _
               CountValue > Schema27Count("K") - InputCount Then Return 0
            GroupCount += 1
            If GroupCount > UBound(Groups) Then
                Dim As LongInt NewBound = UBound(Groups) * 2 + 32
                If NewBound > Schema27Count("K") Then NewBound = Schema27Count("K")
                If NewBound < GroupCount Then Return 0
                ReDim Preserve Groups(0 To NewBound)
            End If
            With Groups(GroupCount)
                .PropertyRow = RowIndex: .StatementRow = StatementRow: .OwnerId = OwnerId
                .KindText = KindText: .Count = CountValue: .Offset = InputCount
            End With
            InputCount += CountValue
            GroupSlots(GroupId) = CLng(GroupCount)
            StatementSlots(StatementRow) = CLng(GroupCount)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ReDim Inputs(0 To InputCount)
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len("declaration-type-")) = "declaration-type-" AndAlso _
           Left(KeyText, Len("declaration-type-group:")) <> "declaration-type-group:" Then
            Dim As LongInt GroupId, Ordinal
            Dim As String GroupText
            Dim As Integer IsEnd = Left(KeyText, Len("declaration-type-end:")) = "declaration-type-end:"
            If IsEnd Then
                GroupText = Mid(KeyText, Len("declaration-type-end:") + 1)
            ElseIf Left(KeyText, Len("declaration-type-input:")) = "declaration-type-input:" Then
                Dim As LongInt Separator = InStr(Len("declaration-type-input:") + 1, KeyText, ":")
                If Separator = 0 OrElse DeclarationInputInteger(Mid(KeyText, Separator + 1), Ordinal) = 0 Then Return 0
                GroupText = Mid(KeyText, Len("declaration-type-input:") + 1, Separator - Len("declaration-type-input:") - 1)
            Else
                Return 0
            End If
            If DeclarationInputInteger(GroupText, GroupId) = 0 OrElse GroupSlots(GroupId) = 0 Then Return 0
            Dim As LongInt Slot = GroupSlots(GroupId)
            With Groups(Slot)
                If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Number(RowIndex, 2) <> .OwnerId OrElse _
                   Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(.PropertyRow).ModuleOrdinal Then Return 0
                If IsEnd Then
                    .EndCount += 1: If .EndCount <> 1 Then Return 0
                Else
                    If Ordinal > .Count Then Return 0
                    Dim As LongInt InputSlot = .Offset + Ordinal
                    If InputSlot < 1 OrElse InputSlot > UBound(Inputs) OrElse Inputs(InputSlot).PropertyRow <> 0 Then Return 0
                    Dim As String Payload = Schema27Value(RowIndex, 4)
                    Dim As LongInt SymbolId, InitializerValue, SourceId
                    If FblintTsvFieldCount(Payload) <> 4 OrElse DeclarationInputInteger(FblintTsvField(Payload, 0), SymbolId) = 0 OrElse _
                       DeclarationInputInteger(FblintTsvField(Payload, 3), SourceId) = 0 Then Return 0
                    Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(SourceId)))
                    If SourceRow = 0 OrElse Schema27Rows(SourceRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
                    Dim As String WrittenType = FblintTsvField(Payload, 1), InitializerText = FblintTsvField(Payload, 2)
                    If Schema20Choice(InitializerText, "|0|1|2|3|") = 0 Then Return 0
                    InitializerValue = ValLng(InitializerText)
                    Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(SymbolId)))
                    If SymbolRow = 0 OrElse Schema27Rows(SymbolRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
                    If .KindText = "const" Then
                        If Schema27Number(SymbolRow, 3) <> 2 OrElse InitializerValue <> 2 OrElse _
                           Schema20Choice(WrittenType, "|as|suffix|inferred|") = 0 Then Return 0
                    ElseIf .KindText = "var" Then
                        ' VAR requires an initializer and infers a concrete
                        ' type. It is not a legacy implicitly typed DIM.
                        If Schema27Number(SymbolRow, 3) <> 1 OrElse InitializerValue <> 2 OrElse _
                           WrittenType <> "inferred" Then Return 0
                    Else
                        If Schema27Number(SymbolRow, 3) <> 1 OrElse Schema20Choice(WrittenType, "|as|suffix|implicit|") = 0 OrElse _
                           (.KindText = "extern" AndAlso InitializerValue <> 0) Then Return 0
                    End If
                    If InitializerValue = 3 Then
                        Dim As LongInt DataType = Schema27Number(SymbolRow, 4)
                        ' A records retain fixed dimensions or a runtime-rank
                        ' marker. Neither can describe a scalar initializer.
                        If ArraySeen(SymbolRow) <> 0 OrElse _
                           ((DataType And &H1E0) = 0 AndAlso DeclarationInputScalarBase(DataType, Schema27Rows(SymbolRow).ModuleOrdinal) = 0) Then Return 0
                    End If
                    With Inputs(InputSlot)
                        .PropertyRow = RowIndex: .GroupSlot = Slot: .SymbolRow = SymbolRow
                        .WrittenType = WrittenType: .InitializerKind = CInt(InitializerValue): .SourceId = SourceId
                    End With
                    If WrittenType = "implicit" OrElse WrittenType = "inferred" Then .HasImplicit = -1 Else .HasExplicit = -1
                    If InitializerValue = 2 Then .HasInitializer = -1
                End If
            End With
        ElseIf KeyText = "formal-written-type" Then
            Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(RowIndex, 2))
            Dim As String ValueText = Schema27Value(RowIndex, 4)
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse SymbolRow = 0 OrElse FormalSeen(SymbolRow) <> 0 OrElse _
               Schema27Number(SymbolRow, 3) <> 4 OrElse Schema27Rows(SymbolRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               Schema20Choice(ValueText, "|as|suffix|implicit|vararg|") = 0 OrElse _
               Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), "formal-span-kind") = 0 OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), "declaration-typing-inputs"), 3) <> "available" Then Return 0
            If (ValueText = "vararg") <> (Schema27Value(Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), "formal-accepted-mode"), 4) = "4") Then Return 0
            FormalSeen(SymbolRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To GroupCount
        If Groups(Slot).EndCount <> 1 Then Return 0
    Next Slot
    For Slot As LongInt = 1 To InputCount
        If Inputs(Slot).PropertyRow = 0 Then Return 0
    Next Slot
    RowIndex = Schema27First("S")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), "declaration-typing-inputs"), 3) = "available" AndAlso _
           Schema27Find("K", "symbol", Schema27Value(RowIndex, 1), "formal-span-kind") > 0 AndAlso FormalSeen(RowIndex) = 0 Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        ' These parser keyword IDs cover stand-alone declaration dispatches.
        ' STATIC procedures and EXTERN blocks take the compound route; FOR
        ' counters belong to FOR and never create a stand-alone DIM group.
        Dim As LongInt TokenValue = Schema27Number(RowIndex, 9)
        If (TokenValue = 306 OrElse TokenValue = 307 OrElse TokenValue = 308 OrElse TokenValue = 309 OrElse TokenValue = 311 OrElse TokenValue = 335) AndAlso _
           Schema27Value(Schema27Find("STE", Schema27Value(RowIndex, 1)), 2) = "declaration" AndAlso _
           Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), "declaration-typing-inputs"), 3) = "available" AndAlso _
           ProcedureStatement(RowIndex) = 0 AndAlso StatementSlots(RowIndex) = 0 Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function Schema27ValidateDeclarationTypes() As Integer
    Dim As DeclarationInputGroup Groups()
    Dim As DeclarationTypeInput Inputs()
    Dim As LongInt GroupCount, InputCount
    Return IndexDeclarationTypes(Groups(), GroupCount, Inputs(), InputCount)
End Function

#EndIf
' end of fb_linter_declaration_inputs.bi
