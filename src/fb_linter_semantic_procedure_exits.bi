' Project: fb-linter compiler integration
' File: fb_linter_semantic_procedure_exits.bi
' Purpose: Validate compiler-owned routine exit-label identities.
' Responsibilities: Signature, label ownership, capability and phase closure.
' This file intentionally does NOT infer exit targets from source keywords.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_PROCEDURE_EXITS_BI
#Define FB_LINTER_SEMANTIC_PROCEDURE_EXITS_BI

Function Schema27ValidateProcedureExits() As Integer
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 5) = "procedure-exit-label" Then
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 3) <> "symbol" OrElse _
               Schema27Value(RowIndex, 6) <> "0" Then
                Schema27Failure = "procedure exit relation fields: " + Schema27LineText(RowIndex)
                Schema27Trace(Schema27Failure)
                Return 0
            End If
            Dim As String ProcedureText = Schema27Value(RowIndex, 2)
            Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
            Dim As LongInt ProcedureTypeRow = Schema27Find("T", ProcedureText)
            Dim As LongInt LabelRow = Schema27Find("T", Schema27Value(RowIndex, 4))
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            Dim As LongInt CapabilityRow = Schema27Find("CAP", _
                LTrim(Str(ModuleOrdinal)), "procedure-exit-labels")
            If ProcedureRow < 1 OrElse LabelRow < 1 OrElse _
               Schema27Value(LabelRow, 3) <> "label" OrElse _
               Schema27Rows(ProcedureRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(LabelRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Value(CapabilityRow, 3) <> "available" Then
                Schema27Failure = "procedure exit identities: " + Schema27LineText(RowIndex) + _
                    " procedure-type=" + Schema27LineText(ProcedureTypeRow) + _
                    " procedure-signature=" + Schema27LineText(ProcedureRow) + _
                    " label=" + Schema27LineText(LabelRow) + _
                    " capability=" + Schema27LineText(CapabilityRow)
                Schema27Trace(Schema27Failure)
                Return 0
            End If
            ' A compiler-generated module constructor keeps its label in the
            ' module table. The phase's CL membership still proves body ownership.
            If Schema27Value(LabelRow, 8) <> ProcedureText Then
                If Schema27Value(ProcedureTypeRow, 18) <> "compiler" OrElse Schema27Value(LabelRow, 18) <> "compiler" OrElse _
                   Schema27Value(LabelRow, 8) <> Schema27Value(ProcedureTypeRow, 8) Then
                    Schema27Failure = "procedure exit label scope: " + Schema27LineText(RowIndex) + _
                        " procedure=" + Schema27LineText(ProcedureTypeRow) + _
                        " label=" + Schema27LineText(LabelRow)
                    Schema27Trace(Schema27Failure)
                    Return 0
                End If
            End If
            If Schema27AddAlias(RowIndex, Schema27Key("procedure-exit-label", ProcedureText)) = 0 Then
                Schema27Failure = "procedure exit alias: " + Schema27LineText(RowIndex)
                Schema27Trace(Schema27Failure)
                Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("PH")
    Do While RowIndex > 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "procedure-exit-labels"), 3) = "available" Then
            Dim As LongInt RelationRow = Schema27Alias(Schema27Key("procedure-exit-label", Schema27Value(RowIndex, 2)))
            If RelationRow < 1 OrElse Schema27Rows(RelationRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Find("CL", Schema27Value(RowIndex, 1), Schema27Value(RelationRow, 4)) < 1 Then
                Schema27Failure = "procedure phase lacks its exit label: " + _
                    Schema27LineText(RowIndex) + " relation=" + Schema27LineText(RelationRow)
                Schema27Trace(Schema27Failure)
                Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_procedure_exits.bi
