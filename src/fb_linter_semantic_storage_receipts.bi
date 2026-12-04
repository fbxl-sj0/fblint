' Project: fb-linter compiler model reader
' File: fb_linter_semantic_storage_receipts.bi
' Purpose: Validate accepted address inputs and parser-selected storage families.
' Responsibilities: Complete properties, canonical domains and typed identities.
' This file intentionally does NOT derive lifetime or allocation safety warnings.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_STORAGE_RECEIPTS_BI
#Define FB_LINTER_SEMANTIC_STORAGE_RECEIPTS_BI

Function Schema27StorageProperty(ByVal RowIndex As LongInt, ByRef DomainText As String, _
    ByRef IdentityText As String, ByRef PropertyText As String) As LongInt
    Dim As LongInt PropertyRow = Schema27Find("K", DomainText, IdentityText, PropertyText)
    If PropertyRow = 0 OrElse Schema27Rows(PropertyRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
    Return PropertyRow
End Function

Function Schema27ValidateDereference(ByVal RowIndex As LongInt, Fields() As String) As Integer
    If Fields(1) <> "expression" OrElse Schema20Choice(Fields(3), _
       "|pointer-dereference-operand|pointer-dereference-count|") = 0 Then Return 0
    Dim As LongInt ResultRow = Schema27Subject("expression", Fields(2))
    If ResultRow = 0 OrElse Schema27Rows(ResultRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
    Dim As LongInt OperandProperty = Schema27StorageProperty(RowIndex, Fields(1), Fields(2), "pointer-dereference-operand")
    Dim As LongInt CountProperty = Schema27StorageProperty(RowIndex, Fields(1), Fields(2), "pointer-dereference-count")
    If OperandProperty = 0 OrElse CountProperty = 0 Then Return 0
    Dim As String CountText = Schema27Value(CountProperty, 4)
    Dim As String OperandText = Schema27Value(OperandProperty, 4)
    Dim As LongInt CountValue
    If Schema20Decimal(CountText, 0) = 0 OrElse FblintParseSemanticInteger(CountText, CountValue) = 0 Then Return 0
    If CountValue < 1 OrElse CountValue > SCHEMA27_NATIVE_POINTER_DEPTH_LIMIT OrElse Schema20Decimal(OperandText, 0) = 0 Then Return 0
    Dim As LongInt OperandRow = Schema27Subject("expression", OperandText)
    If OperandRow = 0 OrElse Schema27Rows(OperandRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
       Schema27Number(OperandRow, 1) >= Schema27Number(ResultRow, 1) Then Return 0
    Dim As LongInt InputType = Schema27Number(OperandRow, 12) And &H1FF
    If CountValue > ((InputType And &H1E0) Shr 5) Then Return 0
    Return ((Schema27Number(ResultRow, 12) And &H1FF) = InputType - CountValue * 32 AndAlso _
        Schema27Value(ResultRow, 14) = Schema27Value(OperandRow, 14))
End Function

Function Schema27ValidatePointerIndex(ByVal RowIndex As LongInt, Fields() As String) As Integer
    If Fields(1) <> "expression" OrElse Schema20Choice(Fields(3), _
       "|pointer-index-operand|pointer-index-index|") = 0 Then Return 0
    Dim As LongInt ResultRow = Schema27Subject("expression", Fields(2))
    If ResultRow = 0 OrElse Schema27Rows(ResultRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
    Dim As LongInt OperandProperty = Schema27StorageProperty(RowIndex, Fields(1), Fields(2), "pointer-index-operand")
    Dim As LongInt IndexProperty = Schema27StorageProperty(RowIndex, Fields(1), Fields(2), "pointer-index-index")
    If OperandProperty = 0 OrElse IndexProperty = 0 Then Return 0
    Dim As LongInt OperandRow = Schema27Subject("expression", Schema27Value(OperandProperty, 4))
    Dim As LongInt IndexRow = Schema27Subject("expression", Schema27Value(IndexProperty, 4))
    If OperandRow = 0 OrElse IndexRow = 0 Then Return 0
    If Schema27Rows(OperandRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
       Schema27Rows(IndexRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
       Schema27Number(OperandRow, 1) >= Schema27Number(ResultRow, 1) OrElse _
       Schema27Number(IndexRow, 1) >= Schema27Number(ResultRow, 1) Then Return 0
    If (Schema27Number(OperandRow, 12) And &H1E0) = 0 OrElse (Schema27Number(IndexRow, 12) And &H1E0) <> 0 Then Return 0
    Dim As LongInt PrimitiveRow = Schema27Find("Y", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), _
        LTrim(Str(Schema27Number(IndexRow, 12) And 31)))
    Return Schema20Choice(Schema27Value(PrimitiveRow, 3), "|integer|float|")
End Function

Function Schema27ValidateStorageReceipt(ByVal RowIndex As LongInt, Fields() As String) As Integer
    Dim As String PrefixText, KeysText
    Dim As Integer KeyCount
    Dim As String Keys(0 To 6)
    Dim As LongInt SubjectRow, PropertyRow, NumberValue, TargetRow
    If Left(Fields(3), 16) = "pointer-address-" Then
        If Fields(1) <> "expression" Then Return 0
        PrefixText = "pointer-address-": KeyCount = 5
        Keys(0) = "kind": Keys(1) = "dtype": Keys(2) = "subtype": Keys(3) = "operand": Keys(4) = "temporary"
        SubjectRow = Schema27Subject("expression", Fields(2))
        If SubjectRow = 0 OrElse (Schema27Number(SubjectRow, 12) And &H1E0) = 0 Then Return 0
    ElseIf Left(Fields(3), 11) = "memory-new-" Then
        If Fields(1) <> "symbol" Then Return 0
        PrefixText = "memory-new-": KeyCount = 7
        Keys(0) = "kind": Keys(1) = "dtype": Keys(2) = "subtype": Keys(3) = "elements": Keys(4) = "clear": Keys(5) = "placement"
        Keys(6) = "placement-operand"
        SubjectRow = Schema27Subject("symbol", Fields(2))
        If SubjectRow = 0 OrElse Schema27Number(SubjectRow, 3) <> 1 OrElse _
           (Schema27Number(SubjectRow, 7) And &H1000) = 0 Then Return 0
    ElseIf Fields(3) = "memory-release-kind" Then
        If Fields(1) <> "expression" OrElse Schema20Choice(Fields(4), "|scalar|array|") = 0 Then Return 0
        SubjectRow = Schema27Subject("expression", Fields(2))
        If SubjectRow = 0 OrElse (Schema27Number(SubjectRow, 12) And &H1E0) = 0 Then Return 0
        Return (Schema27Rows(SubjectRow).ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal)
    Else
        Return 0
    End If
    If Schema27Rows(SubjectRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
    For KeyIndex As Integer = 0 To KeyCount - 1
        Dim As String PropertyText = PrefixText + Keys(KeyIndex)
        KeysText += "|" + PropertyText
        PropertyRow = Schema27StorageProperty(RowIndex, Fields(1), Fields(2), PropertyText)
        If PropertyRow = 0 Then Return 0
    Next KeyIndex
    KeysText += "|"
    If Schema20Choice(Fields(3), KeysText) = 0 Then Return 0
    Select Case Mid(Fields(3), Len(PrefixText) + 1)
    Case "kind"
        If PrefixText = "pointer-address-" Then Return Schema20Choice(Fields(4), "|address-of|varptr|strptr|")
        Return Schema20Choice(Fields(4), "|scalar|array|")
    Case "placement-operand"
        If Schema20Decimal(Fields(4), 0) = 0 OrElse FblintParseSemanticInteger(Fields(4), NumberValue) = 0 Then Return 0
        Dim As LongInt PlacementRow = Schema27Find("K", Fields(1), Fields(2), "memory-new-placement")
        If (NumberValue > 0) <> (Schema27Value(PlacementRow, 4) = "1") Then Return 0
        If NumberValue = 0 Then Return -1
        TargetRow = Schema27Subject("expression", Fields(4))
        If TargetRow = 0 OrElse Schema27Rows(TargetRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
           (Schema27Number(TargetRow, 12) And &H1E0) = 0 Then Return 0
    Case "clear", "placement", "temporary"
        Return Schema20Choice(Fields(4), "|0|1|")
    Case "elements"
        If Fields(4) = "unknown" Then Return -1
        If Schema20Decimal(Fields(4), 0) = 0 OrElse Len(Fields(4)) > 20 Then Return 0
        If Len(Fields(4)) = 20 AndAlso Fields(4) > "18446744073709551615" Then Return 0
    Case Else
        If Schema20Decimal(Fields(4), 0) = 0 OrElse FblintParseSemanticInteger(Fields(4), NumberValue) = 0 Then Return 0
        Select Case Mid(Fields(3), Len(PrefixText) + 1)
        Case "dtype"
            If ((NumberValue And &H1E0) Shr 5) > 8 OrElse Schema27Find("Y", _
               LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), LTrim(Str(NumberValue And 31))) = 0 Then Return 0
            If PrefixText = "memory-new-" Then
                Dim As LongInt TemporaryType = Schema27Number(SubjectRow, 4)
                If (TemporaryType And 31) <> (NumberValue And 31) OrElse _
                   (TemporaryType And &H1E0) <> (NumberValue And &H1E0) + &H20 Then Return 0
            End If
        Case "subtype"
            If Schema27Subject("symbol", Fields(4), -1) = 0 Then Return 0
            If PrefixText = "memory-new-" AndAlso NumberValue <> Schema27Number(SubjectRow, 5) Then Return 0
        Case "operand"
            TargetRow = Schema27Subject("expression", Fields(4))
            If TargetRow = 0 OrElse Schema27Rows(TargetRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
            If Schema27Number(TargetRow, 1) >= Schema27Number(SubjectRow, 1) Then Return 0
        End Select
    End Select
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_storage_receipts.bi
