' Project: fb-linter explicit conversion policy
' File: fb_linter_explicit_cast_rules.bi
' Purpose: Review every accepted source cast when explicitly requested.
' Responsibilities: Original cast identity, typed operands and atomic sites.
' This file intentionally does NOT decide whether a conversion loses information.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_EXPLICIT_CAST_RULES_BI
#Define FB_LINTER_EXPLICIT_CAST_RULES_BI

' This is a source policy, not a runtime safety claim. Same-type, lossless,
' overloaded and unevaluated casts still count. Implicit conversions do not:
' only the parser's original EX cast receipt establishes a written operation.
' All scratch belongs to the synchronous root pass; model readers are immutable.
Const EXPLICIT_CAST_WORK_LIMIT As LongInt = 32000000
Const EXPLICIT_CAST_SITE_LIMIT As Integer = 250000

' -------------------------------------------------------------------------
' Accepted spelling and physical or invocation reporting sites
' -------------------------------------------------------------------------

Function ExplicitCastKeyword(ByRef WrittenText As String) As Integer
    Dim As String KeywordText = UCase(WrittenText)
    ' QB exposes modern intrinsic keywords through the compiler's __ aliases.
    If Left(KeywordText, 2) = "__" Then KeywordText = Mid(KeywordText, 3)
    Select Case KeywordText
    Case "CAST", "CPTR", "CBOOL", "CBYTE", "CUBYTE", "CSHORT", "CUSHORT", _
         "CINT", "CUINT", "CLNG", "CULNG", "CLNGINT", "CULNGINT", _
         "CSNG", "CDBL", "CSIGN", "CUNSG"
        Return -1
    End Select
    Return 0
End Function

Function ExplicitCastStage(ByVal OperandRow As LongInt, ByVal PendingIndex As Integer, _
    Pending() As FormalSpanFinding, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact ResultFact, InputFact
    If SemanticExpressionRead(Schema27Number(OperandRow, 1), ResultFact) = 0 OrElse _
       SemanticExpressionRead(Schema27Number(OperandRow, 4), InputFact) = 0 OrElse _
       ResultFact.ModuleOrdinal <> InputFact.ModuleOrdinal Then
        FailureText = "explicit cast original typed inputs are unavailable": Return 0
    End If
    Dim As SemanticExpressionOrigin Origin
    If SemanticExpressionGetOrigin(ResultFact, Origin, WorkLeft, -1) = 0 Then
        FailureText = "explicit cast reporting origin is unavailable": Return 0
    End If
    Dim As LongInt LocationRow = Origin.LocationRow
    If Origin.Generated Then
        ' A macro invocation is advice, never an editable expansion range.
        If DeniedApiMacroSite(Schema27Number(Origin.MacroRow, 1), LocationRow, _
            Pending(PendingIndex).NameText, WorkLeft, FailureText) = 0 Then Return 0
    Else
        Dim As Integer FileSlot = 1
        Do While FileSlot <= FileCount
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "explicit cast source lookup budget exceeded": Return 0
            If VerifiedFiles(FileSlot) = Origin.FileRow Then Exit Do
            FileSlot += 1
        Loop
        ' The longest physical keyword is __CULNGINT. Forty bytes cover ten
        ' characters in every source encoding accepted by the compiler.
        If FileSlot > FileCount OrElse _
           Schema27Number(LocationRow, 10) - Schema27Number(LocationRow, 9) > 40 Then
            FailureText = "explicit cast physical keyword is unavailable": Return 0
        End If
        Dim As String WrittenText
        If LiteralSourceDecode(SourceBytes(FileSlot), Origin.FileRow, LocationRow, _
            WrittenText, WorkLeft, FailureText) = 0 Then Return 0
        If ExplicitCastKeyword(WrittenText) = 0 Then
            FailureText = "explicit cast physical keyword disagrees with its parser receipt": Return 0
        End If
        Pending(PendingIndex).NameText = UCase(WrittenText)
    End If
    Return DeniedNameAtLocation(LocationRow, PendingIndex, Pending(), SourceBytes(), _
        VerifiedFiles(), FileCount, WorkLeft, FailureText)
End Function

' -------------------------------------------------------------------------
' Complete original-cast coverage and bounded atomic publication
' -------------------------------------------------------------------------

Sub RunExplicitCastPolicyChecks(ByRef RootPath As String)
    If SemanticExplicitCastPolicyEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: explicit cast policy requires complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For FeatureIndex As Integer = 1 To 3
            Dim As String FeatureText
            Select Case FeatureIndex
            Case 1: FeatureText = "explicit-cast-inputs"
            Case 2: FeatureText = "parsed-expression-origins"
            Case 3: FeatureText = "parsed-macro-expressions"
            End Select
            If ExpressionReceiptCapability(ModuleOrdinal, FeatureText) = 0 Then
                RecordAnalysisFailure "fb-linter: explicit cast policy requires " + FeatureText + " for " + RootPath: Exit Sub
            End If
        Next FeatureIndex
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = EXPLICIT_CAST_WORK_LIMIT, ByteCount
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "explicit cast expression budget exceeded": Exit Do
        If Schema27Value(RowIndex, 2) = "cast" AndAlso Schema27Value(RowIndex, 3) = "cast" Then
            If PendingCount >= EXPLICIT_CAST_SITE_LIMIT Then FailureText = "explicit cast site limit exceeded": Exit Do
            If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
            If ExplicitCastStage(RowIndex, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            PendingCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: explicit cast publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-NUM-047", "Selected explicit-cast policy requires review of this compiler-parsed conversion, even when lossless or unevaluated. Use a documented conversion boundary or suppress an intentional cast; no automatic rewrite is applied.", "num"
    Next Slot
End Sub

#EndIf
' end of fb_linter_explicit_cast_rules.bi
