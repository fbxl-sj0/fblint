' Project: fb-linter compiler declaration inputs
' File: fb_linter_string_declaration_inputs.bi
' Purpose: Retain scalar dynamic String declaration and initializer identities.
' Responsibilities: Accepted storage, original RHS ownership and complete coverage.
' This file intentionally does NOT parse source or decide initializer policy.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_STRING_DECLARATION_INPUTS_BI
#Define FB_LINTER_STRING_DECLARATION_INPUTS_BI

Type StringDeclarationInput
    PropertyRow As LongInt
    SymbolRow As LongInt
    StatementRow As LongInt
    ExpressionRow As LongInt
    SourceId As LongInt
    KindText As String
End Type

Const STRING_DECLARATION_WORK_LIMIT As LongInt = 4 * SCHEMA27_ROW_LIMIT

Private Function StringDeclarationsAvailable(ByVal ModuleOrdinal As LongInt) As Integer
    Return Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "scalar-string-declarations"), 3) = "available"
End Function

Private Function StringDeclarationStorage(ByVal SymbolRow As LongInt, ArraySeen() As UByte) As Integer
    If SymbolRow = 0 Then Return 0
    Dim As LongInt ClassId = Schema27Number(SymbolRow, 3)
    ' An unqualified String dtype excludes const descriptors and pointer
    ' storage. REF is FBC's reference-storage attribute, not a parameter mode.
    Dim As LongInt Dtype = Schema27Number(SymbolRow, 4)
    Return (ClassId = 1 OrElse ClassId = 12) AndAlso Dtype >= 0 AndAlso Dtype = (Dtype And 31) AndAlso _
        Schema27PrimitiveName(Dtype, Schema27Rows(SymbolRow).ModuleOrdinal) = "string" AndAlso _
        Schema27Number(SymbolRow, 5) = 0 AndAlso (Schema27Number(SymbolRow, 7) And &H40000) = 0 AndAlso ArraySeen(SymbolRow) = 0
End Function

Function IndexStringDeclarations(Inputs() As StringDeclarationInput, ByRef InputCount As LongInt) As Integer
    InputCount = 0
    Dim As Long Slots()
    Dim As UByte ArraySeen(), GroupSeen()
    ReDim Slots(0 To Schema27RowCount)
    ReDim ArraySeen(0 To Schema27RowCount)
    ReDim GroupSeen(0 To Schema27RowCount)
    ' Most property rows describe other facts. Grow the retained string
    ' declarations only as they are found instead of sizing this UDT array
    ' for the complete property table.
    ReDim Inputs(0 To 0)
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If StringDeclarationsAvailable(ModuleOrdinal) AndAlso _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "declaration-typing-inputs"), 3) <> "available" Then Return 0
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = STRING_DECLARATION_WORK_LIMIT, RowIndex = Schema27First("A")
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
        If Left(KeyText, Len("scalar-string-")) = "scalar-string-" Then
            Dim As LongInt SymbolRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            Dim As String Payload = Schema27Value(RowIndex, 4)
            Dim As LongInt StatementId, ExpressionId, SourceId
            If KeyText <> "scalar-string-declaration" OrElse Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               StringDeclarationStorage(SymbolRow, ArraySeen()) = 0 OrElse Slots(SymbolRow) <> 0 OrElse _
               StringDeclarationsAvailable(ModuleOrdinal) = 0 OrElse FblintTsvFieldCount(Payload) <> 4 Then Return 0
            If DeclarationInputInteger(FblintTsvField(Payload, 0), StatementId) = 0 OrElse _
               DeclarationInputInteger(FblintTsvField(Payload, 1), ExpressionId, 0) = 0 OrElse _
               DeclarationInputInteger(FblintTsvField(Payload, 3), SourceId) = 0 Then Return 0
            Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
            Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(SourceId)))
            If StatementRow = 0 OrElse SourceRow = 0 OrElse Schema27Rows(SymbolRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(SourceRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Number(StatementRow, 5) <> SourceId OrElse _
               Schema27Value(Schema27Find("STE", LTrim(Str(StatementId))), 3) <> "parsed" Then Return 0
            Dim As String KindText = FblintTsvField(Payload, 2)
            Dim As LongInt ClassId = Schema27Number(SymbolRow, 3)
            If (ClassId = 12 AndAlso KindText <> "field") OrElse _
               (ClassId = 1 AndAlso Schema20Choice(KindText, "|dim|static|") = 0) Then Return 0
            If KindText = "field" Then
                Dim As String OwnerId = Schema27Value(SymbolRow, 11)
                Dim As LongInt BodyRow = Schema27Find("K", "symbol", OwnerId, "aggregate-body-statement")
                Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
                If BodyRow = 0 OrElse BlockRow = 0 OrElse Schema27Value(BodyRow, 4) <> Schema27Value(BlockRow, 3) OrElse _
                   Schema27Value(Schema27Find("STE", LTrim(Str(StatementId))), 2) <> "aggregate-member" Then Return 0
            End If
            Dim As LongInt ExpressionRow
            If ExpressionId > 0 Then
                ExpressionRow = Schema27Subject("expression", LTrim(Str(ExpressionId)))
                If ExpressionRow = 0 OrElse Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                   Schema27Number(Schema27Find("OWN", "expression", LTrim(Str(ExpressionId))), 3) <> StatementId Then Return 0
            End If
            InputCount += 1
            If InputCount > UBound(Inputs) Then
                Dim As LongInt NewBound = UBound(Inputs) * 2 + 32
                If NewBound > Schema27Count("K") Then NewBound = Schema27Count("K")
                If NewBound < InputCount Then Return 0
                ReDim Preserve Inputs(0 To NewBound)
            End If
            With Inputs(InputCount)
                .PropertyRow = RowIndex: .SymbolRow = SymbolRow: .StatementRow = StatementRow
                .ExpressionRow = ExpressionRow: .SourceId = SourceId: .KindText = KindText
            End With
            Slots(SymbolRow) = CLng(InputCount)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As DeclarationInputGroup Groups()
    Dim As DeclarationTypeInput Declarations()
    Dim As LongInt GroupCount, DeclarationCount
    If IndexDeclarationTypes(Groups(), GroupCount, Declarations(), DeclarationCount) = 0 Then Return 0
    For Ordinal As LongInt = 1 To DeclarationCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With Declarations(Ordinal)
            Dim As LongInt ModuleOrdinal = Schema27Rows(.PropertyRow).ModuleOrdinal
            Dim As String KindText = Groups(.GroupSlot).KindText
            If StringDeclarationsAvailable(ModuleOrdinal) AndAlso (KindText = "dim" OrElse KindText = "static") AndAlso _
               StringDeclarationStorage(.SymbolRow, ArraySeen()) Then
                Dim As LongInt Slot = Slots(.SymbolRow)
                If Slot = 0 OrElse GroupSeen(.SymbolRow) <> 0 Then Return 0
                If Inputs(Slot).StatementRow <> Groups(.GroupSlot).StatementRow OrElse Inputs(Slot).KindText <> KindText OrElse _
                   (.InitializerKind = 0) <> (Inputs(Slot).ExpressionRow = 0) OrElse _
                   (.InitializerKind <> 0 AndAlso .InitializerKind <> 2) Then Return 0
                GroupSeen(.SymbolRow) = 1
            End If
        End With
    Next Ordinal
    For Ordinal As LongInt = 1 To InputCount
        With Inputs(Ordinal)
            If .KindText <> "field" AndAlso GroupSeen(.SymbolRow) = 0 Then Return 0
        End With
    Next Ordinal
    ' B declaration history excludes generated descriptor and constructor
    ' fields. Every accepted user field must still have its default receipt.
    RowIndex = Schema27First("B")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 2) = "declaration" AndAlso StringDeclarationsAvailable(Schema27Rows(RowIndex).ModuleOrdinal) Then
            Dim As LongInt SymbolRow = Schema27Subject("symbol", Schema27Value(RowIndex, 1))
            If StringDeclarationStorage(SymbolRow, ArraySeen()) AndAlso Schema27Number(SymbolRow, 3) = 12 AndAlso Slots(SymbolRow) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function Schema27ValidateStringDeclarations() As Integer
    Dim As StringDeclarationInput Inputs()
    Dim As LongInt InputCount
    Return IndexStringDeclarations(Inputs(), InputCount)
End Function

#EndIf
' end of fb_linter_string_declaration_inputs.bi
