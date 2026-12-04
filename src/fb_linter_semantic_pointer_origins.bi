' Project: fb-linter compiler integration
' File: fb_linter_semantic_pointer_origins.bi
' Purpose: Validate original pointer access inputs before address lowering.
' Responsibilities: Independent group coverage, exact inputs and source ownership.
' This file intentionally does NOT infer whether an access executes or is safe.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_POINTER_ORIGINS_BI
#Define FB_LINTER_SEMANTIC_POINTER_ORIGINS_BI

Function Schema27ValidatePointerOrigins() As Integer
    Dim As UByte Marked()
    ReDim Marked(0 To Schema27RowCount)
    Dim As LongInt WorkLeft = 4 * SCHEMA27_ROW_LIMIT
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String RoleText = Schema27Value(RowIndex, 5)
        If RoleText = "pointer-dereference-input" OrElse RoleText = "pointer-index-input" Then
            Dim As String ResultText = Schema27Value(RowIndex, 2)
            Dim As String InputText = Schema27Value(RowIndex, 4)
            Dim As LongInt ResultRow = Schema27Subject("expression", ResultText)
            Dim As LongInt InputRow = Schema27Subject("expression", InputText)
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            If Schema27Value(RowIndex, 1) <> "expression" OrElse Schema27Value(RowIndex, 3) <> "expression" OrElse _
               ResultRow = 0 OrElse InputRow = 0 Then Return 0
            If Schema27Rows(ResultRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(InputRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Number(InputRow, 1) >= Schema27Number(ResultRow, 1) OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "pointer-access-origins"), 3) <> "available" Then Return 0
            Dim As String PrefixText = IIf(RoleText = "pointer-dereference-input", "pointer-dereference-", "pointer-index-")
            Dim As String DetailText = IIf(RoleText = "pointer-dereference-input", "count", "index")
            Dim As UByte BitValue = IIf(RoleText = "pointer-dereference-input", 1, 2)
            If (Marked(ResultRow) And BitValue) <> 0 Then Return 0
            Dim As LongInt OperandProperty = Schema27StorageProperty(RowIndex, "expression", ResultText, PrefixText + "operand")
            Dim As LongInt DetailProperty = Schema27StorageProperty(RowIndex, "expression", ResultText, PrefixText + DetailText)
            If OperandProperty = 0 OrElse DetailProperty = 0 OrElse _
               Schema27Value(OperandProperty, 4) <> InputText OrElse _
               Schema27Value(DetailProperty, 4) <> Schema27Value(RowIndex, 6) Then Return 0
            Dim As String StatementText = Schema27Value(Schema27Find("OWN", "expression", ResultText), 3)
            If Len(StatementText) = 0 OrElse Schema27Value(Schema27Find("STE", StatementText), 3) <> "parsed" OrElse _
               Schema27Value(Schema27Find("OWN", "expression", InputText), 3) <> StatementText Then Return 0
            If BitValue = 2 Then
                Dim As String IndexText = Schema27Value(RowIndex, 6)
                Dim As LongInt IndexRow = Schema27Subject("expression", IndexText)
                If IndexRow = 0 OrElse Schema27Rows(IndexRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                   Schema27Number(IndexRow, 1) >= Schema27Number(ResultRow, 1) OrElse _
                   Schema27Value(Schema27Find("OWN", "expression", IndexText), 3) <> StatementText Then Return 0
            End If
            Marked(ResultRow) Or= BitValue
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Earlier producers did not promise independent pointer origins. Their
    ' typed property groups remain readable, but cannot satisfy a new consumer.
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String PropertyText = Schema27Value(RowIndex, 3)
        If PropertyText = "pointer-dereference-operand" OrElse PropertyText = "pointer-index-operand" Then
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "pointer-access-origins"), 3) = "available" Then
                Dim As LongInt ResultRow = Schema27Subject("expression", Schema27Value(RowIndex, 2))
                Dim As UByte BitValue = IIf(PropertyText = "pointer-dereference-operand", 1, 2)
                If ResultRow = 0 OrElse (Marked(ResultRow) And BitValue) = 0 Then Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_pointer_origins.bi
