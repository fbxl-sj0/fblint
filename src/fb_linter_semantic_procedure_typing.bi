' Project: fb-linter semantic procedure queries
' File: fb_linter_semantic_procedure_typing.bi
' Purpose: Retain original procedure-header typing choices before symbol merging.
' Responsibilities: Receipt shape, statement ownership, uniqueness and coverage.
' This file intentionally does NOT parse signatures or infer written types from ABI types.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_PROCEDURE_TYPING_BI
#Define FB_LINTER_SEMANTIC_PROCEDURE_TYPING_BI

' Native S class 3 is a procedure. This validator also builds in the small
' standalone reader, where the application's symbol constants are absent.
Const PROCEDURE_TYPING_SYMBOL_CLASS As Integer = 3
Const PROCEDURE_TYPING_PREFIX As String = "procedure-typing-input:"
' Five fixed vocabulary fields and two positive native decimal identities
' fit well below this independent consumer bound.
Const PROCEDURE_TYPING_PAYLOAD_LIMIT As Integer = 128

Type SemanticProcedureTyping
    StatementRow As LongInt
    SymbolRow As LongInt
    RoleText As String
    KindText As String
    ResultForm As String
    Exported As Integer
End Type

' -------------------------------------------------------------------------
' Original header receipts
' -------------------------------------------------------------------------

Function SemanticProcedureTypingDecode(ByVal RowIndex As LongInt, _
    ByRef Fact As SemanticProcedureTyping) As Integer
    Fact.StatementRow = 0: Fact.SymbolRow = 0
    Fact.RoleText = "": Fact.KindText = "": Fact.ResultForm = "": Fact.Exported = 0
    Dim As String KeyText = Schema27Value(RowIndex, 3), Payload = Schema27Value(RowIndex, 4)
    Dim As LongInt Identity
    If Left(KeyText, Len(PROCEDURE_TYPING_PREFIX)) <> PROCEDURE_TYPING_PREFIX OrElse _
       FblintParseSemanticInteger(Mid(KeyText, Len(PROCEDURE_TYPING_PREFIX) + 1), Identity) = 0 OrElse _
       Identity < 1 OrElse Schema27Value(RowIndex, 1) <> "symbol" OrElse _
       Len(Payload) > PROCEDURE_TYPING_PAYLOAD_LIMIT OrElse FblintTsvFieldCount(Payload) <> 5 Then Return 0
    ' Schema27Value has already decoded the wire field. The tabs below are
    ' payload separators, not another percent-encoded layer to unescape.
    Fact.StatementRow = Schema27Find("ST", FblintTsvField(Payload, 0))
    Fact.SymbolRow = Schema27Find("S", Schema27Value(RowIndex, 2))
    Fact.RoleText = FblintTsvField(Payload, 1): Fact.KindText = FblintTsvField(Payload, 2)
    Fact.ResultForm = FblintTsvField(Payload, 3)
    Dim As String ExportText = FblintTsvField(Payload, 4)
    If Fact.StatementRow = 0 OrElse Fact.SymbolRow = 0 OrElse _
       Schema27Number(Fact.SymbolRow, 3) <> PROCEDURE_TYPING_SYMBOL_CLASS OrElse _
       Schema27Rows(Fact.StatementRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
       Schema27Rows(Fact.SymbolRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
       Schema20Choice(Fact.RoleText, "|prototype|definition|") = 0 OrElse Schema20Flag(ExportText) = 0 Then Return 0
    Fact.Exported = (ExportText = "1")
    Dim As String NativeKind = Schema27Value(Schema27Find("F", Schema27Value(RowIndex, 2)), 2)
    Select Case Fact.KindText
    Case "function"
        If NativeKind <> "function" Then Return 0
        If Schema20Choice(Fact.ResultForm, "|implicit|suffix|as|") = 0 Then Return 0
    Case "sub"
        If NativeKind <> "sub" Then Return 0
        If Fact.ResultForm <> "none" Then Return 0
    Case "property", "operator", "constructor", "destructor"
        If Fact.KindText = "property" Then
            If Schema20Choice(NativeKind, "|property-get|property-set|") = 0 Then Return 0
        ElseIf NativeKind <> Fact.KindText Then
            Return 0
        End If
        ' The parser records these fixed or mandatory-result signatures as
        ' special. No omission claim can be inferred from that marker.
        If Fact.ResultForm <> "special" Then Return 0
    Case Else: Return 0
    End Select
    Return -1
End Function

Function Schema27ValidateProcedureTyping() As Integer
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len(PROCEDURE_TYPING_PREFIX)) = PROCEDURE_TYPING_PREFIX Then
            Dim As SemanticProcedureTyping Fact
            If SemanticProcedureTypingDecode(RowIndex, Fact) = 0 Then Return 0
            Dim As String StatementId = Schema27Value(Fact.StatementRow, 1)
            Dim As String HeaderKey = IIf(Fact.RoleText = "prototype", _
                "procedure-prototype-statement-", "procedure-written-visibility:") + StatementId
            If Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), HeaderKey) = 0 Then Return 0
            Dim As String AliasKey = Schema27Key("procedure-typing", StatementId)
            If Schema27AddAlias(RowIndex, AliasKey) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        Dim As String KeyText = Schema27Value(RowIndex, 3), StatementId
        Dim As String ModuleText = LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal))
        If Schema27Value(Schema27Find("CAP", ModuleText, "procedure-typing-inputs"), 3) = "available" Then
            If Left(KeyText, Len("procedure-prototype-statement-")) = "procedure-prototype-statement-" Then
                StatementId = Mid(KeyText, Len("procedure-prototype-statement-") + 1)
            ElseIf Left(KeyText, Len("procedure-written-visibility:")) = "procedure-written-visibility:" Then
                StatementId = Mid(KeyText, Len("procedure-written-visibility:") + 1)
            End If
            If Len(StatementId) Then
                Dim As String AliasKey = Schema27Key("procedure-typing", StatementId)
                Dim As LongInt ReceiptRow = Schema27Alias(AliasKey)
                If ReceiptRow = 0 OrElse Schema27Value(ReceiptRow, 2) <> Schema27Value(RowIndex, 2) Then Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_procedure_typing.bi
