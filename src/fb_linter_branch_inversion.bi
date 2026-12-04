' Project: fb-linter conditional presentation
' File: fb_linter_branch_inversion.bi
' Purpose: Advise on a positive test before an actual two-arm If.
' Responsibilities: Original operators, typed truth, arm owners and physical sites.
' This file intentionally does NOT rewrite branches, infer purity or invert integer Not.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BRANCH_INVERSION_BI
#Define FB_LINTER_BRANCH_INVERSION_BI

Function CompilerBranchInversionEnabled() As Integer
    Return ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
        RuleIsEnabled("FBL-BOOL-035", "bool"))
End Function

' -------------------------------------------------------------------------
' Original operand types and operators
' -------------------------------------------------------------------------

Function BranchInversionPrimitive(ByVal ExpressionRow As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt TypeRow = Schema27Find("NT", "expression", Schema27Value(ExpressionRow, 1), "value")
    If ExpressionRow = 0 OrElse TypeRow = 0 Then
        FailureText = "compiler inverted branch operand type is missing": Return 0
    End If
    ' NT belongs to the observed operand before the destructive AST builder.
    ' A later UDT cast does not make the written operand a primitive value;
    ' switching its comparison can select an unrelated overloaded operator.
    If Schema27Number(TypeRow, 6) > 0 Then Return -1
    Return Schema20Choice(Schema27Value(TypeRow, 4), _
        "|boolean|byte|ubyte|short|ushort|integer|uinteger|long|ulong|longint|ulongint|single|double|enum|string|fixed-string|zstring|wstring|")
End Function

Function BranchInversionOperator(ByVal ExpressionRow As LongInt, ByVal HasExpansion As Integer, _
    ByRef OperatorRow As LongInt, ByRef Lookups As LongInt, ByRef FailureText As String) As String
    OperatorRow = 0
    ExpressionRow = BooleanAlgebraUngroup(ExpressionRow, Lookups, FailureText)
    If ExpressionRow = 0 OrElse BooleanAlgebraBuiltin(ExpressionRow) = 0 Then Return ""
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    If Schema27Find("MR", "expression", IdentityText, "start") > 0 OrElse _
       Schema27Find("MR", "expression", IdentityText, "operator") > 0 Then Return ""
    Dim As LongInt OperandRow = Schema27Find("EX", IdentityText)
    If OperandRow = 0 Then
        If Schema20Choice(Schema27Value(ExpressionRow, 10), "|not|not-equal|") <> 0 AndAlso HasExpansion = 0 Then _
            FailureText = "compiler inverted branch original operator is missing"
        Return ""
    End If
    Dim As String KindText = Schema27Value(OperandRow, 2), OperatorText = Schema27Value(OperandRow, 3)
    If KindText = "unary" AndAlso OperatorText = "not" Then
        Dim As LongInt ValueRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        If ValueRow = 0 Then
            If HasExpansion = 0 Then FailureText = "compiler inverted branch negation operand is missing"
            Return ""
        End If
        ' Not on Integer is bitwise. Only actual Boolean or compiler-proved
        ' canonical -1/0 truth can have its arms exchanged by removing Not.
        If Schema27Rows(ValueRow).WorkValue = 0 Then Return ""
        OperatorRow = ExpressionRow
        Return "Not"
    End If
    If KindText <> "binary" OrElse OperatorText <> "not-equal" Then Return ""
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
    If LeftRow = 0 OrElse RightRow = 0 Then
        If HasExpansion = 0 Then FailureText = "compiler inverted branch comparison operands are missing"
        Return ""
    End If
    If BranchInversionPrimitive(LeftRow, FailureText) = 0 OrElse _
       BranchInversionPrimitive(RightRow, FailureText) = 0 Then Return ""
    ' Keep the conventional right-hand integer-zero test, including a named
    ' or folded zero. EX preserves written order when the AST swaps operands.
    If ComparisonExpressionIsInteger(RightRow) <> 0 Then
        If ComparisonConstantEvidenceComplete(RightRow) = 0 Then
            FailureText = "compiler inverted branch constant value is missing": Return ""
        End If
        If BooleanExpressionIsConstant(RightRow) <> 0 Then
            Dim As LongInt ValueRow = Schema27Find("C", "expression", Schema27Value(RightRow, 1))
            If Schema20Choice(Schema27Value(ValueRow, 3), "|signed|unsigned|") <> 0 AndAlso _
               Schema20Choice(Schema27Value(ValueRow, 4), "|0|-0|") <> 0 Then Return ""
        End If
    End If
    OperatorRow = ExpressionRow
    Return "<>"
End Function

' -------------------------------------------------------------------------
' Verified physical source and accepted alternatives
' -------------------------------------------------------------------------

Function BranchInversionSpelling(ByVal LocationRow As LongInt, ByRef ExpectedText As String, _
    Sources() As ConditionalSourceBytes, SourceHeads() As LongInt, _
    ByRef SourceCount As LongInt, ByRef SourceBytes As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal ExactExtent As Integer = -1) As Integer
    If Schema27Value(LocationRow, 11) <> "mapped" Then
        FailureText = "compiler inverted branch physical range is missing": Return 0
    End If
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As LongInt Slot = ConditionalSourceSlot(FileRow, Sources(), SourceHeads(), _
        SourceCount, SourceBytes, WorkLeft, FailureText)
    If Slot = 0 Then Return 0
    Dim As LongInt ByteOffset = Schema27Number(LocationRow, 9)
    Dim As LongInt EndByte = Schema27Number(LocationRow, 10)
    Dim As LongInt TokenBytes = Len(ExpectedText) * Sources(Slot).UnitBytes
    If ByteOffset < 0 OrElse EndByte < ByteOffset OrElse EndByte > Len(Sources(Slot).Text) OrElse _
       EndByte - ByteOffset < TokenBytes OrElse (ExactExtent <> 0 AndAlso EndByte - ByteOffset <> TokenBytes) Then
        FailureText = "compiler inverted branch token extent disagrees": Return 0
    End If
    For Position As Integer = 1 To Len(ExpectedText)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "compiler inverted branch source budget exceeded": Return 0
        If UCase(ConditionalAsciiAt(Sources(Slot), ByteOffset)) <> UCase(Mid(ExpectedText, Position, 1)) Then
            FailureText = "compiler inverted branch token spelling disagrees": Return 0
        End If
        ByteOffset += Sources(Slot).UnitBytes
    Next Position
    ' Statement ranges include the condition and possibly an inline body;
    ' only the accepted IF head is checked here. Operator ranges are exact.
    If ExactExtent = 0 AndAlso ParserIsIdentChar(ConditionalAsciiAt(Sources(Slot), ByteOffset)) Then
        FailureText = "compiler inverted branch keyword boundary disagrees": Return 0
    End If
    Return -1
End Function

Function CollectCompilerBranchInversion(ByRef RootPath As String, SourceStatements() As BooleanReplayStatement, _
    Statements() As ConditionalBranchStatement, Bodies() As EmptyControlBody, ByVal BodyCount As LongInt, _
    FollowingBodies() As LongInt, Findings() As CompilerBooleanFinding, ByRef FindingCount As LongInt, _
    ByVal IsReplay As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If IsReplay <> 0 Then Return -1
    Dim As Integer ExpandedTests()
    ReDim ExpandedTests(0 To UBound(Statements))
    Dim As String ActiveStatement, TagText
    For RowIndex As LongInt = 1 To Schema27RowCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "compiler inverted branch expansion budget exceeded": Return 0
        TagText = Schema27Value(RowIndex, 0)
        Select Case TagText
        Case "ST": ActiveStatement = Schema27Value(RowIndex, 1)
        Case "STE": ActiveStatement = Schema27Value(Schema27Find("ST", Schema27Value(RowIndex, 1)), 2)
        Case "ME"
            If Schema27Value(RowIndex, 2) = "expanded" Then
                Dim As LongInt Slot = Schema27Rows(Schema27Find("ST", ActiveStatement)).WorkValue
                If Slot > 0 AndAlso Slot <= UBound(Statements) Then ExpandedTests(Slot) = -1
            End If
        End Select
    Next RowIndex
    Dim As ConditionalSourceBytes Sources()
    ReDim Sources(0 To 15)
    Dim As LongInt SourceHeads()
    ReDim SourceHeads(0 To CONDITIONAL_SOURCE_HASH_SIZE - 1)
    Dim As LongInt SourceCount, SourceBytes, Lookups
    Dim As String RuleId = "FBL-BOOL-035", CategoryText = "bool", MessageText, SitePath
    Dim As Integer SiteLine, SiteColumn
    For BodySlot As LongInt = 1 To BodyCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "compiler inverted branch query budget exceeded": Return 0
        If Bodies(BodySlot).Kind <> EMPTY_BODY_IF Then Continue For
        Dim As LongInt HeaderRow = Bodies(BodySlot).HeaderRow
        ' ElseIf shares the If block, but it does not open that block.
        If Schema27Value(Bodies(BodySlot).BlockRow, 3) <> Schema27Value(HeaderRow, 1) Then Continue For
        Dim As LongInt FollowingBody = FollowingBodies(BodySlot)
        If FollowingBody = 0 OrElse Bodies(FollowingBody).Kind <> EMPTY_BODY_ELSE Then Continue For
        Dim As String HeaderId = Schema27Value(HeaderRow, 1)
        If Schema27Find("MR", "statement", HeaderId, "start") > 0 OrElse _
           Schema27Find("MR", "statement", HeaderId, "end") > 0 Then Continue For
        Dim As LongInt HeaderSlot = Schema27Rows(HeaderRow).WorkValue
        If HeaderSlot < 1 OrElse HeaderSlot > UBound(Statements) OrElse HeaderSlot > UBound(SourceStatements) Then
            FailureText = "compiler inverted branch header ownership is missing": Return 0
        End If
        Dim As LongInt ExpressionRow = Statements(HeaderSlot).ExpressionRow, OperatorRow
        If ExpressionRow = 0 Then
            If ExpandedTests(HeaderSlot) <> 0 Then Continue For
            FailureText = "compiler inverted branch condition is missing": Return 0
        End If
        Dim As String OperatorText = BranchInversionOperator(ExpressionRow, ExpandedTests(HeaderSlot), _
            OperatorRow, Lookups, FailureText)
        If Len(FailureText) > 0 Then Return 0
        If Len(OperatorText) = 0 Then Continue For
        Dim As String HeaderText = "If"
        If BranchInversionSpelling(Schema27Find("LOC", "statement", HeaderId, "range"), HeaderText, _
            Sources(), SourceHeads(), SourceCount, SourceBytes, WorkLeft, FailureText, 0) = 0 Then Return 0
        If BranchInversionSpelling(Schema27Find("LOC", "expression", Schema27Value(OperatorRow, 1), "operator"), _
            OperatorText, Sources(), SourceHeads(), SourceCount, SourceBytes, WorkLeft, FailureText) = 0 Then Return 0
        If ConditionalMappedSite(RootPath, "statement", HeaderRow, SitePath, SiteLine, SiteColumn) = 0 Then
            FailureText = "compiler inverted branch reporting site is missing": Return 0
        End If
        If OperatorText = "Not" Then
            MessageText = "If has a Boolean negation and an Else; consider removing Not and exchanging the two bodies."
        Else
            MessageText = "If has a built-in <> test and an Else; consider = and exchange the two bodies."
        End If
        MessageText += " Preserve one condition evaluation, selected operand conversions, comments and body scopes."
        If AppendCompilerBooleanFinding(Findings(), FindingCount, RuleId, CategoryText, SitePath, _
            SiteLine, SiteColumn, MessageText, FailureText) = 0 Then Return 0
    Next BodySlot
    Return -1
End Function

#EndIf
' end of fb_linter_branch_inversion.bi
