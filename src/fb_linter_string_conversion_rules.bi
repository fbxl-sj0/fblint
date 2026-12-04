' Project: fb-linter
' File: fb_linter_string_conversion_rules.bi
' Purpose: Review selected string-to-number conversions without name guessing.
' Responsibilities: Runtime VAL identities, original cast types and report sites.
' This file intentionally does NOT prove validation by an arbitrary user parser.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_STRING_CONVERSION_RULES_BI
#Define FB_LINTER_STRING_CONVERSION_RULES_BI

Function StringConversionRuntime(ByVal ExpressionRow As LongInt) As Integer
    If Schema27Number(ExpressionRow, 8) <> 9 Then Return 0
    Dim As LongInt ProcedureRow = Schema27Find("T", Schema27Value(ExpressionRow, 13))
    If Schema27Value(ProcedureRow, 3) <> "procedure" OrElse Schema27Value(ProcedureRow, 18) <> "runtime" Then Return 0
    ' These aliases identify the selected narrow and wide VAL overloads.
    ' User members and same-named procedures do not acquire runtime origin.
    Select Case Schema27Value(ProcedureRow, 15)
    Case "fb_VAL", "fb_VALINT", "fb_VALUINT", "fb_VALLNG", "fb_VALULNG", "fb_VALBOOL", _
         "fb_WstrVal", "fb_WstrValInt", "fb_WstrValUInt", "fb_WstrValLng", "fb_WstrValULng", "fb_WstrValBool"
        Return -1
    End Select
    Return 0
End Function

Function StringConversionCast(ByVal ExpressionRow As LongInt) As Integer
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If Schema27Value(OperandRow, 2) <> "cast" OrElse Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
    Dim As ConversionNumericType ResultType
    If NumericSemanticExpressionType(ExpressionRow, ResultType) = 0 Then Return 0
    Dim As LongInt InputRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Dim As LongInt InputType = Schema27Number(InputRow, 12)
    If (InputType And &H1E0) <> 0 Then Return 0
    Select Case (InputType And &H1FF)
    Case 4, 7, 17, 18, 26
        Return -1
    End Select
    Return 0
End Function

#Include Once "fb_linter_unchecked_c_conversions.bi"

Sub RunStringConversionChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse _
       RuleIsEnabled("FBL-STR-013", "str") = 0 OrElse SelectedRuleCount = 0 Then Exit Sub
    Dim As LongInt MaxExpressionId, WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As UByte Unevaluated(), Pending()
    Dim As LongInt OriginHeads(), NextOrigins()
    Dim As UncheckedConversionSite Sites()
    Dim As LongInt SiteCount
    Dim As String FailureText
    ReDim Sites(0 To 31)
    If CollectUncheckedCConversions(RootPath, Sites(), SiteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim Pending(0 To MaxExpressionId)
    Dim As LongInt ExpressionRow = Schema27First("E")
    Do While ExpressionRow > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt ExpressionId = Schema27Number(ExpressionRow, 1)
        If Unevaluated(ExpressionId) = 0 AndAlso _
           (StringConversionCast(ExpressionRow) OrElse StringConversionRuntime(ExpressionRow)) Then Pending(ExpressionId) = 1
        ExpressionRow = Schema27Rows(ExpressionRow).NextTag
    Loop
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: string conversion traversal budget exhausted for " + RootPath
        Exit Sub
    End If
    For ExpressionId As LongInt = 1 To MaxExpressionId
        If Pending(ExpressionId) Then
            Dim As UncheckedConversionSite Site
            BooleanExpressionSite RootPath, Schema27Find("E", LTrim(Str(ExpressionId))), 0, Site.Path, Site.LineNumber, Site.ColumnNumber
            Site.MessageText = "compiler-selected string-to-number conversion cannot report whether the complete input was valid."
            If Site.LineNumber > 0 Then
                If UncheckedConversionAppend(Sites(), SiteCount, Site, WorkLeft, FailureText) = 0 Then Exit For
            End If
        End If
    Next ExpressionId
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If SiteCount Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To SiteCount - 1
            If PlanFindingPublication(Sites(Slot).Path, Sites(Slot).LineNumber, Sites(Slot).ColumnNumber, _
               "FBL-STR-013", Sites(Slot).MessageText) = 0 Then Exit For
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: unchecked conversion publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    For Slot As LongInt = 0 To SiteCount - 1
        ConstantReportAt Sites(Slot).Path, Sites(Slot).LineNumber, Sites(Slot).ColumnNumber, _
            "FBL-STR-013", Sites(Slot).MessageText, "str"
    Next Slot
End Sub

#EndIf
' end of fb_linter_string_conversion_rules.bi
