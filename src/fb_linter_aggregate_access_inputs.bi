' Project: fb-linter compiler aggregate inputs
' File: fb_linter_aggregate_access_inputs.bi
' Purpose: Validate complete parser-owned aggregate visibility sections.
' Responsibilities: Body ownership, ordered sections and bounded indexing.
' This file intentionally does NOT parse type bodies or apply style policy.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_AGGREGATE_ACCESS_INPUTS_BI
#Define FB_LINTER_AGGREGATE_ACCESS_INPUTS_BI

Type AggregateBodyInput
    PropertyRow As LongInt
    SymbolRow As LongInt
    StatementRow As LongInt
    BlockRow As LongInt
    FirstAccess As LongInt
    AccessCount As LongInt
End Type

Type AggregateAccessInput
    PropertyRow As LongInt
    StatementRow As LongInt
    BodySlot As LongInt
    AccessText As String
End Type

' Every sweep consumes one unit per retained row, including unrelated facts.
Const AGGREGATE_ACCESS_WORK_LIMIT As LongInt = 8 * SCHEMA27_ROW_LIMIT
' FBC 1.20.4 FBSYMBOLCLASS_STRUCT, also used for anonymous aggregates.
Const AGGREGATE_ACCESS_STRUCT_CLASS As LongInt = 10

Private Function AggregateAccessAvailable(ByVal ModuleOrdinal As LongInt) As Integer
    Return Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "aggregate-access-sections"), 3) = "available"
End Function

Private Function AggregateBodyHeader(ByVal RowIndex As LongInt, HeaderBlocks() As Long, _
    ByRef Body As AggregateBodyInput) As Integer
    Dim As LongInt StatementId
    If Schema27Value(RowIndex, 1) <> "symbol" OrElse _
       DeclarationInputInteger(Schema27Value(RowIndex, 4), StatementId) = 0 Then Return 0
    With Body
        .PropertyRow = RowIndex
        .SymbolRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
        .StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If .SymbolRow = 0 OrElse .StatementRow = 0 OrElse _
           Schema27Number(.SymbolRow, 3) <> AGGREGATE_ACCESS_STRUCT_CLASS OrElse _
           Schema27Rows(.SymbolRow).ModuleOrdinal <> ModuleOrdinal OrElse _
           Schema27Rows(.StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse AggregateAccessAvailable(ModuleOrdinal) = 0 Then Return 0
        .BlockRow = HeaderBlocks(.StatementRow)
        If .BlockRow = 0 Then Return 0
        Dim As String SymbolId = Schema27Value(RowIndex, 2)
        Dim As LongInt TypeRow = Schema27Find("T", SymbolId), LayoutRow = Schema27Find("U", SymbolId)
        Dim As LongInt CountRow = Schema27Find("K", "symbol", SymbolId, "aggregate-access-count")
        If TypeRow = 0 OrElse LayoutRow = 0 OrElse CountRow = 0 Then Return 0
        If Schema27Value(LayoutRow, 2) <> Schema27Value(.BlockRow, 5) Then Return 0
        If Schema27Value(Schema27Find("STE", LTrim(Str(StatementId))), 3) <> "parsed" Then Return 0
        If DeclarationInputInteger(Schema27Value(CountRow, 4), .AccessCount, 0) = 0 Then Return 0
        If Schema27Value(LayoutRow, 2) = "union" AndAlso .AccessCount <> 0 Then Return 0
    End With
    Return -1
End Function

Function IndexAggregateAccess(Bodies() As AggregateBodyInput, ByRef BodyCount As LongInt, _
    Accesses() As AggregateAccessInput, ByRef AccessCount As LongInt) As Integer
    BodyCount = 0: AccessCount = 0
    Dim As Long HeaderBlocks(), BodySlots(), BlockBodies()
    Dim As UByte StatementSeen()
    ReDim HeaderBlocks(0 To Schema27RowCount)
    ReDim BodySlots(0 To Schema27RowCount)
    ReDim BlockBodies(0 To Schema27RowCount)
    ReDim StatementSeen(0 To Schema27RowCount)
    Dim As LongInt WorkLeft = AGGREGATE_ACCESS_WORK_LIMIT, RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema20Choice(Schema27Value(RowIndex, 5), "|type|union|") Then
            Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
            If HeaderRow = 0 OrElse HeaderBlocks(HeaderRow) <> 0 Then Return 0
            HeaderBlocks(HeaderRow) = CLng(RowIndex)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 3) = "aggregate-body-statement" Then BodyCount += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ReDim Bodies(0 To BodyCount)
    Dim As LongInt Slot
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 3) = "aggregate-body-statement" Then
            Slot += 1
            If Slot > BodyCount OrElse AggregateBodyHeader(RowIndex, HeaderBlocks(), Bodies(Slot)) = 0 Then Return 0
            With Bodies(Slot)
                If BodySlots(.SymbolRow) <> 0 OrElse BlockBodies(.BlockRow) <> 0 Then Return 0
                BodySlots(.SymbolRow) = CLng(Slot): BlockBodies(.BlockRow) = CLng(Slot)
                .FirstAccess = AccessCount
                AccessCount += .AccessCount
                If AccessCount > Schema27RowCount Then Return 0
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ReDim Accesses(0 To AccessCount)
    Dim As UByte CountSeen()
    ReDim CountSeen(0 To BodyCount)
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If KeyText = "aggregate-access-count" OrElse Left(KeyText, Len("aggregate-access-section:")) = "aggregate-access-section:" Then
            Dim As LongInt SymbolRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse SymbolRow = 0 Then Return 0
            Slot = BodySlots(SymbolRow): If Slot = 0 Then Return 0
            If Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(Bodies(Slot).PropertyRow).ModuleOrdinal Then Return 0
            If KeyText = "aggregate-access-count" Then
                If CountSeen(Slot) <> 0 Then Return 0
                CountSeen(Slot) = 1
            Else
                Dim As LongInt Ordinal, StatementId
                Dim As String Payload = Schema27Value(RowIndex, 4)
                If DeclarationInputInteger(Mid(KeyText, Len("aggregate-access-section:") + 1), Ordinal) = 0 OrElse _
                   Ordinal > Bodies(Slot).AccessCount OrElse FblintTsvFieldCount(Payload) <> 2 Then Return 0
                If DeclarationInputInteger(FblintTsvField(Payload, 0), StatementId) = 0 Then Return 0
                Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
                If StatementRow = 0 OrElse StatementSeen(StatementRow) <> 0 Then Return 0
                If Schema27Rows(StatementRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
                   Schema27Value(StatementRow, 3) <> Schema27Value(Bodies(Slot).BlockRow, 1) Then Return 0
                Dim As String Written = FblintTsvField(Payload, 1)
                Dim As LongInt TokenId = Schema27Number(StatementRow, 9)
                ' FBC 1.20.4 PUBLIC/PRIVATE/PROTECTED token codes.
                If (Written = "public" AndAlso TokenId = 380) OrElse _
                   (Written = "private" AndAlso TokenId = 381) OrElse _
                   (Written = "protected" AndAlso TokenId = 382) Then
                Else
                    Return 0
                End If
                Dim As LongInt EndingRow = Schema27Find("STE", LTrim(Str(StatementId)))
                If Schema27Value(EndingRow, 2) <> "aggregate-member" OrElse Schema27Value(EndingRow, 3) <> "parsed" Then Return 0
                Dim As LongInt AccessSlot = Bodies(Slot).FirstAccess + Ordinal
                If Accesses(AccessSlot).PropertyRow <> 0 Then Return 0
                With Accesses(AccessSlot)
                    .PropertyRow = RowIndex: .StatementRow = StatementRow: .BodySlot = Slot: .AccessText = Written
                End With
                StatementSeen(StatementRow) = 1
            End If
        ElseIf KeyText <> "aggregate-body-statement" AndAlso _
               (Left(KeyText, Len("aggregate-body-")) = "aggregate-body-" OrElse _
                Left(KeyText, Len("aggregate-access-")) = "aggregate-access-") Then
            Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For AccessSlot As LongInt = 1 To AccessCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Accesses(AccessSlot).PropertyRow = 0 Then Return 0
    Next AccessSlot
    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema20Choice(Schema27Value(RowIndex, 5), "|type|union|") AndAlso _
           AggregateAccessAvailable(Schema27Rows(RowIndex).ModuleOrdinal) AndAlso BlockBodies(RowIndex) = 0 Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt TokenId = Schema27Number(RowIndex, 9)
        If TokenId >= 380 AndAlso TokenId <= 382 AndAlso AggregateAccessAvailable(Schema27Rows(RowIndex).ModuleOrdinal) AndAlso _
           Schema27Value(Schema27Find("STE", Schema27Value(RowIndex, 1)), 2) = "aggregate-member" AndAlso StatementSeen(RowIndex) = 0 Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function Schema27ValidateAggregateAccess() As Integer
    Dim As AggregateBodyInput Bodies()
    Dim As AggregateAccessInput Accesses()
    Dim As LongInt BodyCount, AccessCount
    Return IndexAggregateAccess(Bodies(), BodyCount, Accesses(), AccessCount)
End Function

#EndIf
' end of fb_linter_aggregate_access_inputs.bi
