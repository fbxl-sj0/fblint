' Project: fb-linter application spacing
' File: fb_linter_call_spacing.bi
' Purpose: Review whitespace before compiler-owned parameter/index delimiters.
' Responsibilities: Native bindings/expressions, fresh scalar gaps and atomic sites.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: RunCallSpacingChecks(ByRef RootPath As String).
' This file intentionally does NOT contain:
' - automatic source rewriting or compiler model generation.
#Ifndef FB_LINTER_CALL_SPACING_BI
#Define FB_LINTER_CALL_SPACING_BI
#Include Once "fb_linter_keyword_continuations.bi"

Const CALL_SPACING_WORK_LIMIT As LongInt = 32000000
Const CALL_SPACING_SITE_LIMIT As Integer = 250000
Const CALL_SPACING_BUCKET_COUNT As Integer = 65536

Type CallSpacingFinding
    Site As FormalSpanFinding
    FileRow As LongInt
    Offset As LongInt
    NextHash As Integer
End Type

' -------------------------------------------------------------------------
' Bounded physical presentation after a native name or postfix
' -------------------------------------------------------------------------

Private Function CallSpacingStage(ByRef First As KeywordContinuationCursor, _
    Pending() As CallSpacingFinding, ByRef Count As Integer, Buckets() As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Integer Bucket = CInt((CULngInt(First.FileRow) * 131ull + CULngInt(First.Offset)) Mod CALL_SPACING_BUCKET_COUNT)
    Dim As Integer Current = Buckets(Bucket)
    Do While Current > 0
        If SemanticValueSpendWork(WorkLeft, "call spacing deduplication budget exceeded", FailureText) = 0 Then Return 0
        If Pending(Current).FileRow = First.FileRow AndAlso Pending(Current).Offset = First.Offset Then Return -1
        Current = Pending(Current).NextHash
    Loop
    If Count >= CALL_SPACING_SITE_LIMIT OrElse First.LineNumber < 1 OrElse _
       First.LineNumber > CONSTRUCT_METRIC_POSITION_LIMIT OrElse First.ColumnNumber < 0 OrElse _
       First.ColumnNumber >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "call spacing finding limit exceeded": Return 0
    End If
    Count += 1
    If Count > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
    With Pending(Count)
        .FileRow = First.FileRow: .Offset = First.Offset: .NextHash = Buckets(Bucket)
        .Site.Path = Schema27Value(First.FileRow, 2)
        .Site.LineNumber = First.LineNumber: .Site.ColumnNumber = First.ColumnNumber + 1
    End With
    Buckets(Bucket) = Count
    Return -1
End Function

Private Function CallSpacingGap(ByRef Cursor As KeywordContinuationCursor, Bytes() As String, _
    Pending() As CallSpacingFinding, ByRef Count As Integer, Buckets() As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As KeywordContinuationCursor First = Cursor
    Dim As Integer HasGap, SkipTail
    Do While Cursor.Offset < Cursor.Limit
        If Cursor.Offset - First.Offset > LITERAL_SOURCE_RANGE_LIMIT Then
            FailureText = "call spacing gap exceeds its byte bound": Return 0
        End If
        Dim As UInteger CodePoint
        Dim As Integer ByteLength
        If KeywordContinuationScalar(Bytes(Cursor.FileSlot), Cursor, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Return 0
        If SkipTail Then
            If CodePoint = 10 OrElse CodePoint = 13 Then SkipTail = 0
        ElseIf CodePoint = 9 OrElse CodePoint = 32 Then
            HasGap = -1
        ElseIf CodePoint = 95 AndAlso HasGap Then
            Dim As KeywordContinuationCursor Look = Cursor
            Look.Offset += ByteLength
            Dim As UInteger NextPoint
            Dim As Integer NextLength
            If Look.Offset >= Look.Limit Then Return -1
            If KeywordContinuationScalar(Bytes(Cursor.FileSlot), Look, NextPoint, NextLength, WorkLeft, FailureText) = 0 Then Return 0
            If KeywordContinuationIdent(NextPoint) OrElse NextPoint = 35 Then Return -1
            ' The lexer discards the entire remainder after a standalone _.
            ' Preserve that spelling and any comments; this rule has no fix.
            SkipTail = -1
        Else
            If HasGap AndAlso (CodePoint = 40 OrElse CodePoint = 91) Then _
                Return CallSpacingStage(First, Pending(), Count, Buckets(), WorkLeft, FailureText)
            ' Bare newlines and comments are not removable parameter spacing.
            Return -1
        End If
        If KeywordContinuationAdvance(Bytes(Cursor.FileSlot), Cursor, WorkLeft, FailureText) = 0 Then Return 0
    Loop
    Return -1
End Function

Private Function CallSpacingLocation(ByVal LocationRow As LongInt, ByVal Mode As Integer, _
    Bytes() As String, Files() As LongInt, ByVal FileCount As Integer, _
    Pending() As CallSpacingFinding, ByRef Count As Integer, Buckets() As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then Return -1
    Dim As KeywordContinuationCursor Cursor
    If KeywordContinuationLocation(LocationRow, Cursor, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt EndByte = Schema27Number(LocationRow, 10)
    If EndByte <= Cursor.Offset OrElse EndByte > Cursor.Limit Then
        FailureText = "call spacing native token range is invalid": Return 0
    End If
    If Mode = 1 OrElse Mode = 3 Then
        ' A parsed expression can start with a primary application even when
        ' its call was folded away. NOT and placement NEW are grammar prefixes,
        ' not applications of a name to a parenthesized argument.
        Dim As String WordText
        Do While Cursor.Offset < EndByte
            Dim As UInteger CodePoint
            Dim As Integer ByteLength
            If KeywordContinuationScalar(Bytes(Cursor.FileSlot), Cursor, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Return 0
            If KeywordContinuationIdent(CodePoint) = 0 Then Exit Do
            If Len(WordText) >= 128 Then Return -1
            WordText += Chr(CodePoint)
            If KeywordContinuationAdvance(Bytes(Cursor.FileSlot), Cursor, WorkLeft, FailureText) = 0 Then Return 0
        Loop
        If Len(WordText) = 0 Then Return -1
        WordText = UCase(WordText)
        If Left(WordText, 2) = "__" Then WordText = Mid(WordText, 3)
        If WordText = "NOT" OrElse WordText = "NEW" Then Return -1
        ' A digit-starting literal is not an application name.
        If Asc(WordText) >= 48 AndAlso Asc(WordText) <= 57 Then Return -1
        ' A bare mapped macro name is not the written body of an expression.
        ' Mode 3 admits it only after a resolved application has been proved.
        If Mode = 1 AndAlso Cursor.Offset >= EndByte Then Return -1
    Else
        If Mode = 2 Then
            ' An original closing expression delimiter can itself be the
            ' receiver of another call or subscript. Do not reparse its body.
            Dim As Integer UnitBytes = IIf(Cursor.UnitBytes = 0, 1, Cursor.UnitBytes)
            Dim As UInteger LastUnit
            If Cursor.UnitBytes = 0 Then
                LastUnit = Asc(Bytes(Cursor.FileSlot), CInt(EndByte))
            Else
                LastUnit = SourceUnicodeUnit(Bytes(Cursor.FileSlot), CInt(EndByte - UnitBytes + 1), UnitBytes, Cursor.BigEndian)
            End If
            If LastUnit <> 41 AndAlso LastUnit <> 93 Then Return -1
        End If
        Cursor.Offset = EndByte
        Cursor.LineNumber = Schema27Number(LocationRow, 7): Cursor.ColumnNumber = Schema27Number(LocationRow, 8)
    End If
    Return CallSpacingGap(Cursor, Bytes(), Pending(), Count, Buckets(), WorkLeft, FailureText)
End Function

' A sized conversion ends its callee with '>', not an identifier. The native
' cast operand starts just after its real opening parenthesis, so locate that
' delimiter from the operand receipt instead of parsing its width expression.
Private Function CallSpacingSizedCast(ByVal ExpressionRow As LongInt, ByVal LocationRow As LongInt, _
    Bytes() As String, Files() As LongInt, ByVal FileCount As Integer, _
    Pending() As CallSpacingFinding, ByRef Count As Integer, Buckets() As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt OperationRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If Schema27Value(OperationRow, 2) <> "cast" OrElse Schema27Value(LocationRow, 11) <> "mapped" Then Return -1
    Dim As LongInt InputLocation = Schema27Find("LOC", "expression", Schema27Value(OperationRow, 4), "range")
    If Schema27Value(InputLocation, 11) <> "mapped" OrElse _
       Schema27Value(InputLocation, 4) <> Schema27Value(LocationRow, 4) Then Return -1
    Dim As KeywordContinuationCursor Cursor
    If KeywordContinuationLocation(LocationRow, Cursor, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
    Dim As String WordText = KeywordContinuationWord(Bytes(Cursor.FileSlot), Cursor, WorkLeft, FailureText)
    If Len(FailureText) Then Return 0
    If Left(WordText, 2) = "__" Then WordText = Mid(WordText, 3)
    If WordText <> "CINT" AndAlso WordText <> "CUINT" Then Return -1
    Dim As Integer UnitBytes = IIf(Cursor.UnitBytes = 0, 1, Cursor.UnitBytes), FoundParen
    Dim As LongInt Position = Schema27Number(InputLocation, 9), AfterType
    Dim As LongInt FirstByte = Cursor.Offset
    For Pass As Integer = 0 To 1
        FoundParen = 0
        Do While Position - FirstByte >= UnitBytes
            If SemanticValueSpendWork(WorkLeft, "call spacing sized-cast budget exceeded", FailureText) = 0 Then Return 0
            Position -= UnitBytes
            Dim As UInteger CodePoint
            If Cursor.UnitBytes = 0 Then
                CodePoint = Asc(Bytes(Cursor.FileSlot), CInt(Position + 1))
            Else
                CodePoint = SourceUnicodeUnit(Bytes(Cursor.FileSlot), CInt(Position + 1), UnitBytes, Cursor.BigEndian)
            End If
            If CodePoint = 9 OrElse CodePoint = 10 OrElse CodePoint = 13 OrElse CodePoint = 32 Then Continue Do
            If Pass = 0 AndAlso CodePoint = 40 Then
                FoundParen = -1: Exit Do
            ElseIf Pass = 1 AndAlso CodePoint = 62 Then
                AfterType = Position + UnitBytes: FoundParen = -1: Exit Do
            End If
            Return -1
        Loop
        If FoundParen = 0 Then Return -1
    Next Pass
    If AfterType - FirstByte > LITERAL_SOURCE_RANGE_LIMIT Then
        FailureText = "call spacing sized-cast prefix exceeds its bound": Return 0
    End If
    Do While Cursor.Offset < AfterType
        If KeywordContinuationAdvance(Bytes(Cursor.FileSlot), Cursor, WorkLeft, FailureText) = 0 Then Return 0
    Loop
    If Cursor.Offset <> AfterType Then FailureText = "call spacing sized-cast boundary is invalid": Return 0
    Return CallSpacingGap(Cursor, Bytes(), Pending(), Count, Buckets(), WorkLeft, FailureText)
End Function

' -------------------------------------------------------------------------
' Native ownership, root-local staging and publication
' -------------------------------------------------------------------------

Sub RunCallSpacingChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-FMT-026", "format") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: call spacing requires native ownership for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 2) = {"parsed-expression-origins", "macro-expansions", "parsed-macro-expressions"}
        For Position As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Position)) = 0 Then
                RecordAnalysisFailure "fb-linter: call spacing requires " + Required(Position) + " for " + RootPath: Exit Sub
            End If
        Next Position
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = CALL_SPACING_WORK_LIMIT, ByteCount
    Dim As String FailureText, Bytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, Count = 0
    Dim As CallSpacingFinding Pending()
    ReDim Pending(0 To 31)
    Dim As Integer Buckets()
    ReDim Buckets(0 To CALL_SPACING_BUCKET_COUNT - 1)
    If DeniedVerifySources(Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt BindingRow = Schema27First("B"), Ordinal = 0
    Do While BindingRow > 0
        If SemanticValueSpendWork(WorkLeft, "call spacing binding budget exceeded", FailureText) = 0 Then Exit Do
        Ordinal += 1
        Dim As String KindText = Schema27Value(Schema27Find("T", Schema27Value(BindingRow, 1)), 3)
        ' Preprocessor definitions and labels are not parameter declarations.
        If Schema20Choice(KindText, "|procedure|variable|field|constant|parameter|") Then
            If CallSpacingLocation(Schema27Find("LOC", "binding", LTrim(Str(Ordinal)), "range"), 0, _
                Bytes(), Files(), FileCount, Pending(), Count, Buckets(), WorkLeft, FailureText) = 0 Then Exit Do
        End If
        BindingRow = Schema27Rows(BindingRow).NextTag
    Loop
    Dim As LongInt ExpressionRow = Schema27First("E")
    Do While ExpressionRow > 0 AndAlso Len(FailureText) = 0
        If SemanticValueSpendWork(WorkLeft, "call spacing expression budget exceeded", FailureText) = 0 Then Exit Do
        Dim As LongInt LocationRow = Schema27Find("LOC", "expression", Schema27Value(ExpressionRow, 1), "range")
        Dim As LongInt OperationRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        ' Physical LOC ranges remain authoritative after #LINE even when E's
        ' old physical flag is cleared. Never drop their folded applications.
        For Mode As Integer = 1 To 2
            If CallSpacingLocation(LocationRow, Mode, Bytes(), Files(), FileCount, Pending(), Count, Buckets(), WorkLeft, FailureText) = 0 Then Exit For
        Next Mode
        If Len(FailureText) Then Exit Do
        If Schema27Number(ExpressionRow, 2) = 0 AndAlso ((Schema27Number(ExpressionRow, 8) = 9 AndAlso _
            Schema27Value(Schema27Find("T", Schema27Value(ExpressionRow, 13)), 3) = "procedure") OrElse _
            Schema27Value(OperationRow, 2) = "cast" OrElse Schema27Number(ExpressionRow, 8) = 18) Then
            ' A mapped macro name may stand for a resolved callee. A folded
            ' object macro or generated operator alone does not prove a call.
            CallSpacingLocation LocationRow, 3, Bytes(), Files(), FileCount, Pending(), Count, Buckets(), WorkLeft, FailureText
        End If
        If Len(FailureText) = 0 Then CallSpacingSizedCast ExpressionRow, LocationRow, Bytes(), Files(), FileCount, Pending(), Count, Buckets(), WorkLeft, FailureText
        ExpressionRow = Schema27Rows(ExpressionRow).NextTag
    Loop
    Dim As LongInt MacroRow = Schema27First("MI")
    Do While MacroRow > 0 AndAlso Len(FailureText) = 0
        If SemanticValueSpendWork(WorkLeft, "call spacing macro budget exceeded", FailureText) = 0 Then Exit Do
        Dim As LongInt DefinitionRow = Schema27Find("MD", Schema27Value(MacroRow, 3))
        If Schema20Choice(Schema27Value(DefinitionRow, 6), "|tokens|macro-callback|") OrElse Schema27Number(DefinitionRow, 9) = 1 Then
            CallSpacingLocation Schema27Find("LOC", "macro-attempt", Schema27Value(MacroRow, 1), "name"), 0, _
                Bytes(), Files(), FileCount, Pending(), Count, Buckets(), WorkLeft, FailureText
        End If
        MacroRow = Schema27Rows(MacroRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    Dim As String MessageText = "Whitespace before a compiler-owned parameter or subscript delimiter. Keep names/postfixes adjacent to the delimiter where practical; no automatic rewrite of comments, continuations or macros."
    For Slot As Integer = 1 To Count
        With Pending(Slot).Site
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, "FBL-FMT-026", MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: call spacing publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As Integer = 1 To Count
        With Pending(Slot).Site
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, "FBL-FMT-026", MessageText, "format", SEVERITY_INFO
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_call_spacing.bi
