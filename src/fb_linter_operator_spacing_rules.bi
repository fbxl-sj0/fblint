' Project: fb-linter operator spelling policies
' File: fb_linter_operator_spacing_rules.bi
' Purpose: Review misleading assignment/unary and binary/unary token joins.
' Responsibilities: Original parser relationships, fresh gaps and atomic sites.
' This file intentionally does NOT parse expressions or change their operators.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_OPERATOR_SPACING_RULES_BI
#Define FB_LINTER_OPERATOR_SPACING_RULES_BI
#Include Once "fb_linter_call_api_inputs.bi"

Const OPERATOR_SPACING_WORK_LIMIT As LongInt = 32000000
Const OPERATOR_SPACING_SITE_LIMIT As Integer = 250000
Type OperatorSpacingFinding
    Site As FormalSpanFinding
    RuleId As String
End Type

' -------------------------------------------------------------------------
' Native syntax relationships and physical spelling
' -------------------------------------------------------------------------

Private Function OperatorSpacingWritten(ByVal Code As String) As String
    Select Case Code
    Case "negate": Return "-"
    Case "unary-plus": Return "+"
    Case "not": Return "NOT"
    Case "dereference": Return "*"
    Case "logical-and": Return "ANDALSO"
    Case "logical-or": Return "ORELSE"
    Case "concatenate": Return "&"
    Case "equal": Return "="
    Case "greater-than": Return ">"
    Case "less-than": Return "<"
    Case "not-equal": Return "<>"
    Case "greater-or-equal": Return ">="
    Case "less-or-equal": Return "<="
    Case "identity-test": Return "IS"
    End Select
    Return PrecedenceWrittenOperator(Code)
End Function

Private Function OperatorSpacingUnary(ByVal Identity As LongInt, ByRef Fact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SemanticExpressionRead(Identity, Fact) = 0 Then
        FailureText = "operator spacing original input is unavailable": Return 0
    End If
    For Depth As Integer = 0 To SEMANTIC_EXPRESSION_MACRO_DEPTH
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        If Fact.OperatorRow > 0 Then
            ' Explicit groups, casts, calls and other operations are boundaries.
            ' Only same-parser predecessor links repair duplicate observations.
            Return Schema27Value(Fact.OperatorRow, 2) = "unary"
        End If
        Dim As SemanticExpressionFact Previous
        If SemanticExpressionPredecessor(Fact, Previous) = 0 Then Return 0
        Fact = Previous
    Next Depth
    FailureText = "operator spacing predecessor budget exceeded"
    Return 0
End Function

Private Function OperatorSpacingLocation(ByVal RowIndex As LongInt, ByVal ModuleOrdinal As LongInt, _
    ByRef Origin As SemanticExpressionOrigin, ByRef FailureText As String) As Integer
    If RowIndex = 0 OrElse Schema27Value(RowIndex, 11) <> "mapped" Then
        FailureText = "operator spacing physical token is unavailable": Return 0
    End If
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(RowIndex, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    If FileRow = 0 OrElse Schema27Number(SourceRow, 4) <> ModuleOrdinal Then
        FailureText = "operator spacing token has a foreign source": Return 0
    End If
    Origin.LocationRow = RowIndex: Origin.SourceRow = SourceRow: Origin.FileRow = FileRow
    Origin.Path = Schema27Value(FileRow, 2)
    Origin.StartByte = Schema27Number(RowIndex, 9): Origin.EndByte = Schema27Number(RowIndex, 10)
    Origin.LineNumber = Schema27Number(RowIndex, 5): Origin.ColumnNumber = Schema27Number(RowIndex, 6) + 1
    Origin.EndLineNumber = Schema27Number(RowIndex, 7): Origin.EndColumnNumber = Schema27Number(RowIndex, 8) + 1
    Origin.HasPhysicalRange = -1
    Return -1
End Function

Private Function OperatorSpacingFile(ByVal FileRow As LongInt, Files() As LongInt, ByVal Count As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    For Slot As Integer = 1 To Count
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        If Files(Slot) = FileRow Then Return Slot
    Next Slot
    FailureText = "operator spacing verified source is unavailable"
    Return 0
End Function

Private Function OperatorSpacingToken(ByRef Origin As SemanticExpressionOrigin, ByRef Expected As String, _
    Bytes() As String, Files() As LongInt, ByVal Count As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As Integer Slot = OperatorSpacingFile(Origin.FileRow, Files(), Count, WorkLeft, FailureText)
    If Slot = 0 Then Return 0
    Dim As String Text
    ' Thirty-six bytes cover __ANDALSO even in UTF-32. No expression-sized
    ' allocation is needed to compare a compiler-selected operator token.
    If Origin.EndByte - Origin.StartByte > 36 OrElse Len(Expected) = 0 Then
        FailureText = "operator spacing token exceeds its supported bound": Return 0
    End If
    If LiteralSourceDecode(Bytes(Slot), Origin.FileRow, Origin.LocationRow, Text, WorkLeft, FailureText) = 0 Then Return 0
    Text = UCase(Text)
    If Left(Text, 2) = "__" Then Text = Mid(Text, 3)
    If Text <> Expected Then
        FailureText = "operator spacing token disagrees with its parser receipt": Return 0
    End If
    Return -1
End Function

Private Function OperatorSpacingGap(ByRef First As SemanticExpressionOrigin, ByRef Last As SemanticExpressionOrigin, _
    Bytes() As String, Files() As LongInt, ByVal Count As Integer, ByRef LastScalar As UInteger, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    LastScalar = 0
    If First.FileRow <> Last.FileRow OrElse First.EndByte > Last.StartByte Then
        FailureText = "operator spacing input crosses a source boundary": Return 0
    End If
    Dim As Integer Slot = OperatorSpacingFile(First.FileRow, Files(), Count, WorkLeft, FailureText)
    If Slot = 0 Then Return 0
    Dim As KeywordContinuationCursor Cursor
    KeywordContinuationEncoding First.FileRow, Cursor
    Cursor.Offset = First.EndByte: Cursor.Limit = Last.StartByte
    Cursor.LineNumber = CInt(First.EndLineNumber): Cursor.ColumnNumber = CInt(First.EndColumnNumber - 1)
    If Cursor.Offset < 0 OrElse Cursor.Limit > Len(Bytes(Slot)) OrElse _
       Cursor.Limit - Cursor.Offset > LITERAL_SOURCE_RANGE_LIMIT Then
        FailureText = "operator spacing gap exceeds its byte bound": Return 0
    End If
    ' The upstream predicate is the final ASCII space before the operand,
    ' not a guessed count of spaces immediately after the unary operator.
    ' Decode comments, tabs and continuations unchanged, with no scratch copy.
    Do While Cursor.Offset < Cursor.Limit
        Dim As Integer ByteLength
        If KeywordContinuationScalar(Bytes(Slot), Cursor, LastScalar, ByteLength, WorkLeft, FailureText) = 0 OrElse _
           KeywordContinuationAdvance(Bytes(Slot), Cursor, WorkLeft, FailureText) = 0 Then Return 0
    Loop
    If Cursor.LineNumber <> Last.LineNumber OrElse Cursor.ColumnNumber <> Last.ColumnNumber - 1 Then
        FailureText = "operator spacing gap disagrees with physical coordinates": Return 0
    End If
    Return -1
End Function

Private Function OperatorSpacingStage(ByRef Origin As SemanticExpressionOrigin, ByRef RuleId As String, _
    Pending() As OperatorSpacingFinding, ByRef PendingCount As Integer, ByRef FailureText As String) As Integer
    If PendingCount >= OPERATOR_SPACING_SITE_LIMIT OrElse Origin.LineNumber < 1 OrElse _
       Origin.ColumnNumber < 1 OrElse Origin.LineNumber > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       Origin.ColumnNumber > CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "operator spacing reporting site exceeds its bound": Return 0
    End If
    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
    With Pending(PendingCount)
        .RuleId = RuleId: .Site.Path = Origin.Path
        .Site.LineNumber = CInt(Origin.LineNumber): .Site.ColumnNumber = CInt(Origin.ColumnNumber)
    End With
    PendingCount += 1
    Return -1
End Function

Private Function OperatorSpacingUnaryOrigins(ByRef Fact As SemanticExpressionFact, _
    ByRef Prefix As SemanticExpressionOrigin, ByRef InputOrigin As SemanticExpressionOrigin, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionOrigin Whole
    If SemanticExpressionGetOrigin(Fact, Whole, WorkLeft) = 0 Then
        FailureText = "operator spacing original unary range is unavailable": Return 0
    End If
    If Whole.Generated Then Return 0
    If SemanticExpressionGetOrigin(Fact, Prefix, WorkLeft, -1) = 0 Then
        FailureText = "operator spacing original unary token is unavailable": Return 0
    End If
    If Prefix.Generated Then Return 0
    If Schema27Value(Fact.OperatorRow, 3) = "dereference" Then
        Dim As LongInt LocationRow = Schema27Find("LOC", "expression", LTrim(Str(Fact.Identity)), "unary-input")
        If Schema27Find("MR", "expression", LTrim(Str(Fact.Identity)), "unary-input") > 0 Then Return 0
        If OperatorSpacingLocation(LocationRow, Fact.ModuleOrdinal, InputOrigin, FailureText) = 0 Then Return 0
    Else
        Dim As SemanticExpressionOperation Operation
        If SemanticExpressionGetOperation(Fact, Operation) = 0 OrElse _
           SemanticExpressionGetOrigin(Operation.OriginalLeft, InputOrigin, WorkLeft) = 0 Then
            FailureText = "operator spacing immediate unary input is unavailable": Return 0
        End If
        If InputOrigin.Generated Then Return 0
    End If
    If Whole.FileRow <> Prefix.FileRow OrElse Whole.FileRow <> InputOrigin.FileRow OrElse _
       Whole.StartByte <> Prefix.StartByte OrElse Prefix.EndByte > InputOrigin.StartByte OrElse _
       InputOrigin.StartByte >= Whole.EndByte Then
        FailureText = "operator spacing unary prefix has inconsistent boundaries": Return 0
    End If
    Return -1
End Function

Private Sub OperatorSpacingAssignment(ByVal RightId As LongInt, ByVal LocationRow As LongInt, _
    ByVal InferredOperator As Integer, ByVal StatementRow As LongInt, Bytes() As String, Files() As LongInt, _
    ByVal FileCount As Integer, Pending() As OperatorSpacingFinding, ByRef PendingCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String)
    Dim As SemanticExpressionFact Fact
    If OperatorSpacingUnary(RightId, Fact, WorkLeft, FailureText) = 0 Then Exit Sub
    If Fact.StatementRow <> StatementRow Then
        FailureText = "operator spacing unary input belongs to another statement": Exit Sub
    End If
    Dim As SemanticExpressionOrigin Prefix, InputOrigin, EqualSite
    If OperatorSpacingUnaryOrigins(Fact, Prefix, InputOrigin, WorkLeft, FailureText) = 0 Then Exit Sub
    If OperatorSpacingLocation(LocationRow, Fact.ModuleOrdinal, EqualSite, FailureText) = 0 Then Exit Sub
    If InferredOperator Then
        ' Result writes and selected property setters are distinct native
        ' assignment paths. Their typed original inputs establish context;
        ' checking one fresh byte before that unary token does not parse it.
        If EqualSite.FileRow <> Prefix.FileRow OrElse Prefix.ColumnNumber <= 1 OrElse _
           EqualSite.EndByte >= Prefix.StartByte Then Exit Sub
        Dim As KeywordContinuationCursor SourceEncoding
        KeywordContinuationEncoding Prefix.FileRow, SourceEncoding
        Dim As Integer UnitBytes = IIf(SourceEncoding.UnitBytes > 0, SourceEncoding.UnitBytes, 1)
        EqualSite.EndByte = Prefix.StartByte: EqualSite.StartByte = Prefix.StartByte - UnitBytes
        EqualSite.LineNumber = Prefix.LineNumber: EqualSite.ColumnNumber = Prefix.ColumnNumber - 1
        EqualSite.EndLineNumber = Prefix.LineNumber: EqualSite.EndColumnNumber = Prefix.ColumnNumber
        Dim As SemanticExpressionOrigin BeforeSite = EqualSite
        BeforeSite.EndByte = BeforeSite.StartByte
        BeforeSite.EndColumnNumber = BeforeSite.ColumnNumber
        Dim As UInteger LastScalar
        If OperatorSpacingGap(BeforeSite, Prefix, Bytes(), Files(), FileCount, LastScalar, WorkLeft, FailureText) = 0 Then Exit Sub
        If LastScalar <> Asc("=") Then Exit Sub
    Else
        If EqualSite.FileRow <> Prefix.FileRow OrElse EqualSite.EndByte <> Prefix.StartByte Then Exit Sub
        Dim As String EqualText
        Dim As Integer Slot = OperatorSpacingFile(EqualSite.FileRow, Files(), FileCount, WorkLeft, FailureText)
        If Slot = 0 Then Exit Sub
        If LiteralSourceDecode(Bytes(Slot), EqualSite.FileRow, EqualSite.LocationRow, EqualText, WorkLeft, FailureText) = 0 Then Exit Sub
        If EqualText = "=>" Then Exit Sub
        If EqualText <> "=" Then FailureText = "operator spacing assignment token disagrees with its receipt": Exit Sub
    End If
    Dim As String Expected = OperatorSpacingWritten(Schema27Value(Fact.OperatorRow, 3))
    If OperatorSpacingToken(Prefix, Expected, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit Sub
    OperatorSpacingStage EqualSite, "FBL-ASSIGN-006", Pending(), PendingCount, FailureText
End Sub

' -------------------------------------------------------------------------
' One root owns all scratch and publishes only a completed batch
' -------------------------------------------------------------------------

Sub RunOperatorSpacingRuleChecks(ByRef RootPath As String)
    If SemanticOperatorSpacingRulesEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: operator spacing requires complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 5) = {"parsed-expression-origins", "parsed-macro-expressions", _
            "parsed-unary-prefixes", "source-assignment-inputs", "function-result-inputs", "selected-call-argument-inputs"}
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: operator spacing requires " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = OPERATOR_SPACING_WORK_LIMIT, ByteCount
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String Bytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As Integer FileCount, PendingCount
    Dim As OperatorSpacingFinding Pending()
    ReDim Pending(0 To 31)
    If DeniedVerifySources(Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    If RuleIsEnabled("FBL-FMT-022", "format") Then
        Dim As LongInt RowIndex = Schema27First("EX")
        Do While RowIndex > 0
            WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "operator spacing expression budget exceeded": Exit Do
            If Schema27Value(RowIndex, 2) = "binary" Then
                Dim As SemanticExpressionFact Fact, Unary
                Dim As SemanticExpressionOperation Operation
                If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 OrElse _
                   SemanticExpressionGetOperation(Fact, Operation) = 0 Then
                    FailureText = "operator spacing binary inputs are unavailable": Exit Do
                End If
                If PrecedenceCompoundOperation(Fact, Operation, WorkLeft, FailureText) = 0 AndAlso _
                   OperatorSpacingUnary(Operation.OriginalRight.Identity, Unary, WorkLeft, FailureText) Then
                    Dim As SemanticExpressionOrigin LeftOrigin, BinaryOrigin, UnaryOrigin, UnaryInput
                    If SemanticExpressionGetOrigin(Operation.OriginalLeft, LeftOrigin, WorkLeft) = 0 Then
                        FailureText = "operator spacing original left range is unavailable": Exit Do
                    End If
                    If LeftOrigin.Generated = 0 AndAlso _
                       OperatorSpacingUnaryOrigins(Unary, UnaryOrigin, UnaryInput, WorkLeft, FailureText) Then
                        If SemanticExpressionGetOrigin(Fact, BinaryOrigin, WorkLeft, -1) = 0 Then
                            FailureText = "operator spacing binary token is unavailable": Exit Do
                        End If
                        If BinaryOrigin.Generated = 0 AndAlso BinaryOrigin.FileRow = UnaryOrigin.FileRow AndAlso _
                           BinaryOrigin.EndByte = UnaryOrigin.StartByte Then
                            Dim As UInteger LastScalar
                            If OperatorSpacingGap(UnaryOrigin, UnaryInput, Bytes(), Files(), FileCount, LastScalar, WorkLeft, FailureText) = 0 Then Exit Do
                            If LastScalar = Asc(" ") Then
                                Dim As String BinaryText = OperatorSpacingWritten(Operation.OperatorText)
                                Dim As String UnaryText = OperatorSpacingWritten(Schema27Value(Unary.OperatorRow, 3))
                                If OperatorSpacingToken(BinaryOrigin, BinaryText, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 OrElse _
                                   OperatorSpacingToken(UnaryOrigin, UnaryText, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                                If OperatorSpacingStage(BinaryOrigin, "FBL-FMT-022", Pending(), PendingCount, FailureText) = 0 Then Exit Do
                            End If
                        End If
                    End If
                End If
            End If
            If Len(FailureText) Then Exit Do
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    End If
    If Len(FailureText) = 0 AndAlso RuleIsEnabled("FBL-ASSIGN-006", "assignment") Then
        Dim As AssignmentInput Inputs()
        Dim As LongInt InputCount
        If IndexAssignmentInputs(Inputs(), InputCount, WorkLeft) = 0 Then FailureText = "operator spacing assignment closure is incomplete"
        Dim As Long LetHeads(), LetNext()
        Dim As UByte LetStatements()
        Dim As Integer HasLet
        For Slot As LongInt = 1 To InputCount
            WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "operator spacing LET indexing budget exceeded": Exit For
            If FblintTsvField(Schema27Value(Inputs(Slot).PropertyRow, 4), 2) = "let" Then HasLet = -1: Exit For
        Next Slot
        If HasLet AndAlso Len(FailureText) = 0 Then
            ReDim LetHeads(0 To Schema27RowCount), LetNext(0 To Schema27RowCount), LetStatements(0 To Schema27RowCount)
            For Slot As LongInt = 1 To InputCount
                WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "operator spacing LET statement budget exceeded": Exit For
                If FblintTsvField(Schema27Value(Inputs(Slot).PropertyRow, 4), 2) = "let" Then LetStatements(Inputs(Slot).StatementRow) = 1
            Next Slot
            ' LET's individual writes read generated field accesses. Original
            ' unary EX still belongs to the same parsed statement. Index those
            ' observations once; exact operator adjacency establishes which
            ' one starts its RHS, without rebuilding destructuring syntax.
            Dim As LongInt UnaryRow = Schema27First("EX")
            Do While UnaryRow > 0 AndAlso Len(FailureText) = 0
                WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "operator spacing LET expression budget exceeded": Exit Do
                If Schema27Value(UnaryRow, 2) = "unary" Then
                    Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "expression", Schema27Value(UnaryRow, 1)), 3))
                    If StatementRow > 0 AndAlso LetStatements(StatementRow) Then
                        LetNext(UnaryRow) = LetHeads(StatementRow): LetHeads(StatementRow) = CLng(UnaryRow)
                    End If
                End If
                UnaryRow = Schema27Rows(UnaryRow).NextTag
            Loop
        End If
        For Slot As LongInt = 1 To InputCount
            WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "operator spacing assignment budget exceeded"
            If Len(FailureText) Then Exit For
            With Inputs(Slot)
                Dim As String Payload = Schema27Value(.PropertyRow, 4)
                Dim As String Kind = FblintTsvField(Payload, 2)
                If Schema20Choice(Kind, "|copy|let|") = 0 OrElse .MacroOriginRow > 0 Then Continue For
                Dim As SemanticExpressionFact LeftFact, RightFact
                If Kind = "copy" Then
                    If OperatorSpacingUnary(Schema27Number(.RightRow, 1), RightFact, WorkLeft, FailureText) = 0 Then
                        If Len(FailureText) Then Exit For
                        Continue For
                    End If
                ElseIf LetHeads(.StatementRow) = 0 Then
                    Continue For
                End If
                Dim As SemanticExpressionOrigin LeftOrigin
                If SemanticExpressionRead(Schema27Number(.LeftRow, 1), LeftFact) = 0 Then
                    FailureText = "operator spacing original assignment type is unavailable": Exit For
                End If
                If SemanticExpressionGetOrigin(LeftFact, LeftOrigin, WorkLeft) = 0 Then
                    ' Bare implicit THIS fields can be typed without a complete
                    ' E range. The accepted destination's original opening token
                    ' still distinguishes a written place from a macro origin.
                    Dim As String Role = "assignment-destination:" + LTrim(Str(.Ordinal))
                    If Schema27Find("MR", "statement", Schema27Value(.StatementRow, 1), Role) > 0 Then Continue For
                    Dim As LongInt DestinationRow = Schema27Find("LOC", "statement", Schema27Value(.StatementRow, 1), Role)
                    If OperatorSpacingLocation(DestinationRow, LeftFact.ModuleOrdinal, LeftOrigin, FailureText) = 0 Then Exit For
                End If
                If LeftOrigin.Generated Then Continue For
                If Kind = "copy" Then
                    OperatorSpacingAssignment Schema27Number(.RightRow, 1), .LocationRow, 0, .StatementRow, _
                        Bytes(), Files(), FileCount, Pending(), PendingCount, WorkLeft, FailureText
                Else
                    Dim As LongInt UnaryRow = LetHeads(.StatementRow)
                    Do While UnaryRow > 0 AndAlso Len(FailureText) = 0
                        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "operator spacing LET input budget exceeded": Exit Do
                        OperatorSpacingAssignment Schema27Number(UnaryRow, 1), .LocationRow, 0, .StatementRow, _
                            Bytes(), Files(), FileCount, Pending(), PendingCount, WorkLeft, FailureText
                        UnaryRow = LetNext(UnaryRow)
                    Loop
                End If
            End With
        Next Slot
        Dim As FunctionResultInput Results()
        If Len(FailureText) = 0 Then
            If IndexFunctionResultInputs(Results()) = 0 Then FailureText = "operator spacing result-write closure is incomplete"
            For RowIndex As LongInt = 1 To Schema27RowCount
                WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "operator spacing result-write budget exceeded"
                If Len(FailureText) Then Exit For
                If Results(RowIndex).PropertyRow > 0 AndAlso Results(RowIndex).StyleText = "assignment" Then
                    OperatorSpacingAssignment Results(RowIndex).ExpressionId, _
                        Schema27Find("LOC", "statement", Schema27Value(RowIndex, 1), "opening-token"), -1, RowIndex, _
                        Bytes(), Files(), FileCount, Pending(), PendingCount, WorkLeft, FailureText
                End If
            Next RowIndex
        End If
        ' The selected setter's final explicit formal is its assigned value.
        ' Native ARG/formal identities handle indexed and virtual properties;
        ' callee spelling alone cannot establish a property assignment.
        Dim As ParameterApiIndex Api
        Dim As UByte SourceInputs()
        ReDim SourceInputs(0 To UBound(ContractNodes))
        Dim As LongInt PropertyInputs()
        If Len(FailureText) = 0 Then
            If IndexParameterApis(Api, 0, WorkLeft, FailureText, -1) = 0 Then
                If Len(FailureText) = 0 Then FailureText = "operator spacing setter interfaces are unavailable"
            End If
        End If
        For CallId As LongInt = 1 To UBound(ContractNodes)
            WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "operator spacing setter budget exceeded"
            If Len(FailureText) Then Exit For
            If ContractNodes(CallId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
            Dim As LongInt ProcedureId = ContractNodes(CallId).StaticTargetId
            If ProcedureId = 0 Then ProcedureId = ContractNodes(CallId).SymbolId
            If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Continue For
            If ContractSymbols(ProcedureId).ProcedureKind <> "property-set" Then Continue For
            If CallApiArguments(CallId, ProcedureId, Api, PropertyInputs(), SourceInputs(), WorkLeft, FailureText) = 0 Then Exit For
            Dim As LongInt LastArgument = ContractSymbols(ProcedureId).ExplicitCount - 1
            If LastArgument < 0 OrElse LastArgument > UBound(PropertyInputs) OrElse PropertyInputs(LastArgument) = 0 Then
                FailureText = "operator spacing original setter value is unavailable": Exit For
            End If
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(CallId))), 3))
            OperatorSpacingAssignment Schema27Number(PropertyInputs(LastArgument), 1), _
                Schema27Find("LOC", "statement", Schema27Value(StatementRow, 1), "opening-token"), -1, StatementRow, _
                Bytes(), Files(), FileCount, Pending(), PendingCount, WorkLeft, FailureText
        Next CallId
    End If
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: operator spacing publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If .RuleId = "FBL-ASSIGN-006" Then
                ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, _
                    "Assignment `=` touches a unary prefix. Add a space after `=` to make the accepted assignment clear; preserve its operator and evaluation.", "assignment", SEVERITY_INFO
            Else
                ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, _
                    "A binary operator touches a spaced unary prefix. Add a space between the operators to make their existing roles clear; no operator rewrite is applied.", "format", SEVERITY_INFO
            End If
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_operator_spacing_rules.bi
