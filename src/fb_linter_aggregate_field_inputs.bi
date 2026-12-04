' Project: fb-linter compiler aggregate metadata
' File: fb_linter_aggregate_field_inputs.bi
' Purpose: Validate completed ordered source-field membership.
' Responsibilities: Exact counts, unique fields, native ownership and bounds.
' This file intentionally does NOT infer field order from names or offsets.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_AGGREGATE_FIELD_INPUTS_BI
#Define FB_LINTER_AGGREGATE_FIELD_INPUTS_BI

Function AggregateFieldOrderAvailable(ByVal ModuleOrdinal As LongInt) As Integer
    Return Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "aggregate-field-order"), 3) = "available"
End Function

' The backend field chain also contains compiler-generated array descriptors.
' Source policies use the separately counted declaration order, validated by
' Schema27ValidateAggregateFields, so backend storage cannot become an API field.
Function AggregateDeclaredFieldId(ByVal OwnerId As LongInt, ByVal Ordinal As LongInt) As LongInt
    If OwnerId < 1 OrElse Ordinal < 1 Then Return 0
    Dim As String OwnerText = LTrim(Str(OwnerId))
    Dim As LongInt OwnerRow = Schema27Find("T", OwnerText)
    Dim As LongInt CountRow = Schema27Find("K", "symbol", OwnerText, "declared-field-count")
    If OwnerRow = 0 OrElse CountRow = 0 OrElse Ordinal > Schema27Number(CountRow, 4) Then Return 0
    Dim As LongInt PropertyRow = Schema27Find("K", "symbol", OwnerText, "declared-field:" + LTrim(Str(Ordinal)))
    Dim As LongInt FieldId = Schema27Number(PropertyRow, 4)
    Dim As LongInt FieldRow = Schema27Find("T", LTrim(Str(FieldId)))
    If PropertyRow = 0 OrElse FieldRow = 0 OrElse _
       Schema27Value(FieldRow, 3) <> "field" OrElse Schema27Value(FieldRow, 18) <> "source" OrElse _
       Schema27Value(FieldRow, 8) <> OwnerText OrElse _
       Schema27Rows(FieldRow).ModuleOrdinal <> Schema27Rows(OwnerRow).ModuleOrdinal Then Return 0
    Return FieldId
End Function

Function Schema27ValidateAggregateFields() As Integer
    Dim As Long Counts(), FieldOwners()
    ReDim Counts(0 To Schema27RowCount)
    ReDim FieldOwners(0 To Schema27RowCount)
    Dim As LongInt WorkLeft = 4 * SCHEMA27_ROW_LIMIT
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len("declared-field:")) = "declared-field:" Then
            If Schema27Value(RowIndex, 1) <> "symbol" Then Return 0
            Dim As String OwnerText = Schema27Value(RowIndex, 2)
            ' Snapshot properties can repeat. Validate the final value once;
            ' the complete list describes the finalized native member table.
            If Schema27Find("K", "symbol", OwnerText, KeyText) = RowIndex Then
                Dim As LongInt OwnerRow = Schema27Find("T", OwnerText)
                Dim As LongInt FieldRow = Schema27Find("T", Schema27Value(RowIndex, 4))
                Dim As LongInt Ordinal, ExpectedCount
                Dim As LongInt CountRow = Schema27Find("K", "symbol", OwnerText, "declared-field-count")
                If Schema27Value(RowIndex, 1) <> "symbol" OrElse OwnerRow = 0 OrElse FieldRow = 0 OrElse CountRow = 0 OrElse _
                   AggregateFieldOrderAvailable(Schema27Rows(RowIndex).ModuleOrdinal) = 0 OrElse _
                   Schema27Number(Schema27Find("S", OwnerText), 3) <> 10 OrElse _
                   Schema27Value(Schema27Find("K", "symbol", OwnerText, "layout-finalized"), 4) <> "1" OrElse _
                   Schema20Decimal(Mid(KeyText, Len("declared-field:") + 1), 0) = 0 OrElse _
                   FblintParseSemanticInteger(Mid(KeyText, Len("declared-field:") + 1), Ordinal) = 0 OrElse _
                   FblintParseSemanticInteger(Schema27Value(CountRow, 4), ExpectedCount) = 0 OrElse _
                   Mid(KeyText, Len("declared-field:") + 1) <> LTrim(Str(Ordinal)) OrElse _
                   Ordinal < 1 OrElse Ordinal > ExpectedCount OrElse ExpectedCount > Schema27Count("T") OrElse _
                   Schema27Value(FieldRow, 3) <> "field" OrElse Schema27Value(FieldRow, 18) <> "source" OrElse _
                   Schema27Value(FieldRow, 8) <> OwnerText OrElse FieldOwners(FieldRow) <> 0 OrElse _
                   Schema27Rows(OwnerRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
                   Schema27Rows(FieldRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
                Counts(OwnerRow) += 1
                FieldOwners(FieldRow) = CLng(OwnerRow)
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("T")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String SymbolText = Schema27Value(RowIndex, 1)
        If Schema27Find("T", SymbolText) = RowIndex AndAlso AggregateFieldOrderAvailable(Schema27Rows(RowIndex).ModuleOrdinal) Then
            If Schema27Number(Schema27Find("S", SymbolText), 3) = 10 AndAlso _
               Schema27Value(Schema27Find("K", "symbol", SymbolText, "layout-finalized"), 4) = "1" Then
                Dim As LongInt CountRow = Schema27Find("K", "symbol", SymbolText, "declared-field-count")
                Dim As LongInt ExpectedCount
                If CountRow = 0 OrElse FblintParseSemanticInteger(Schema27Value(CountRow, 4), ExpectedCount) = 0 OrElse _
                   ExpectedCount < 0 OrElse ExpectedCount > Schema27Count("T") OrElse Counts(RowIndex) <> ExpectedCount Then Return 0
            ElseIf Schema27Value(RowIndex, 3) = "field" AndAlso Schema27Value(RowIndex, 18) = "source" Then
                Dim As LongInt OwnerRow = Schema27Find("T", Schema27Value(RowIndex, 8))
                If OwnerRow > 0 AndAlso Schema27Value(Schema27Find("K", "symbol", Schema27Value(OwnerRow, 1), "layout-finalized"), 4) = "1" AndAlso _
                   FieldOwners(RowIndex) <> OwnerRow Then Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_aggregate_field_inputs.bi
