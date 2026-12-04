' Project: fb-linter expression clarity
' File: fb_linter_unary_signs.bi
' Purpose: Identify repeated built-in unary signs from native parser operands.
' Responsibilities: Overload exclusion, physical sites and bounded publication.
' This file intentionally does NOT parse expressions, expand macros or rewrite code.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_UNARY_SIGNS_BI
#Define FB_LINTER_UNARY_SIGNS_BI

' Source operands survive unary-plus elimination and constant folding. An
' AST UOP alone is not evidence: astNewUOP() can instead call an overloaded
' operator, promote an integer, or return the operand without making a node.
Const UNARY_SIGN_WORK_LIMIT As LongInt = 16000000
Const UNARY_SIGN_SITE_LIMIT As Integer = 250000

' -------------------------------------------------------------------------
' Native operand relationships and verified operator tokens
' -------------------------------------------------------------------------

Function UnarySignBuiltin(ByVal ExpressionRow As LongInt) As Integer
    ' Folded negation becomes a constant E with no operator kind. EX still
    ' supplies the parsed operation; an overloaded unary operator builds a
    ' CALL instead and cannot satisfy this constant-only exception.
    Return (Schema27Value(ExpressionRow, 11) = "builtin" OrElse _
        (Schema27Value(ExpressionRow, 11) = "none" AndAlso _
         Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_CONST))
End Function

Function UnarySignUngroup(ByVal IdentityRow As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As LongInt
    Do While IdentityRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "unary sign operand budget exceeded": Return 0
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(IdentityRow, 1))
        If Schema27Value(OperandRow, 2) <> "group" Then Return IdentityRow
        IdentityRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Loop
    FailureText = "unary sign group operand is unavailable"
    Return 0
End Function

Function UnarySignOperation(ByVal ExpressionRow As LongInt, ByRef OperatorText As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If OperandRow > 0 Then Return (Schema27Value(OperandRow, 2) = "unary" AndAlso _
        Schema27Value(OperandRow, 3) = OperatorText)
    If Schema27Value(ExpressionRow, 10) = OperatorText Then Return -1
    ' A macro operand can prevent the inner EX edge while leaving its native
    ' E result and the actual O overload-resolution receipt. Match O to that
    ' operand's logical opening token, not to guessed physical source text.
    Dim As String SourcePath = Schema27Value(ExpressionRow, 3)
    Dim As String PathKey = ComparablePath(SourcePath)
    Dim As Integer SourceIndex = ConstantExpressionSourceHeads(ConstantExpressionTextHash(PathKey)) - 1
    Do While SourceIndex >= 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse SourceIndex >= ConstantExpressionSourceCount Then
            FailureText = "unary sign logical source lookup budget exceeded": Return 0
        End If
        If ConstantExpressionSources(SourceIndex).PathKey = PathKey Then Exit Do
        SourceIndex = ConstantExpressionSources(SourceIndex).HashNext - 1
    Loop
    If SourceIndex < 0 Then Return 0
    Dim As LongInt FirstLine = Schema27Number(ExpressionRow, 4)
    Dim As LongInt FirstColumn = Schema27Number(ExpressionRow, 5)
    Dim As LongInt EntryIndex = ConstantOperationRangeHeads( _
        ConstantExpressionRangeHash(SourceIndex, FirstLine, FirstColumn)) - 1
    Dim As Integer Found
    Do While EntryIndex >= 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse EntryIndex >= ConstantOperationFactCount Then
            FailureText = "unary sign operation lookup budget exceeded": Return 0
        End If
        With ConstantOperationFacts(EntryIndex)
            If .SourceIndex = SourceIndex AndAlso .StartLine = FirstLine AndAlso _
               .StartColumn = FirstColumn AndAlso .EndLine = FirstLine AndAlso _
               .EndColumn = FirstColumn + 1 Then
                ' Different include contexts may reuse logical coordinates.
                ' Conflicting receipts are not sufficient to prove dispatch.
                If .OperatorText <> OperatorText OrElse .OperatorKind <> "builtin" Then Return 0
                Found = -1
            End If
            EntryIndex = .RangeNext - 1
        End With
    Loop
    Return Found
End Function

Function UnarySignSite(ByVal LocationRow As LongInt, ByRef SignText As String, _
    ByRef Site As FormalSpanFinding, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As Integer Slot = 1
    Do While Slot <= FileCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "unary sign source lookup budget exceeded": Return 0
        If VerifiedFiles(Slot) = FileRow Then Exit Do
        Slot += 1
    Loop
    Dim As LongInt FirstByte = Schema27Number(LocationRow, 9)
    Dim As LongInt AfterByte = Schema27Number(LocationRow, 10)
    Dim As LongInt LineNumber = Schema27Number(LocationRow, 5)
    Dim As LongInt ColumnNumber = Schema27Number(LocationRow, 6)
    If Slot > FileCount OrElse FirstByte < 0 OrElse AfterByte <= FirstByte OrElse _
       AfterByte > Len(SourceBytes(Slot)) OrElse LineNumber < 1 OrElse _
       LineNumber > CONSTRUCT_METRIC_POSITION_LIMIT OrElse ColumnNumber < 0 OrElse _
       ColumnNumber >= CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       Schema27Number(LocationRow, 7) <> LineNumber OrElse _
       Schema27Number(LocationRow, 8) <> ColumnNumber + 1 Then
        FailureText = "unary sign physical token is unavailable": Return 0
    End If
    ' ASCII signs occupy one scalar in every supported source encoding. Check
    ' their raw bytes against FILE's declared encoding, not the host code page.
    Dim As String Expected = SignText
    Select Case Schema27Value(FileRow, 5)
    Case "utf-16le": Expected += Chr(0)
    Case "utf-16be": Expected = Chr(0) + Expected
    Case "utf-32le": Expected += Chr(0, 0, 0)
    Case "utf-32be": Expected = Chr(0, 0, 0) + Expected
    End Select
    If AfterByte - FirstByte <> Len(Expected) OrElse _
       Mid(SourceBytes(Slot), CInt(FirstByte + 1), Len(Expected)) <> Expected Then
        FailureText = "unary sign token disagrees with the verified source": Return 0
    End If
    Site.Path = Schema27Value(FileRow, 2)
    Site.LineNumber = CInt(LineNumber): Site.ColumnNumber = CInt(ColumnNumber + 1)
    Return -1
End Function

' -------------------------------------------------------------------------
' Per-root analysis and atomic publication
' -------------------------------------------------------------------------

Sub RunUnarySignChecks(ByRef RootPath As String)
    If SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-NUM-040", "num") = 0 OrElse _
       Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ConstantExpressionFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: repeated unary signs require complete compiler ownership for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = UNARY_SIGN_WORK_LIMIT, ByteCount
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As Integer FileCount, Count
    Dim As FormalSpanFinding Pending(Any)
    ReDim Pending(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt OperandRow = Schema27First("EX")
    Do While OperandRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "unary sign expression budget exceeded": Exit Do
        Dim As String OperatorText = Schema27Value(OperandRow, 3)
        Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 1))
        ' Unary plus is normally erased by the AST builder. Its builtin E
        ' spelling is the parser's explicit override, not a lowered opcode.
        ' A different EX operation contradicts that original parser receipt;
        ' accepting it could silently remove a repeated-sign finding.
        If Schema27Value(ExpressionRow, 10) = "unary-plus" AndAlso _
           Schema27Value(ExpressionRow, 11) = "builtin" Then
            If Schema27Value(OperandRow, 2) <> "unary" OrElse OperatorText <> "unary-plus" Then
                FailureText = "unary plus operand contradicts its parsed operation": Exit Do
            End If
        End If
        If Schema27Value(OperandRow, 2) = "unary" AndAlso _
           (OperatorText = "unary-plus" OrElse OperatorText = "negate") Then
            Dim As LongInt InnerRow = Schema27Find("E", Schema27Value(OperandRow, 4))
            InnerRow = UnarySignUngroup(InnerRow, WorkLeft, FailureText)
            If Len(FailureText) Then Exit Do
            If UnarySignBuiltin(ExpressionRow) AndAlso UnarySignBuiltin(InnerRow) AndAlso _
               UnarySignOperation(InnerRow, OperatorText, WorkLeft, FailureText) Then
                Dim As LongInt LocationRow = Schema27Find("LOC", "expression", Schema27Value(ExpressionRow, 1), "operator")
                Dim As String MacroName, OriginText
                Dim As LongInt OriginRow = Schema27Find("MR", "expression", Schema27Value(ExpressionRow, 1), "operator")
                If Schema27Value(LocationRow, 11) <> "mapped" AndAlso OriginRow > 0 Then
                    If DeniedApiMacroSite(Schema27Number(OriginRow, 3), LocationRow, MacroName, WorkLeft, FailureText) = 0 Then Exit Do
                    OriginText = " In expansion '" + MacroName + "'."
                End If
                If Schema27Value(LocationRow, 11) = "mapped" Then
                    Dim As String SignText = IIf(OperatorText = "unary-plus", "+", "-")
                    Dim As FormalSpanFinding Site
                    If Count >= UNARY_SIGN_SITE_LIMIT Then FailureText = "unary sign finding budget exceeded": Exit Do
                    If Count > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
                    If Len(MacroName) Then
                        Pending(Count).NameText = MacroName
                        If DeniedNameAtLocation(LocationRow, Count, Pending(), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                        Site = Pending(Count)
                    Else
                        If UnarySignSite(LocationRow, SignText, Site, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    End If
                    If ComparablePath(Site.Path) = ComparablePath(RootPath) OrElse PathLooksExternalIncludeBinding(Site.Path) = 0 Then
                        Pending(Count) = Site
                        Pending(Count).NameText = "Repeated built-in unary '" + SignText + "' signs do not " + _
                            IIf(SignText = "+", "increment", "decrement") + _
                            " the operand. Use an explicit " + SignText + "= 1 statement if mutation is intended; check promoted types before removing signs." + OriginText
                        Count += 1
                    End If
                End If
            End If
        End If
        OperandRow = Schema27Rows(OperandRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If Count > 0 AndAlso Count > WorkLeft \ (CLngInt(FindingCount) + Count) Then
        RecordAnalysisFailure "fb-linter: unary sign publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As String RuleId = "FBL-NUM-040", CategoryText = "num"
    For Slot As Integer = 0 To Count - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, .NameText, CategoryText
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_unary_signs.bi
