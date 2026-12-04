' Project: fb-linter compiler option reader
' File: fb_linter_semantic_option_routes.bi
' Purpose: Validate the grammar route of each accepted OPTION occurrence.
' Responsibilities: Context ownership, route domain and complete statement coverage.
' This file intentionally does NOT recognize directives in source text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_OPTION_ROUTES_BI
#Define FB_LINTER_SEMANTIC_OPTION_ROUTES_BI

Const OPTION_ROUTE_PREFIX As String = "option-route-"
Const OPTION_ROUTE_BASE As Integer = 8
Const OPTION_ROUTE_PRIVATE As Integer = 6
Const OPTION_ROUTE_GOSUB As Integer = 4

Function IndexOptionRoutes(Inputs() As Long) As Integer
    ReDim Inputs(0 To Schema27RowCount)
    Dim As LongInt WorkLeft = 8 * SCHEMA27_ROW_LIMIT, OptionToken
    Dim As LongInt RowIndex = Schema27First("T")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 3) = "keyword" AndAlso UCase(Schema27Value(RowIndex, 2)) = "OPTION" Then
            OptionToken = Schema27Number(Schema27Find("K", "symbol", Schema27Value(RowIndex, 1), "keyword-token"), 4)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("OPT")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len(OPTION_ROUTE_PREFIX)) = OPTION_ROUTE_PREFIX Then
            Dim As LongInt StatementId, Route
            If AssignmentInputDecimal(Mid(KeyText, Len(OPTION_ROUTE_PREFIX) + 1), 1, StatementId) = 0 OrElse _
               AssignmentInputDecimal(Schema27Value(RowIndex, 4), 1, Route) = 0 OrElse Route > 10 Then Return 0
            Dim As String StatementText = LTrim(Str(StatementId)), ContextText = Schema27Value(RowIndex, 1)
            Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
            Dim As LongInt ReceiptRow = Schema27Find("OPT", ContextText, "language-default", "option-statement-" + StatementText)
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            If StatementRow = 0 OrElse ReceiptRow = 0 OrElse OptionToken < 1 Then Return 0
            If Inputs(StatementRow) <> 0 OrElse Schema27Value(RowIndex, 2) <> "language-default" OrElse _
               Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Number(StatementRow, 9) <> OptionToken OrElse _
               Schema27Value(Schema27Find("STE", StatementText), 3) <> "parsed" OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "option-declaration-routes"), 3) <> "available" OrElse _
               Schema27Value(ReceiptRow, 4) <> IIf(Route = OPTION_ROUTE_BASE, "1", "0") Then Return 0
            Inputs(StatementRow) = CLng(RowIndex)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "option-declaration-routes"), 3) = "available" AndAlso _
           Schema27Number(RowIndex, 9) = OptionToken AndAlso Inputs(RowIndex) = 0 Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function Schema27ValidateOptionRoutes() As Integer
    Dim As Long Inputs()
    Return IndexOptionRoutes(Inputs())
End Function

#EndIf
' end of fb_linter_semantic_option_routes.bi
