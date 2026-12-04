' Project: fb-linter
' File: fb_linter_empty_body_rules.bi
' Purpose: Report empty accepted IF, ELSE, CASE and loop bodies.
' Responsibilities: Existing rule selection and compiler-owned reporting sites.
' This file intentionally does NOT implement statement ownership or autofixes.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_EMPTY_BODY_RULES_BI
#Define FB_LINTER_EMPTY_BODY_RULES_BI
#Include Once "fb_linter_empty_bodies.bi"

Sub EmptyBodyReportSite(ByRef RootPath As String, ByVal HeaderRow As LongInt, _
    ByRef SitePath As String, ByRef SiteLine As Integer, ByRef SiteColumn As Integer)
    Dim As LongInt SiteRow = HeaderRow, PathField = 12, PhysicalField = 11
    Dim As LongInt OriginRow, MacroRow, StepsLeft = Schema27Count("MI")
    SitePath = RootPath: SiteLine = 0: SiteColumn = 1
    If Schema27Number(SiteRow, PhysicalField) <> 1 Then
        OriginRow = Schema27Find("MR", "statement", Schema27Value(HeaderRow, 1), "start")
        MacroRow = Schema27Find("MI", Schema27Value(OriginRow, 3))
        Do While MacroRow > 0 AndAlso StepsLeft > 0
            StepsLeft -= 1
            If Schema27Number(MacroRow, 9) = 1 Then
                SiteRow = MacroRow: PathField = 10: PhysicalField = 9
                Exit Do
            End If
            MacroRow = Schema27Find("MI", Schema27Value(MacroRow, 2))
        Loop
    End If
    If Schema27Number(SiteRow, PhysicalField) <> 1 Then Exit Sub
    Dim As LongInt LineValue = Schema27Number(SiteRow, PathField + 1)
    Dim As LongInt ColumnValue = Schema27Number(SiteRow, PathField + 2)
    If LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then Exit Sub
    SitePath = Schema27Value(SiteRow, PathField)
    SiteLine = CInt(LineValue): SiteColumn = CInt(ColumnValue + 1)
End Sub

Sub RunEmptyBodyChecks(ByRef RootPath As String)
    If CompilerConstructMetricsAvailable() = 0 Then Exit Sub
    If RuleIsEnabled("FBL-CF-008", "cf") = 0 AndAlso RuleIsEnabled("FBL-CF-009", "cf") = 0 AndAlso _
       RuleIsEnabled("FBL-CASE-010", "case") = 0 AndAlso RuleIsEnabled("FBL-LOOP-012", "loop") = 0 AndAlso _
       RuleIsEnabled("FBL-LOOP-013", "loop") = 0 Then Exit Sub
    Dim As EmptyControlBody Bodies()
    Dim As LongInt BodyCount
    Dim As String FailureText
    If CollectEmptyControlBodies(Bodies(), BodyCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As String RuleId, CategoryText, MessageText, SitePath
    Dim As Integer SiteLine, SiteColumn
    For Slot As LongInt = 1 To BodyCount
        If Bodies(Slot).HasBody <> 0 Then Continue For
        Select Case Bodies(Slot).Kind
        Case EMPTY_BODY_IF
            RuleId = "FBL-CF-008": CategoryText = "cf"
            MessageText = "IF/ELSEIF arm has no body statements; check for an incomplete branch or inverted condition."
        Case EMPTY_BODY_ELSE
            RuleId = "FBL-CF-009": CategoryText = "cf"
            MessageText = "ELSE arm has no body statements; check whether this alternative is intentional."
        Case EMPTY_BODY_CASE
            RuleId = "FBL-CASE-010": CategoryText = "case"
            MessageText = "CASE arm has no body statements; check whether this alternative is intentional."
        Case EMPTY_BODY_LOOP
            RuleId = "FBL-LOOP-012": CategoryText = "loop"
            MessageText = "DO/WHILE body has no statements; review polling, yielding and condition side effects."
        Case EMPTY_BODY_FOR
            RuleId = "FBL-LOOP-013": CategoryText = "loop"
            MessageText = "FOR body has no statements; verify that only loop-control effects are intended."
        Case Else
            Continue For
        End Select
        If RuleIsEnabled(RuleId, CategoryText) = 0 Then Continue For
        EmptyBodyReportSite RootPath, Bodies(Slot).HeaderRow, SitePath, SiteLine, SiteColumn
        If SiteLine = 0 Then MessageText += " Expanded body has no physical reporting range."
        AddFinding SitePath, SiteLine, SiteColumn, RuleId, SEVERITY_WARNING, CategoryText, MessageText
    Next Slot
End Sub

#EndIf
' end of fb_linter_empty_body_rules.bi
