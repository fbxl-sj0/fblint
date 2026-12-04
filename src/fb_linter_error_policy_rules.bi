' Project: fb-linter error policies
' File: fb_linter_error_policy_rules.bi
' Purpose: Review accepted handler installation and native error options.
' Responsibilities: Statement operations, option contexts and owned source sites.
' This file intentionally does NOT infer handler state from label names or comments.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ERROR_POLICY_RULES_BI
#Define FB_LINTER_ERROR_POLICY_RULES_BI

Private Function RuntimeErrorManualAssignment(ByVal CallId As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As String StatementText = Schema27Value(Schema27Find("OWN", "node", LTrim(Str(CallId))), 3)
    Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
    Dim As LongInt TokenId = Schema27Number(StatementRow, 9), RowIndex = Schema27First("T")
    ' GOSUB recovery also calls ErrorSetNum. Only the actual ERR opening token
    ' establishes a manual source assignment, even after macro expansion.
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 3) = "keyword" AndAlso UCase(Schema27Value(RowIndex, 2)) = "ERR" Then
            If Schema27Number(Schema27Find("K", "symbol", Schema27Value(RowIndex, 1), "keyword-token"), 4) = TokenId Then Return -1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return 0
End Function

Private Function RuntimeErrorStageHandlers(SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    Pending() As PrivateUseFinding, ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If RuleIsEnabled("FBL-ERR-004", "err") = 0 AndAlso RuleIsEnabled("FBL-ERR-005", "err") = 0 Then Return -1
    Dim As LongInt RowIndex = Schema27First("SOP")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt CurrentRow = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
        If Schema27Value(CurrentRow, 2) <> "on-error-set" Then Continue Do
        Dim As String StatementText = Schema27Value(CurrentRow, 1)
        Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
        If StatementRow = 0 Then FailureText = "error handler statement is unavailable": Return 0
        Dim As LongInt LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
        If Schema27Value(LocationRow, 11) <> "mapped" Then
            Dim As LongInt OriginRow = Schema27Find("MR", "statement", StatementText, "start")
            Dim As String MacroText
            If DeniedApiMacroSite(Schema27Number(OriginRow, 3), LocationRow, MacroText, WorkLeft, FailureText, -1) = 0 Then Return 0
        End If
        Dim As FormalSpanFinding Site
        Dim As String AnchorText
        If UnusedRoundingLocation(LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), _
            FileCount, WorkLeft, FailureText) = 0 Then Return 0
        If RuleIsEnabled("FBL-ERR-004", "err") Then PrivateUseAppend Pending(), PendingCount, Site, "FBL-ERR-004", _
            "Accepted ON ERROR handler installation should be reviewed for its active scope.", WorkLeft
        Dim As LongInt OptionRow = Schema27Find("OPT", Schema27Value(StatementRow, 6), "compiler", "errorcheck")
        If OptionRow = 0 Then FailureText = "error handler compiler options are unavailable": Return 0
        If RuleIsEnabled("FBL-ERR-005", "err") AndAlso Schema27Number(OptionRow, 4) = 0 Then _
            PrivateUseAppend Pending(), PendingCount, Site, "FBL-ERR-005", _
                "Accepted ON ERROR installation uses a compiler context without runtime error checking (-e, -ex or -exx).", WorkLeft
    Loop
    Return WorkLeft >= 0
End Function

#EndIf
' end of fb_linter_error_policy_rules.bi
