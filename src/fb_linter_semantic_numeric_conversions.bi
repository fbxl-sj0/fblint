' Project: fb-linter compiler integration
' File: fb_linter_semantic_numeric_conversions.bi
' Purpose: Validate shared numeric inputs before compiler conversion lowering.
' Responsibilities: Actual input types, parser sites, occurrence edges and module closure.
' This file intentionally does NOT evaluate source text or select warnings.
#Ifndef FB_LINTER_SEMANTIC_NUMERIC_CONVERSIONS_BI
#Define FB_LINTER_SEMANTIC_NUMERIC_CONVERSIONS_BI

' The selected E is the actual typed value at this boundary. The original E
' owns only source provenance: a folded node can retain an older parser ID.
' Arrays belong to one synchronous model visit and contain no owned ASTs.
Type NumericConversionInput
    PropertyRow As LongInt
    OriginalRow As LongInt
    SelectedRow As LongInt
    TargetDataType As LongInt
    IsExplicit As Integer
End Type

Private Function NumericConversionScalar(ByVal DataTypeId As LongInt, ByVal ModuleOrdinal As LongInt) As Integer
    ' A scalar can retain its base CONST qualifier and ABI mangling bits.
    ' Pointer levels, pointer-only qualifiers and the INVALID sentinel are
    ' not scalar numeric domains, even when their low five bits name BYTE.
    Const ScalarTypeMask As LongInt = &H1F8021Fll
    If DataTypeId < 0 OrElse (DataTypeId And Not ScalarTypeMask) <> 0 Then Return 0
    Return (Schema27NumericPrimitiveClass(DataTypeId, ModuleOrdinal) <> 0)
End Function

Function NumericConversionInputsAvailable(ByVal ModuleOrdinal As LongInt) As Integer
    Return Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "source-numeric-conversions"), 3) = "available"
End Function

Function IndexNumericConversionInputs(Inputs() As NumericConversionInput, ByRef InputCount As LongInt) As Integer
    InputCount = 0
    Dim As Long Slots(), ModuleCounts(), CountRows()
    Dim As UByte Marked()
    ReDim Slots(0 To Schema27RowCount): ReDim Marked(0 To Schema27RowCount)
    ReDim ModuleCounts(0 To Schema27Count("M")): ReDim CountRows(0 To Schema27Count("M"))
    ReDim Inputs(0 To Schema27Count("K"))
    Dim As LongInt WorkLeft = 4 * SCHEMA27_ROW_LIMIT
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        Dim As String PropertyText = Schema27Value(RowIndex, 3)
        If Left(PropertyText, Len("numeric-conversion-count:")) = "numeric-conversion-count:" Then
            Dim As LongInt OwnerRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
            Dim As String CountText = Schema27Value(RowIndex, 4)
            Dim As LongInt ExpectedCount
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse OwnerRow = 0 OrElse _
               Schema27Number(OwnerRow, 3) <> 8 OrElse Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               PropertyText <> "numeric-conversion-count:" + LTrim(Str(ModuleOrdinal)) OrElse _
               CountRows(ModuleOrdinal) <> 0 OrElse NumericConversionInputsAvailable(ModuleOrdinal) = 0 OrElse _
               Schema20Decimal(CountText, 0) = 0 OrElse FblintParseSemanticInteger(CountText, ExpectedCount) = 0 OrElse _
               ExpectedCount < 0 OrElse ExpectedCount > Schema27RowCount Then Return 0
            CountRows(ModuleOrdinal) = CLng(RowIndex)
        ElseIf PropertyText = "numeric-conversion-input" Then
            Dim As LongInt SelectedRow = Schema27Subject("expression", Schema27Value(RowIndex, 2))
            Dim As String Payload = Schema27Value(RowIndex, 4)
            If Schema27Value(RowIndex, 1) <> "expression" OrElse SelectedRow = 0 OrElse _
               Slots(SelectedRow) <> 0 OrElse Schema27Rows(SelectedRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Number(SelectedRow, 2) <> 0 OrElse Schema27Number(SelectedRow, 14) <> 0 OrElse _
               NumericConversionScalar(Schema27Number(SelectedRow, 12), ModuleOrdinal) = 0 OrElse _
               NumericConversionInputsAvailable(ModuleOrdinal) = 0 OrElse FblintTsvFieldCount(Payload) <> 3 Then Return 0
            ' CONST snapshots must retain their actual value. Losing C cannot
            ' silently turn a proven fitting value into an unknown warning.
            ' The stable transport deliberately withholds exact 128-bit values.
            Dim As LongInt ValueRow = Schema27Find("C", "expression", Schema27Value(SelectedRow, 1))
            Dim As LongInt Dtype = Schema27Number(SelectedRow, 12), BaseType = Dtype And 31
            Dim As String PrimitiveName = Schema27PrimitiveName(Dtype, ModuleOrdinal)
            If Schema27Number(SelectedRow, 8) = 16 AndAlso _
               PrimitiveName <> "integer128" AndAlso PrimitiveName <> "uinteger128" Then
                If ValueRow = 0 Then Return 0
                If Schema27NumericPrimitiveClass(Dtype, ModuleOrdinal) = 2 Then
                    If Schema27Value(ValueRow, 3) <> "float64-bits" Then Return 0
                Else
                    Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(ModuleOrdinal)), LTrim(Str(BaseType)))
                    Dim As String ValueKind = IIf(Schema27Number(TypeRow, 6) <> 0, "signed", "unsigned")
                    If Schema27Value(ValueRow, 3) <> ValueKind Then Return 0
                    ' Boolean constants are normalized by the compiler. A raw
                    ' signed byte such as 1 or -2 is not an exact FB truth value.
                    If BaseType = 1 AndAlso Schema27Value(ValueRow, 4) <> "0" AndAlso _
                       Schema27Value(ValueRow, 4) <> "-1" Then Return 0
                End If
            ElseIf ValueRow <> 0 Then
                Return 0
            End If
            Dim As String OriginalText = FblintTsvField(Payload, 0), TargetText = FblintTsvField(Payload, 1)
            Dim As String ExplicitText = FblintTsvField(Payload, 2)
            Dim As LongInt OriginalId, TargetDataType
            If Schema20Decimal(OriginalText, 0) = 0 OrElse FblintParseSemanticInteger(OriginalText, OriginalId) = 0 OrElse _
               Schema20Decimal(TargetText, 0) = 0 OrElse FblintParseSemanticInteger(TargetText, TargetDataType) = 0 OrElse _
               (ExplicitText <> "0" AndAlso ExplicitText <> "1") OrElse NumericConversionScalar(TargetDataType, ModuleOrdinal) = 0 Then Return 0
            Dim As LongInt OriginalRow = Schema27Subject("expression", OriginalText)
            If OriginalRow = 0 OrElse OriginalId >= Schema27Number(SelectedRow, 1) OrElse _
               Schema27Rows(OriginalRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Find("Y", LTrim(Str(ModuleOrdinal)), LTrim(Str(TargetDataType And 31))) = 0 Then Return 0
            Dim As String StatementId = Schema27Value(Schema27Find("OWN", "expression", OriginalText), 3)
            Dim As LongInt StatementRow = Schema27Find("ST", StatementId)
            If StatementRow = 0 OrElse Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Value(Schema27Find("STE", StatementId), 3) <> "parsed" OrElse _
               Schema27Value(Schema27Find("OWN", "expression", Schema27Value(SelectedRow, 1)), 3) <> StatementId Then Return 0
            InputCount += 1: ModuleCounts(ModuleOrdinal) += 1
            With Inputs(InputCount)
                .PropertyRow = RowIndex: .OriginalRow = OriginalRow: .SelectedRow = SelectedRow
                .TargetDataType = TargetDataType: .IsExplicit = (ExplicitText = "1")
            End With
            Slots(SelectedRow) = CLng(InputCount)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 5) = "parsed-numeric-conversion" Then
            Dim As LongInt OriginalRow = Schema27Subject("expression", Schema27Value(RowIndex, 2))
            Dim As LongInt SelectedRow = Schema27Subject("expression", Schema27Value(RowIndex, 4))
            If Schema27Value(RowIndex, 1) <> "expression" OrElse Schema27Value(RowIndex, 3) <> "expression" OrElse _
               Schema27Value(RowIndex, 6) <> "0" OrElse OriginalRow = 0 OrElse SelectedRow = 0 Then Return 0
            Dim As LongInt Slot = Slots(SelectedRow)
            If Slot = 0 OrElse Marked(SelectedRow) OrElse Inputs(Slot).OriginalRow <> OriginalRow OrElse _
               Schema27Rows(SelectedRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
            Marked(SelectedRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To InputCount
        If Marked(Inputs(Slot).SelectedRow) = 0 Then Return 0
    Next Slot
    ' A positive availability declaration promises a count even for an empty
    ' module. This catches lost property/edge pairs and missing empty groups.
    For ModuleOrdinal As LongInt = 1 To UBound(ModuleCounts)
        If NumericConversionInputsAvailable(ModuleOrdinal) Then
            If CountRows(ModuleOrdinal) = 0 OrElse _
               Schema27Number(CountRows(ModuleOrdinal), 4) <> ModuleCounts(ModuleOrdinal) Then Return 0
        ElseIf CountRows(ModuleOrdinal) <> 0 OrElse ModuleCounts(ModuleOrdinal) <> 0 Then
            Return 0
        End If
    Next ModuleOrdinal
    Return -1
End Function

Function Schema27ValidateNumericConversions() As Integer
    Dim As NumericConversionInput Inputs()
    Dim As LongInt InputCount
    Return IndexNumericConversionInputs(Inputs(), InputCount)
End Function

#EndIf
' end of fb_linter_semantic_numeric_conversions.bi
