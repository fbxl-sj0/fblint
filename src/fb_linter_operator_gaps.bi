' Project: fb-linter operator presentation
' File: fb_linter_operator_gaps.bi
' Purpose: Review excessive spaces and tabs on each side of native operators.
' Responsibilities: Original roles, independent gap policies and atomic advice.
' This file intentionally does NOT parse expressions or rewrite their evaluation.
#Ifndef FB_LINTER_OPERATOR_GAPS_BI
#Define FB_LINTER_OPERATOR_GAPS_BI
#Include Once "fb_linter_binary_spacing.bi"

Const OPERATOR_GAPS_WORK_LIMIT As LongInt = 32000000
Const OPERATOR_GAPS_SITE_LIMIT As Integer = 250000
Const OPERATOR_GAPS_BUCKETS As Integer = 65536

Type OperatorGapToken
    Origin As SemanticExpressionOrigin
    NextStart As Integer
    NextEnd As Integer
End Type

' -------------------------------------------------------------------------
' Original physical operators, independently of value type or lowering
' -------------------------------------------------------------------------

Private Function OperatorGapsBucket(ByVal FileRow As LongInt, ByVal Offset As LongInt) As Integer
    Return CInt((CULngInt(FileRow) * 131ull + CULngInt(Offset)) Mod OPERATOR_GAPS_BUCKETS)
End Function

Private Function OperatorGapsAdd(ByRef Origin As SemanticExpressionOrigin, Tokens() As OperatorGapToken, _
    ByRef Count As Integer, Starts() As Integer, Ends() As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Origin.Generated Then Return -1
    If Origin.EndByte <= Origin.StartByte OrElse Origin.FileRow < 1 OrElse Len(Origin.Path) = 0 Then
        FailureText = "operator gap token lacks a valid physical source": Return 0
    End If
    Dim As Integer Bucket = OperatorGapsBucket(Origin.FileRow, Origin.StartByte), Current = Starts(Bucket)
    Do While Current > 0
        If SemanticValueSpendWork(WorkLeft, "operator gap identity budget exceeded", FailureText) = 0 Then Return 0
        If Tokens(Current).Origin.FileRow = Origin.FileRow AndAlso Tokens(Current).Origin.StartByte = Origin.StartByte Then
            If Tokens(Current).Origin.EndByte <> Origin.EndByte Then
                FailureText = "operator gap receipts disagree on the token boundary": Return 0
            End If
            Return -1
        End If
        Current = Tokens(Current).NextStart
    Loop
    If Count >= OPERATOR_GAPS_SITE_LIMIT Then FailureText = "operator gap token limit exceeded": Return 0
    Count += 1
    If Count > UBound(Tokens) Then ReDim Preserve Tokens(0 To (UBound(Tokens) + 1) * 2 - 1)
    Tokens(Count).Origin = Origin
    Tokens(Count).NextStart = Starts(Bucket): Starts(Bucket) = Count
    Bucket = OperatorGapsBucket(Origin.FileRow, Origin.EndByte)
    Tokens(Count).NextEnd = Ends(Bucket): Ends(Bucket) = Count
    Return -1
End Function

Private Function OperatorGapsPrevious(ByVal FileRow As LongInt, ByVal Offset As LongInt, _
    Tokens() As OperatorGapToken, Ends() As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Integer Current = Ends(OperatorGapsBucket(FileRow, Offset))
    Do While Current > 0
        If SemanticValueSpendWork(WorkLeft, "operator gap predecessor budget exceeded", FailureText) = 0 Then Return 0
        If Tokens(Current).Origin.FileRow = FileRow AndAlso Tokens(Current).Origin.EndByte = Offset Then Return -1
        Current = Tokens(Current).NextEnd
    Loop
    Return 0
End Function

Private Function OperatorGapsAssignment(ByVal LocationRow As LongInt, Bytes() As String, Files() As LongInt, _
    ByVal FileCount As Integer, Tokens() As OperatorGapToken, ByRef Count As Integer, _
    Starts() As Integer, Ends() As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Schema27Value(LocationRow, 11) <> "mapped" Then Return -1
    If Schema27Find("MR", "statement", Schema27Value(LocationRow, 2), Schema27Value(LocationRow, 3)) > 0 Then Return -1
    Dim As SemanticExpressionOrigin Origin
    If OperatorSpacingLocation(LocationRow, Schema27Rows(LocationRow).ModuleOrdinal, Origin, FailureText) = 0 Then Return 0
    Dim As Integer Slot = OperatorSpacingFile(Origin.FileRow, Files(), FileCount, WorkLeft, FailureText)
    If Slot = 0 Then Return 0
    Dim As String Written
    If Origin.EndByte - Origin.StartByte > 36 Then Return -1
    If LiteralSourceDecode(Bytes(Slot), Origin.FileRow, LocationRow, Written, WorkLeft, FailureText) = 0 Then Return 0
    Written = UCase(Written)
    If Left(Written, 2) = "__" Then Written = Mid(Written, 3)
    Dim As KeywordContinuationCursor SourceEncoding
    KeywordContinuationEncoding Origin.FileRow, SourceEncoding
    Dim As Integer UnitBytes = IIf(SourceEncoding.UnitBytes > 0, SourceEncoding.UnitBytes, 1)
    If Schema20Choice(Written, "|+|-|*|/|\|^|&|MOD|AND|OR|XOR|EQV|IMP|SHL|SHR|") Then
        ' Native compound assignment captures its first token before the
        ' separate '=' is consumed. Coalesce only their actual adjacent bytes.
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(LocationRow, 2))
        Dim As String Ordinal = Mid(Schema27Value(LocationRow, 3), 21)
        Dim As String InputKey = "assignment-input:" + Schema27Value(LocationRow, 2) + ":" + Ordinal
        Dim As LongInt InputRow = Schema27Find("K", "symbol", Schema27Value(StatementRow, 4), InputKey)
        If FblintTsvField(Schema27Value(InputRow, 4), 2) <> "compound" Then Return -1
        If BinarySpacingUnit(Bytes(Slot), Origin.EndByte, SourceEncoding, WorkLeft, FailureText) = 61 Then
            Origin.EndByte += UnitBytes: Origin.EndColumnNumber += 1
        End If
    ElseIf Written = "=" Then
        If BinarySpacingUnit(Bytes(Slot), Origin.EndByte, SourceEncoding, WorkLeft, FailureText) = 62 Then
            Origin.EndByte += UnitBytes: Origin.EndColumnNumber += 1
        End If
    ElseIf Written <> "=>" Then
        ' Initializer receipts can point at DIM rather than at its '='. The
        ' independently retained original value below provides that boundary.
        Return -1
    End If
    Return OperatorGapsAdd(Origin, Tokens(), Count, Starts(), Ends(), WorkLeft, FailureText)
End Function

Private Function OperatorGapsValueBoundary(ByVal LocationRow As LongInt, Bytes() As String, Files() As LongInt, _
    ByVal FileCount As Integer, Tokens() As OperatorGapToken, ByRef Count As Integer, _
    Starts() As Integer, Ends() As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Schema27Value(LocationRow, 11) <> "mapped" Then Return -1
    Dim As SemanticExpressionOrigin Origin
    If OperatorSpacingLocation(LocationRow, Schema27Rows(LocationRow).ModuleOrdinal, Origin, FailureText) = 0 Then Return 0
    Dim As Integer Slot = OperatorSpacingFile(Origin.FileRow, Files(), FileCount, WorkLeft, FailureText)
    If Slot = 0 Then Return 0
    Dim As KeywordContinuationCursor SourceEncoding
    KeywordContinuationEncoding Origin.FileRow, SourceEncoding
    Dim As Integer UnitBytes = IIf(SourceEncoding.UnitBytes > 0, SourceEncoding.UnitBytes, 1), GapUnits
    Dim As LongInt Position = Origin.StartByte, Unit
    Do
        Unit = BinarySpacingUnit(Bytes(Slot), Position - UnitBytes, SourceEncoding, WorkLeft, FailureText)
        If Unit <> 9 AndAlso Unit <> 32 Then Exit Do
        Position -= UnitBytes: GapUnits += 1
    Loop
    Dim As Integer TokenUnits = 1
    If Unit = 62 Then
        If BinarySpacingUnit(Bytes(Slot), Position - 2 * UnitBytes, SourceEncoding, WorkLeft, FailureText) <> 61 Then Return -1
        TokenUnits = 2
    ElseIf Unit = 61 Then
        Dim As LongInt BeforeUnit = BinarySpacingUnit(Bytes(Slot), Position - 2 * UnitBytes, SourceEncoding, WorkLeft, FailureText)
        If BeforeUnit >= 0 AndAlso InStr("<>=+-*/\^&", Chr(BeforeUnit And 255)) > 0 Then Return -1
    Else
        Return -1
    End If
    ' This is an accepted original value's boundary, not a source-wide '='
    ' search. It includes defaults, enum/constant values and result/property
    ' writes without mistaking string contents or type grammar for operators.
    Origin.EndByte = Position: Origin.StartByte = Position - TokenUnits * UnitBytes
    Origin.EndLineNumber = Origin.LineNumber
    Origin.EndColumnNumber = Origin.ColumnNumber - GapUnits
    Origin.ColumnNumber = Origin.EndColumnNumber - TokenUnits
    Return OperatorGapsAdd(Origin, Tokens(), Count, Starts(), Ends(), WorkLeft, FailureText)
End Function

' Address punctuation has a dedicated native receipt rather than an EX row.
' Repeated * prefixes similarly retain their actual count before lowering can
' combine them or cancel an address. Read only that proved prefix and trivia.
Private Function OperatorGapsPointerPrefix(ByVal LocationRow As LongInt, Bytes() As String, Files() As LongInt, _
    ByVal FileCount As Integer, Tokens() As OperatorGapToken, ByRef Count As Integer, _
    Starts() As Integer, Ends() As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String Identity = Schema27Value(LocationRow, 2)
    Dim As LongInt PrefixCount = Schema27Number(Schema27Find("K", "expression", Identity, "pointer-dereference-count"), 4)
    Dim As UInteger Wanted = 42
    If Schema27Value(Schema27Find("K", "expression", Identity, "pointer-address-kind"), 4) = "address-of" Then
        PrefixCount = 1: Wanted = 64
    End If
    If PrefixCount < 1 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then Return -1
    ' Eight declared pointer levels plus the compiler's temporary address level.
    If PrefixCount > 9 Then FailureText = "operator gap pointer prefix count is invalid": Return 0
    Dim As KeywordContinuationCursor Cursor
    If KeywordContinuationLocation(LocationRow, Cursor, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
    Dim As UInteger CodePoint
    Dim As Integer ByteLength
    If KeywordContinuationScalar(Bytes(Cursor.FileSlot), Cursor, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Return 0
    If CodePoint <> Wanted Then Return -1
    Dim As LongInt FirstByte = Cursor.Offset
    For Prefix As Integer = 1 To PrefixCount
        Dim As FormalSpanFinding IgnoredMarker
        Dim As LongInt WordStart
        Dim As String IgnoredWord = KeywordContinuationGap(Bytes(Cursor.FileSlot), Cursor, IgnoredMarker, WordStart, WorkLeft, FailureText)
        If Len(FailureText) Then Return 0
        If KeywordContinuationScalar(Bytes(Cursor.FileSlot), Cursor, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Return 0
        If CodePoint <> Wanted OrElse Cursor.Offset - FirstByte > LITERAL_SOURCE_RANGE_LIMIT Then
            FailureText = "operator gap pointer prefix disagrees with its receipt": Return 0
        End If
        Dim As SemanticExpressionOrigin Origin
        Origin.FileRow = Cursor.FileRow: Origin.SourceRow = Cursor.SourceRow
        Origin.Path = Schema27Value(Cursor.FileRow, 2)
        Origin.StartByte = Cursor.Offset: Origin.EndByte = Cursor.Offset + ByteLength
        Origin.LineNumber = Cursor.LineNumber: Origin.EndLineNumber = Cursor.LineNumber
        Origin.ColumnNumber = Cursor.ColumnNumber + 1: Origin.EndColumnNumber = Cursor.ColumnNumber + 2
        If OperatorGapsAdd(Origin, Tokens(), Count, Starts(), Ends(), WorkLeft, FailureText) = 0 Then Return 0
        If KeywordContinuationAdvance(Bytes(Cursor.FileSlot), Cursor, WorkLeft, FailureText) = 0 Then Return 0
    Next Prefix
    Return -1
End Function

' -------------------------------------------------------------------------
' Four independent policies over the complete root-local token inventory
' -------------------------------------------------------------------------

Private Function OperatorGapsReview(ByRef Origin As SemanticExpressionOrigin, ByVal Direction As Integer, _
    Bytes() As String, Files() As LongInt, ByVal FileCount As Integer, Tokens() As OperatorGapToken, _
    Ends() As Integer, Pending() As OperatorSpacingFinding, ByRef PendingCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Integer Slot = OperatorSpacingFile(Origin.FileRow, Files(), FileCount, WorkLeft, FailureText)
    If Slot = 0 Then Return 0
    Dim As KeywordContinuationCursor SourceEncoding
    KeywordContinuationEncoding Origin.FileRow, SourceEncoding
    Dim As Integer UnitBytes = IIf(SourceEncoding.UnitBytes > 0, SourceEncoding.UnitBytes, 1), Units, HasTab
    Dim As LongInt Position = IIf(Direction < 0, Origin.StartByte - UnitBytes, Origin.EndByte), Unit
    Do
        Unit = BinarySpacingUnit(Bytes(Slot), Position, SourceEncoding, WorkLeft, FailureText)
        If Unit <> 9 AndAlso Unit <> 32 Then Exit Do
        If Unit = 9 Then HasTab = -1
        Units += 1: Position += Direction * UnitBytes
        If CLngInt(Units) * UnitBytes > LITERAL_SOURCE_RANGE_LIMIT Then
            FailureText = "operator gap exceeds its byte bound": Return 0
        End If
    Loop
    If Len(FailureText) Then Return 0
    If Units = 0 Then Return -1
    Dim As SemanticExpressionOrigin Site = Origin
    If Direction < 0 Then
        ' Leading indentation is not operator spacing. A gap between adjacent
        ' operators belongs only to the previous operator's after-policy.
        If Unit < 0 OrElse Unit = 10 OrElse Unit = 13 Then Return -1
        If OperatorGapsPrevious(Origin.FileRow, Position + UnitBytes, Tokens(), Ends(), WorkLeft, FailureText) Then Return -1
        Site.ColumnNumber -= Units
    Else
        ' Like the upstream logical-line rule, whitespace leading into a
        ' comment is comment layout, not spacing to the next operand.
        If Unit = 39 Then Return -1
        If Unit = 47 AndAlso BinarySpacingUnit(Bytes(Slot), Position + UnitBytes, SourceEncoding, WorkLeft, FailureText) = 39 Then Return -1
        Site.ColumnNumber = Origin.EndColumnNumber
    End If
    Dim As String RuleId
    If HasTab Then
        RuleId = IIf(Direction < 0, "FBL-FMT-029", "FBL-FMT-030")
    ElseIf Units > 1 Then
        RuleId = IIf(Direction < 0, "FBL-FMT-027", "FBL-FMT-028")
    End If
    If Len(RuleId) AndAlso RuleIsEnabled(RuleId, "format") Then _
        Return OperatorSpacingStage(Site, RuleId, Pending(), PendingCount, FailureText)
    Return IIf(Len(FailureText), 0, -1)
End Function

Private Function OperatorGapsMessage(ByRef RuleId As String) As String
    Dim As String MessageText
    Select Case RuleId
    Case "FBL-FMT-027": MessageText = "Multiple spaces before a native operator."
    Case "FBL-FMT-028": MessageText = "Multiple spaces after a native operator."
    Case "FBL-FMT-029": MessageText = "Tab before a native operator."
    Case "FBL-FMT-030": MessageText = "Tab after a native operator."
    End Select
    Return MessageText + " Prefer one space; preserve comments, continuations and evaluation. No automatic rewrite."
End Function

Sub RunOperatorGapChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 Then Exit Sub
    If RuleIsEnabled("FBL-FMT-027", "format") = 0 AndAlso RuleIsEnabled("FBL-FMT-028", "format") = 0 AndAlso _
       RuleIsEnabled("FBL-FMT-029", "format") = 0 AndAlso RuleIsEnabled("FBL-FMT-030", "format") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: operator gaps require native ownership for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 5) = {"parsed-expression-origins", "parsed-macro-expressions", "parsed-unary-prefixes", _
            "source-assignment-inputs", "parsed-pointer-addresses", "parsed-pointer-dereferences"}
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: operator gaps require " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = OPERATOR_GAPS_WORK_LIMIT, ByteCount
    Dim As String FailureText, Bytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, Count = 0, PendingCount = 0
    Dim As OperatorGapToken Tokens()
    ReDim Tokens(0 To 31)
    Dim As Integer Starts(), Ends()
    ReDim Starts(0 To OPERATOR_GAPS_BUCKETS - 1), Ends(0 To OPERATOR_GAPS_BUCKETS - 1)
    Dim As OperatorSpacingFinding Pending()
    ReDim Pending(0 To 31)
    If DeniedVerifySources(Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "operator gap expression budget exceeded", FailureText) = 0 Then Exit Do
        Dim As String Family = Schema27Value(RowIndex, 2), Code = Schema27Value(RowIndex, 3)
        Dim As String Expected = OperatorSpacingWritten(Code)
        If Code = "address-of" Then Expected = "@"
        If Schema20Choice(Family, "|binary|unary|") AndAlso Len(Expected) Then
            Dim As SemanticExpressionFact Fact
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 Then
                FailureText = "operator gap original expression is unavailable": Exit Do
            End If
            Dim As Integer Manufactured
            If Family = "binary" AndAlso (PrecedenceOperatorFamily(Code) > 0 OrElse Code = "concatenate") Then
                Dim As SemanticExpressionOperation Operation
                If SemanticExpressionGetOperation(Fact, Operation) = 0 Then
                    FailureText = "operator gap original operands are unavailable": Exit Do
                End If
                Manufactured = PrecedenceCompoundOperation(Fact, Operation, WorkLeft, FailureText)
            End If
            If Len(FailureText) Then Exit Do
            If Manufactured = 0 Then
                Dim As SemanticExpressionOrigin Origin
                If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 Then
                    FailureText = "operator gap physical origin is unavailable": Exit Do
                End If
                If Origin.Generated = 0 Then
                    If Expected = "@" OrElse Expected = "*" Then
                        Dim As Integer FileSlot = OperatorSpacingFile(Origin.FileRow, Files(), FileCount, WorkLeft, FailureText)
                        If FileSlot = 0 Then Exit Do
                        Dim As String Written
                        If LiteralSourceDecode(Bytes(FileSlot), Origin.FileRow, Origin.LocationRow, Written, WorkLeft, FailureText) = 0 Then Exit Do
                        Written = UCase(Written)
                        If Left(Written, 2) = "__" Then Written = Mid(Written, 3)
                        ' Named address/peek queries have call layout, not the
                        ' punctuator layout of their underlying @/* operation.
                        If (Expected = "@" AndAlso Schema20Choice(Written, "|VARPTR|PROCPTR|SADD|STRPTR|")) OrElse _
                           (Expected = "*" AndAlso Written = "PEEK") Then
                            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
                        End If
                    End If
                    If OperatorSpacingToken(Origin, Expected, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    If OperatorGapsAdd(Origin, Tokens(), Count, Starts(), Ends(), WorkLeft, FailureText) = 0 Then Exit Do
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("LOC")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        If SemanticValueSpendWork(WorkLeft, "operator gap location budget exceeded", FailureText) = 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "statement" AndAlso Left(Schema27Value(RowIndex, 3), 20) = "assignment-operator:" Then
            If OperatorGapsAssignment(RowIndex, Bytes(), Files(), FileCount, Tokens(), Count, Starts(), Ends(), WorkLeft, FailureText) = 0 Then Exit Do
        ElseIf Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "range" Then
            If OperatorGapsValueBoundary(RowIndex, Bytes(), Files(), FileCount, Tokens(), Count, Starts(), Ends(), WorkLeft, FailureText) = 0 Then Exit Do
            If OperatorGapsPointerPrefix(RowIndex, Bytes(), Files(), FileCount, Tokens(), Count, Starts(), Ends(), WorkLeft, FailureText) = 0 Then Exit Do
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As Integer = 1 To Count
        If Len(FailureText) Then Exit For
        For Direction As Integer = -1 To 1 Step 2
            If OperatorGapsReview(Tokens(Slot).Origin, Direction, Bytes(), Files(), FileCount, Tokens(), Ends(), Pending(), PendingCount, WorkLeft, FailureText) = 0 Then Exit For
        Next Direction
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, OperatorGapsMessage(.RuleId)) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: operator gap publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            Dim As String MessageText = OperatorGapsMessage(.RuleId)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, MessageText, "format", SEVERITY_INFO
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_operator_gaps.bi
