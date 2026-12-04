' Project: fb-linter compiler integration
' File: fb_linter_semantic_file_transfers.bi
' Purpose: Validate typed file inputs retained before runtime lowering.
' Responsibilities: Complete pairs, array shapes and accepted statement ownership.
' This file intentionally does NOT infer serialization from object names.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_FILE_TRANSFERS_BI
#Define FB_LINTER_SEMANTIC_FILE_TRANSFERS_BI

Function Schema27FileTransferKind(ByVal ProcedureRow As LongInt) As String
    If Schema27Value(ProcedureRow, 18) <> "runtime" OrElse Schema27Value(ProcedureRow, 3) <> "procedure" Then Return ""
    Dim As String RuntimeAlias = UCase(Schema27Value(ProcedureRow, 15))
    If Schema20Choice(RuntimeAlias, "|FB_FILEPUT|FB_FILEPUTLARGE|FB_FILEPUTSTR|FB_FILEPUTSTRLARGE|FB_FILEPUTARRAY|FB_FILEPUTARRAYLARGE|") Then Return "put"
    Dim As String GetAliases = "|FB_FILEGET|FB_FILEGETLARGE|FB_FILEGETSTR|FB_FILEGETWSTR|FB_FILEGETSTRLARGE|FB_FILEGETWSTRLARGE|" + _
        "FB_FILEGETARRAY|FB_FILEGETARRAYLARGE|FB_FILEGETIOB|FB_FILEGETLARGEIOB|FB_FILEGETSTRIOB|FB_FILEGETWSTRIOB|" + _
        "FB_FILEGETSTRLARGEIOB|FB_FILEGETWSTRLARGEIOB|FB_FILEGETARRAYIOB|FB_FILEGETARRAYLARGEIOB|"
    If Schema20Choice(RuntimeAlias, GetAliases) Then Return "get"
    Return ""
End Function

Function Schema27ValidateFileTransfer(ByVal RowIndex As LongInt, Fields() As String) As Integer
    If Fields(1) <> "expression" OrElse _
       Schema20Choice(Fields(3), "|file-transfer-kind|file-transfer-storage|file-transfer-operand|") = 0 Then Return 0
    Dim As LongInt ExpressionRow = Schema27Subject("expression", Fields(2))
    Dim As LongInt KindRow = Schema27Find("K", "expression", Fields(2), "file-transfer-kind")
    Dim As LongInt StorageRow = Schema27Find("K", "expression", Fields(2), "file-transfer-storage")
    Dim As LongInt OperandProperty = Schema27Find("K", "expression", Fields(2), "file-transfer-operand")
    Dim As String OperandText = Schema27Value(OperandProperty, 4)
    Dim As LongInt OperandRow = Schema27Subject("expression", OperandText)
    If ExpressionRow = 0 OrElse KindRow = 0 OrElse StorageRow = 0 OrElse OperandProperty = 0 OrElse _
       OperandRow = 0 OrElse Schema20Decimal(OperandText, 0) = 0 OrElse _
       Schema27Number(OperandRow, 1) >= Schema27Number(ExpressionRow, 1) OrElse Schema27Number(ExpressionRow, 8) <> 9 Then Return 0
    Dim As String KindText = Schema27Value(KindRow, 4)
    Dim As String StorageText = Schema27Value(StorageRow, 4)
    If Schema20Choice(KindText, "|get|put|") = 0 OrElse _
       Schema20Choice(StorageText, "|scalar|array|") = 0 Then Return 0
    ' 25 is FBC's NIDXARRAY wrapper for a whole-array transfer. Individual
    ' indexed elements are scalar inputs, even when their owner is an array.
    If (StorageText = "array") <> (Schema27Number(OperandRow, 8) = 25) Then Return 0
    Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
    If Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Rows(KindRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(StorageRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Rows(OperandProperty).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(OperandRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
    If Schema27Value(Schema27Find("K", Fields(1), Fields(2), Fields(3)), 4) <> Fields(4) Then Return 0
    Dim As String StatementText = Schema27Value(Schema27Find("OWN", "expression", Fields(2)), 3)
    Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
    If StatementRow = 0 OrElse Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Value(Schema27Find("STE", StatementText), 3) <> "parsed" Then Return 0
    If Schema27Value(Schema27Find("OWN", "expression", OperandText), 3) <> StatementText Then Return 0
    Dim As LongInt ProcedureRow = Schema27Find("T", Schema27Value(ExpressionRow, 13))
    If Schema27FileTransferKind(ProcedureRow) <> KindText Then Return 0
    If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "file-transfer-inputs"), 3) <> "available" Then Return 0
    Return -1
End Function

' Advertised full coverage must survive removal of an entire receipt group.
' Dense row indexes avoid allocating by an adversarial sparse node identity.
Function Schema27ValidateFileTransferCoverage() As Integer
    Dim As UByte Covered()
    ReDim Covered(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeRow = Schema27Subject("node", Schema27Value(RowIndex, 2))
            Dim As LongInt ExpressionRow = Schema27Subject("expression", Schema27Value(RowIndex, 4))
            Dim As String KindText = Schema27Value(Schema27Find("K", "expression", Schema27Value(RowIndex, 4), "file-transfer-kind"), 4)
            If NodeRow > 0 AndAlso ExpressionRow > 0 AndAlso Len(KindText) > 0 AndAlso _
               Schema27Value(NodeRow, 9) = Schema27Value(ExpressionRow, 13) Then Covered(NodeRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Schema27Number(RowIndex, 4) = 9 AndAlso _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "file-transfer-inputs"), 3) = "available" Then
            If Len(Schema27FileTransferKind(Schema27Find("T", Schema27Value(RowIndex, 9)))) > 0 AndAlso Covered(RowIndex) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_file_transfers.bi
