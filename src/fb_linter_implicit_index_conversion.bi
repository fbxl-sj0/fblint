' Project: fb-linter native index policies
' File: fb_linter_implicit_index_conversion.bi
' Purpose: Review implicit floating-to-integer native subscript conversions.
' Responsibilities: Original types, selected conversions and atomic sites.
' This file intentionally does NOT reject valid FreeBASIC or rewrite indexes.
#Ifndef FB_LINTER_IMPLICIT_INDEX_CONVERSION_BI
#Define FB_LINTER_IMPLICIT_INDEX_CONVERSION_BI
#Include Once "fb_linter_native_index_inputs.bi"

Const IMPLICIT_INDEX_SITE_LIMIT As Integer = 4096

Sub RunImplicitIndexConversionChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-ARR-022", "array") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: implicit index review requires complete compiler inputs for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 6) = {"native-index-conversion-inputs", "typed-source-expressions", "parsed-expression-origins", _
        "array-subscript-inputs", "string-subscript-inputs", "parsed-pointer-indexes", "pointer-access-origins"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Position As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Position)) = 0 Then
                RecordAnalysisFailure "fb-linter: implicit index review requires " + Required(Position) + " for " + RootPath: Exit Sub
            End If
        Next Position
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = NATIVE_INDEX_WORK_LIMIT, ByteCount
    Dim As String FailureText
    If NativeIndexInputs(WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Sites(0 To IMPLICIT_INDEX_SITE_LIMIT - 1)
    Dim As String Bytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), SiteCount
    Dim As Integer FileCount
    If DeniedVerifySources(Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: implicit index sources are incomplete: " + FailureText: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Left(Schema27Value(RowIndex, 3), Len("native-index-original:")) = "native-index-original:" Then
            Dim As SemanticExpressionFact OriginalFact
            If SemanticExpressionRead(Schema27Number(RowIndex, 4), OriginalFact) = 0 Then FailureText = "native index source type is unavailable": Exit Do
            ' An explicit CInt/Cast result already has an integral source type.
            ' Custom [] operators never enter the native index observation family.
            If OriginalFact.PointerDepth = 0 AndAlso (OriginalFact.Primitive = "single" OrElse OriginalFact.Primitive = "double") Then
                If SiteCount >= IMPLICIT_INDEX_SITE_LIMIT Then FailureText = "implicit index site budget exceeded": Exit Do
                Dim As SemanticExpressionOrigin Origin
                If SemanticExpressionGetOrigin(OriginalFact, Origin, WorkLeft) = 0 Then FailureText = "native index origin is unavailable": Exit Do
                Dim As String AnchorText
                If UnusedRoundingLocation(Origin.LocationRow, Sites(SiteCount), AnchorText, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                Dim As Integer Duplicate
                For Position As LongInt = 0 To SiteCount - 1
                    WorkLeft -= 1
                    If Sites(Position).Path = Sites(SiteCount).Path AndAlso Sites(Position).LineNumber = Sites(SiteCount).LineNumber AndAlso _
                       Sites(Position).ColumnNumber = Sites(SiteCount).ColumnNumber Then Duplicate = -1: Exit For
                Next Position
                If Duplicate = 0 Then SiteCount += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "implicit index traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Position As LongInt = 0 To SiteCount - 1
        ConstantReportAt Sites(Position).Path, Sites(Position).LineNumber, Sites(Position).ColumnNumber, "FBL-ARR-022", _
            "Floating native index requires a compiler-selected integer conversion. Review rounding and target range, and make the intended index conversion explicit. No automatic rewrite.", "array"
    Next Position
End Sub

#EndIf
' end of fb_linter_implicit_index_conversion.bi
