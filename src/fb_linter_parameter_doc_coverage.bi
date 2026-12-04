' Project: fb-linter structured documentation
' File: fb_linter_parameter_doc_coverage.bi
' Purpose: Track parameter/type entry coverage for native procedure headers.
' Responsibilities: Documentation references, configured exclusions and summaries.
' This file intentionally does NOT require prose types or infer argument effects.
#Ifndef FB_LINTER_PARAMETER_DOC_COVERAGE_BI
#Define FB_LINTER_PARAMETER_DOC_COVERAGE_BI

Type ParameterDocCoverage
    ParameterNames As String
    TypeNames As String
    HasText As Integer
    HasReference As Integer
    ReferenceWindow As String
End Type

Private Sub ParameterDocCoverageInit(ByRef Coverage As ParameterDocCoverage)
    Coverage.ParameterNames = Chr(0): Coverage.TypeNames = Chr(0)
End Sub

Private Function ParameterDocReference(ByRef TextValue As String, ByVal Position As Integer, _
    ByRef Coverage As ParameterDocCoverage, ByRef WorkLeft As LongInt) As Integer
    ' Preserve a short normalized word window across comment lines. This is
    ' the upstream documentation cross-reference convention, not a guess that
    ' any referenced declaration actually supplies the missing entries.
    For Index As Integer = Position To Len(TextValue)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String Ch = LCase(Mid(TextValue, Index, 1))
        If Ch = " " OrElse Ch = Chr(9) OrElse Ch = Chr(12) Then
            If Right(Coverage.ReferenceWindow, 1) = " " Then Continue For
            Ch = " "
        End If
        Coverage.ReferenceWindow += Ch
        If Len(Coverage.ReferenceWindow) > 96 Then Coverage.ReferenceWindow = Right(Coverage.ReferenceWindow, 96)
        If InStr(Coverage.ReferenceWindow, "for the parameters, see") OrElse _
           InStr(Coverage.ReferenceWindow, "for the other parameters, see") Then Coverage.HasReference = -1
    Next Index
    If Right(Coverage.ReferenceWindow, 1) <> " " Then Coverage.ReferenceWindow += " "
    Return -1
End Function

Private Sub ParameterDocCoverageMerge(ByRef Target As ParameterDocCoverage, ByRef Source As ParameterDocCoverage)
    Target.ParameterNames += Mid(Source.ParameterNames, 2)
    Target.TypeNames += Mid(Source.TypeNames, 2)
    Target.HasText Or= Source.HasText: Target.HasReference Or= Source.HasReference
End Sub

Private Function ParameterDocCompleteness(Names() As ParameterDocHeader, Coverage() As ParameterDocCoverage, _
    ByVal HeaderCount As LongInt, Regions() As ParameterDocRegion, ByVal RegionCount As Integer, _
    Pending() As PrivateUseFinding, ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Integer CheckMissing = RuleIsEnabled("FBL-DOC-023", "doc"), CheckAny = RuleIsEnabled("FBL-DOC-024", "doc")
    If CheckMissing = 0 AndAlso CheckAny = 0 Then Return -1
    Dim As regex_t Pattern
    Dim As Integer PatternReady
    If Len(Options.IgnoredArgumentNames) Then
        If regcomp(@Pattern, StrPtr(Options.IgnoredArgumentNames), REG_EXTENDED Or REG_ICASE Or REG_NOSUB) <> 0 Then
            FailureText = "parameter documentation ignored-argument pattern is invalid": Return 0
        End If
        PatternReady = -1
    End If
    For Slot As Integer = 1 To RegionCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As Integer HeaderSlot = Regions(Slot).HeaderSlot
        If HeaderSlot = 0 Then Continue For
        If Coverage(HeaderSlot).HasText = 0 OrElse Coverage(HeaderSlot).HasReference Then Continue For
        Dim As Integer Position = 2, RequiredCount
        Dim As String MissingNames
        Do While Position <= Len(Names(HeaderSlot).Names)
            Dim As Integer Ending = InStr(Position, Names(HeaderSlot).Names, Chr(0))
            If Ending = 0 Then FailureText = "parameter documentation native name set is incomplete": Exit Do
            Dim As String NameText = Mid(Names(HeaderSlot).Names, Position, Ending - Position)
            WorkLeft -= Len(Coverage(HeaderSlot).ParameterNames) + Len(NameText)
            If WorkLeft < 0 Then Exit Do
            If BudgetIgnoredArgument(NameText, Pattern, PatternReady, WorkLeft) = 0 Then
                RequiredCount += 1
                If InStr(Coverage(HeaderSlot).ParameterNames, Chr(0) + NameText + Chr(0)) = 0 Then
                    If Len(MissingNames) Then MissingNames += ", "
                    MissingNames += NameText
                End If
            End If
            Position = Ending + 1
        Loop
        If Len(FailureText) OrElse WorkLeft < 0 Then Exit For
        Dim As Integer HasEntries = (Len(Coverage(HeaderSlot).ParameterNames) > 1 OrElse Len(Coverage(HeaderSlot).TypeNames) > 1)
        Dim As String RuleId, MessageText
        If HasEntries Then
            If CheckMissing AndAlso Len(MissingNames) Then
                RuleId = "FBL-DOC-023"
                MessageText = "Native parameters without documentation entries: " + MissingNames + _
                    ". Review this header's structured parameter fields; no automatic insertion."
            End If
        ElseIf CheckAny AndAlso RequiredCount > 0 Then
            RuleId = "FBL-DOC-024"
            MessageText = "This documented native procedure has no parameter or parameter-type entries for its named arguments. " + _
                "Add the intended parameter documentation or an explicit documentation reference."
        End If
        If Len(RuleId) Then
            Dim As FormalSpanFinding Site
            Site.Path = Schema27Value(Regions(Slot).Cursor.FileRow, 2)
            Site.LineNumber = Regions(Slot).Cursor.LineNumber: Site.ColumnNumber = Regions(Slot).Cursor.ColumnNumber + 1
            If PendingCount >= PARAMETER_DOC_ITEM_LIMIT Then FailureText = "parameter documentation finding limit exceeded": Exit For
            PrivateUseAppend Pending(), PendingCount, Site, RuleId, MessageText, WorkLeft
        End If
    Next Slot
    If PatternReady Then regfree @Pattern
    Return WorkLeft >= 0 AndAlso Len(FailureText) = 0
End Function

#EndIf
' end of fb_linter_parameter_doc_coverage.bi
