' Project: fb-linter operator readability
' File: fb_linter_precedence_rules.bi
' Purpose: Review ungrouped arithmetic, shift and bit-combining relationships.
' Responsibilities: Original parser operators, grouping boundaries and atomic sites.
' This file intentionally does NOT reconstruct precedence or reorder evaluation.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_PRECEDENCE_RULES_BI
#Define FB_LINTER_PRECEDENCE_RULES_BI

' These caps bound one root's receipt traversal and staged reporting sites.
' Failure is atomic rather than publishing a prefix of an oversized model.
Const PRECEDENCE_WORK_LIMIT As LongInt = 32000000
Const PRECEDENCE_SITE_LIMIT As Integer = 250000

' -------------------------------------------------------------------------
' Original syntax relationships, independent of selected value types
' -------------------------------------------------------------------------

Function PrecedenceOperatorFamily(ByRef OperatorText As String) As Integer
    Select Case OperatorText
    Case "add", "subtract", "multiply", "divide", "integer-divide", "modulo", "power"
        Return 1
    Case "shift-left", "shift-right"
        Return 2
    Case "and", "or", "xor", "equivalence", "implication"
        Return 3
    End Select
    Return 0
End Function

Function PrecedenceWrittenOperator(ByRef OperatorText As String) As String
    Select Case OperatorText
    Case "add": Return "+"
    Case "subtract": Return "-"
    Case "multiply": Return "*"
    Case "divide": Return "/"
    Case "integer-divide": Return "\"
    Case "modulo": Return "MOD"
    Case "power": Return "^"
    Case "shift-left": Return "SHL"
    Case "shift-right": Return "SHR"
    Case "and": Return "AND"
    Case "or": Return "OR"
    Case "xor": Return "XOR"
    Case "equivalence": Return "EQV"
    Case "implication": Return "IMP"
    End Select
    Return ""
End Function

Function PrecedenceMixedChild(ByVal ParentFamily As Integer, ByRef Child As SemanticExpressionFact) As Integer
    If Child.OperatorRow = 0 OrElse Schema27Value(Child.OperatorRow, 2) <> "binary" Then Return 0
    ' Parentheses and explicit conversions are boundaries, not transparent
    ' wrappers here. Arithmetic values folded by FBC retain their own EX.
    If Schema27Find("MR", "expression", LTrim(Str(Child.Identity)), "operator") > 0 Then Return 0
    Dim As Integer ChildFamily = PrecedenceOperatorFamily(Schema27Value(Child.OperatorRow, 3))
    Return (ChildFamily > 0 AndAlso ParentFamily <> ChildFamily)
End Function

Function PrecedenceCompoundOperation(ByRef Fact As SemanticExpressionFact, _
    ByRef Operation As SemanticExpressionOperation, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If Fact.StatementRow = 0 Then Return 0
    Dim As String Statement = Schema27Value(Fact.StatementRow, 1)
    Dim As String Owner = Schema27Value(Fact.StatementRow, 4)
    Dim As LongInt CountRow = Schema27Find("K", "symbol", Owner, "assignment-count:" + Statement)
    If CountRow = 0 Then
        FailureText = "precedence assignment closure is unavailable": Return 0
    End If
    ' FBC lowers And= to a binary And. Complete source-assignment receipts
    ' distinguish that manufactured adjacency from a written binary operator.
    ' Match both original input identities, not a statement-wide exemption:
    ' mixed operators in the compound assignment's RHS must still be reviewed.
    For Ordinal As LongInt = 1 To Schema27Number(CountRow, 4)
        Dim As LongInt InputRow = Schema27Find("K", "symbol", Owner, _
            "assignment-input:" + Statement + ":" + LTrim(Str(Ordinal)))
        Dim As String Payload = Schema27Value(InputRow, 4)
        WorkLeft -= 1 + Len(Payload)
        If WorkLeft < 0 OrElse InputRow = 0 Then
            FailureText = "precedence assignment lookup is incomplete or exceeds its budget": Return 0
        End If
        If FblintTsvField(Payload, 2) = "compound" AndAlso _
           FblintTsvField(Payload, 3) = Operation.OperatorText AndAlso _
           FblintTsvField(Payload, 0) = LTrim(Str(Operation.OriginalLeft.Identity)) AndAlso _
           FblintTsvField(Payload, 1) = LTrim(Str(Operation.OriginalRight.Identity)) Then Return -1
    Next Ordinal
    Return 0
End Function

Function PrecedenceStage(ByRef Fact As SemanticExpressionFact, ByRef Site As FormalSpanFinding, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionOrigin Origin
    If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 OrElse Origin.Generated Then
        FailureText = "precedence physical operator origin is unavailable": Return 0
    End If
    Dim As Integer FileSlot = 1
    Do While FileSlot <= FileCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "precedence source lookup budget exceeded": Return 0
        If VerifiedFiles(FileSlot) = Origin.FileRow Then Exit Do
        FileSlot += 1
    Loop
    ' The longest spelling is __SHL/__SHR in QB. Twenty bytes cover five
    ' characters even in UTF-32; reporting coordinates stay lexer coordinates.
    If FileSlot > FileCount OrElse Origin.LineNumber < 1 OrElse _
       Origin.LineNumber > CONSTRUCT_METRIC_POSITION_LIMIT OrElse Origin.ColumnNumber < 1 OrElse _
       Origin.ColumnNumber > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       Origin.EndByte - Origin.StartByte > 20 Then
        FailureText = "precedence physical operator exceeds its supported range": Return 0
    End If
    Dim As String WrittenText
    If LiteralSourceDecode(SourceBytes(FileSlot), Origin.FileRow, Origin.LocationRow, _
        WrittenText, WorkLeft, FailureText) = 0 Then Return 0
    WrittenText = UCase(WrittenText)
    If Left(WrittenText, 2) = "__" Then WrittenText = Mid(WrittenText, 3)
    Dim As String ExpectedText = PrecedenceWrittenOperator(Schema27Value(Fact.OperatorRow, 3))
    If Len(ExpectedText) = 0 OrElse WrittenText <> ExpectedText Then
        FailureText = "precedence physical operator disagrees with its parser receipt": Return 0
    End If
    Site.Path = Origin.Path
    Site.LineNumber = CInt(Origin.LineNumber): Site.ColumnNumber = CInt(Origin.ColumnNumber)
    Return -1
End Function

' -------------------------------------------------------------------------
' Per-root bounded staging and publication
' -------------------------------------------------------------------------

Sub RunPrecedenceRuleChecks(ByRef RootPath As String)
    If SemanticPrecedenceRulesEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    ' Older schema producers retain the established physical-range path.
    If Schema27CurrentProducerAvailable() = 0 Then Exit Sub
    If ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: precedence requires complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-macro-expressions") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "source-assignment-inputs") = 0 Then
            RecordAnalysisFailure "fb-linter: precedence requires original operator and macro coverage for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = PRECEDENCE_WORK_LIMIT, ByteCount
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    ' Only original parser adjacency establishes an ungrouped relationship.
    ' Types and overloads affect evaluation, not the written binding order.
    ' FreeBASIC shifts bind more tightly than addition, unlike Rust, so both
    ' parent/child directions participate. No upstream precedence is copied.
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "precedence expression work budget exceeded": Exit Do
        Dim As Integer ParentFamily = PrecedenceOperatorFamily(Schema27Value(RowIndex, 3))
        If Schema27Value(RowIndex, 2) = "binary" AndAlso ParentFamily > 0 AndAlso _
           Schema27Find("MR", "expression", Schema27Value(RowIndex, 1), "operator") = 0 Then
            Dim As SemanticExpressionFact Fact
            Dim As SemanticExpressionOperation Operation
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 OrElse _
               SemanticExpressionGetOperation(Fact, Operation) = 0 Then
                FailureText = "precedence original typed operands are unavailable": Exit Do
            End If
            If PrecedenceMixedChild(ParentFamily, Operation.OriginalLeft) OrElse _
               PrecedenceMixedChild(ParentFamily, Operation.OriginalRight) Then
                Dim As Integer IsCompound = PrecedenceCompoundOperation(Fact, Operation, WorkLeft, FailureText)
                If Len(FailureText) Then Exit Do
                If IsCompound = 0 Then
                    If PendingCount >= PRECEDENCE_SITE_LIMIT Then FailureText = "precedence site limit exceeded": Exit Do
                    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
                    If PrecedenceStage(Fact, Pending(PendingCount), SourceBytes(), VerifiedFiles(), _
                        FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    PendingCount += 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: precedence publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-STYLE-006", "Arithmetic, shift or bit-combining operators combine without grouping at one level; add parentheses to make the existing binding order clear. Preserve evaluation, conversions and overload calls; no automatic rewrite is applied.", "style"
    Next Slot
End Sub

#EndIf
' end of fb_linter_precedence_rules.bi
