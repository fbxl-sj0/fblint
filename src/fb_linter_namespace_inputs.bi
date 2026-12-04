' Project: fb-linter compiler integration
' File: fb_linter_namespace_inputs.bi
' Purpose: Validate the parser's named or anonymous namespace openings.
' Responsibilities: Block coverage, selected symbols and canonical ownership.
' This file intentionally does NOT classify namespace names or parse source text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NAMESPACE_INPUTS_BI
#Define FB_LINTER_NAMESPACE_INPUTS_BI

Const NAMESPACE_INPUT_PREFIX As String = "namespace-declaration:"
Const NAMESPACE_INPUT_FEATURE As String = "namespace-declaration-inputs"

Type NamespaceDeclarationInput
    PropertyRow As LongInt
    StatementRow As LongInt
    NamespaceRow As LongInt
    AnonymousFlag As Integer
End Type

Function IndexNamespaceDeclarations(Inputs() As NamespaceDeclarationInput) As Integer
    ' Index by validated model row, not potentially sparse producer identities.
    ReDim Inputs(0 To Schema27RowCount)
    Dim As LongInt WorkLeft = 8 * SCHEMA27_ROW_LIMIT, RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String Key = Schema27Value(RowIndex, 3)
        If Left(Key, Len(NAMESPACE_INPUT_PREFIX)) = NAMESPACE_INPUT_PREFIX Then
            Dim As String Payload = Schema27Value(RowIndex, 4)
            WorkLeft -= Len(Key) + Len(Payload)
            If WorkLeft < 0 OrElse Len(Key) > 64 OrElse Len(Payload) > 128 OrElse _
               FblintTsvFieldCount(Payload) <> 3 Then Return 0
            Dim As LongInt BlockId, StatementId, NamespaceId
            If AssignmentInputDecimal(Mid(Key, Len(NAMESPACE_INPUT_PREFIX) + 1), 1, BlockId) = 0 OrElse _
               AssignmentInputDecimal(FblintTsvField(Payload, 0), 1, StatementId) = 0 OrElse _
               AssignmentInputDecimal(FblintTsvField(Payload, 1), 1, NamespaceId) = 0 OrElse _
               Schema20Flag(FblintTsvField(Payload, 2)) = 0 Then Return 0
            Dim As LongInt BlockRow = Schema27Find("BLK", LTrim(Str(BlockId)))
            Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
            Dim As LongInt NamespaceRow = Schema27Subject("symbol", LTrim(Str(NamespaceId)))
            Dim As String OwnerText = Schema27Value(RowIndex, 2)
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse BlockRow = 0 OrElse StatementRow = 0 OrElse _
               NamespaceRow = 0 OrElse Schema27Subject("symbol", OwnerText) = 0 OrElse _
               Schema27Value(BlockRow, 5) <> "namespace" OrElse _
               Schema27Value(BlockRow, 3) <> LTrim(Str(StatementId)) OrElse _
               Schema27Value(BlockRow, 4) <> OwnerText OrElse Schema27Value(StatementRow, 4) <> OwnerText OrElse _
               Schema27Number(NamespaceRow, 3) <> 8 OrElse _
               Schema27Rows(BlockRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               Schema27Rows(StatementRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               Schema27Rows(NamespaceRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), _
                   NAMESPACE_INPUT_FEATURE), 3) <> "available" OrElse Inputs(BlockRow).PropertyRow > 0 Then Return 0
            With Inputs(BlockRow)
                .PropertyRow = RowIndex: .StatementRow = StatementRow: .NamespaceRow = NamespaceRow
                .AnonymousFlag = (FblintTsvField(Payload, 2) = "1")
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 5) = "namespace" AndAlso _
           Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), _
               NAMESPACE_INPUT_FEATURE), 3) = "available" Then
            If Inputs(RowIndex).PropertyRow = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function Schema27ValidateNamespaceDeclarations() As Integer
    Dim As NamespaceDeclarationInput Inputs()
    Return IndexNamespaceDeclarations(Inputs())
End Function

#EndIf
' end of fb_linter_namespace_inputs.bi
