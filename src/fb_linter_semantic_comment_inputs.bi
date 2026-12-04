' Project: fb-linter compiler comment inputs
' File: fb_linter_semantic_comment_inputs.bi
' Purpose: Validate complete accepted-comment observations before rule dispatch.
' Responsibilities: Capability, count receipts, module ownership and closure.
' This file intentionally does NOT tokenize comments or apply style policy.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_COMMENT_INPUTS_BI
#Define FB_LINTER_SEMANTIC_COMMENT_INPUTS_BI

Function Schema27ValidateCommentCoverage() As Integer
    ' Validation owns these index scratch fields until it returns. Reset them
    ' on every call; later policy readers consume only immutable wire facts.
    Dim As LongInt RowIndex = Schema27First("CAP"), WorkLeft = SCHEMA27_ROW_LIMIT * 4
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 2) = "accepted-line-comment-markers" Then
            Schema27Rows(RowIndex).WorkCount = 0
            Schema27Rows(RowIndex).WorkValue = 0
            Schema27Rows(RowIndex).WorkOrdinal = 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("COM")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt CapabilityRow = Schema27Find("CAP", _
            LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), "accepted-line-comment-markers")
        If Schema27Value(CapabilityRow, 3) <> "available" Then Return 0
        Schema27Rows(CapabilityRow).WorkCount += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As String PropertyText = Schema27Value(RowIndex, 3)
        If Left(PropertyText, 28) = "accepted-line-comment-count:" Then
            Dim As String ModuleText = Mid(PropertyText, 29)
            Dim As LongInt CapabilityRow = Schema27Find("CAP", ModuleText, "accepted-line-comment-markers")
            Dim As LongInt SymbolRow = Schema27Find("T", Schema27Value(RowIndex, 2)), CountValue
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               Schema27Value(CapabilityRow, 3) <> "available" OrElse _
               ModuleText <> LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)) OrElse _
               Schema27Value(SymbolRow, 3) <> "namespace" OrElse _
               Schema27Rows(SymbolRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               Schema27Rows(CapabilityRow).WorkOrdinal <> 0 OrElse _
               FblintParseSemanticInteger(Schema27Value(RowIndex, 4), CountValue) = 0 Then Return 0
            Schema27Rows(CapabilityRow).WorkValue = CountValue
            Schema27Rows(CapabilityRow).WorkOrdinal = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("CAP")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 2) = "accepted-line-comment-markers" AndAlso _
           Schema27Value(RowIndex, 3) = "available" Then
            If Schema27Rows(RowIndex).WorkOrdinal <> 1 OrElse _
               Schema27Rows(RowIndex).WorkCount <> Schema27Rows(RowIndex).WorkValue Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_comment_inputs.bi
