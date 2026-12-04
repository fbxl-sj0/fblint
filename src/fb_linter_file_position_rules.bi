' Project: fb-linter
' File: fb_linter_file_position_rules.bi
' Purpose: Follow original file-size/position values into native integer storage.
' Responsibilities: Bound runtime identities, parsed casts and assignment types.
' This file intentionally does NOT infer byte offsets from variable names.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FILE_POSITION_RULES_BI
#Define FB_LINTER_FILE_POSITION_RULES_BI

Private Function FilePositionValue(ByVal ExpressionRow As LongInt, ByRef Context As FilePolicyContext, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    ExpressionRow = ExpressionParsedResult(ExpressionRow, Context.Origins(), Context.NextOrigins(), WorkLeft)
    ExpressionRow = NumericUngroup(ExpressionRow, WorkLeft)
    If ExpressionRow < 1 OrElse Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
    If Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
        If Context.LivePositions(Schema27Number(ExpressionRow, 1)) = 0 Then Return 0
        Dim As LongInt SymbolId = ContractResolveSymbol(Schema27Number(ExpressionRow, 13), Context.Aliases(), WorkLeft)
        If SymbolId < 1 OrElse ContractSymbols(SymbolId).OriginText <> "runtime" Then Return 0
        Select Case ContractSymbols(SymbolId).AliasText
        Case "fb_FileSize", "fb_FileTell", "fb_FileLocation": Return -1
        End Select
        Return 0
    End If
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    Select Case Schema27Value(OperandRow, 2)
    Case "cast", "conversion", "group", "unary", "binary"
    Case Else: Return 0
    End Select
    For FieldIndex As Integer = 4 To 5
        Dim As LongInt InputRow = Schema27Find("E", Schema27Value(OperandRow, FieldIndex))
        If InputRow > 0 AndAlso FilePositionValue(InputRow, Context, WorkLeft, Depth + 1) Then Return -1
    Next FieldIndex
    Return 0
End Function

Private Sub FilePositionIndex(ByRef Context As FilePolicyContext, ByRef WorkLeft As LongInt)
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt ExpressionId = Schema27Number(RowIndex, 1)
        If Context.Unevaluated(ExpressionId) Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        Dim As LongInt TypeId = Schema27Number(RowIndex, 12) And &H1FF
        Dim As LongInt TargetType = Schema27Number(Schema27Find("K", "expression", LTrim(Str(ExpressionId)), "assignment-target-dtype"), 4) And &H1FF
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(RowIndex, 1))
        Dim As String KindText = Schema27Value(OperandRow, 2)
        Dim As Integer NativeCast = ((TypeId = 8 OrElse TypeId = 9) AndAlso KindText = "cast")
        If NativeCast OrElse TargetType = 8 OrElse TargetType = 9 Then
            If FilePositionValue(RowIndex, Context, WorkLeft) Then Context.Positions(ExpressionId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

#EndIf
' end of fb_linter_file_position_rules.bi
