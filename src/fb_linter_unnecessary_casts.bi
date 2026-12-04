' Project: fb-linter conversion checks
' File: fb_linter_unnecessary_casts.bi
' Purpose: Publish exact native same-type cast findings without source inference.
' Responsibilities: Accepted original operands, verified origins and atomic staging.
' This file intentionally does NOT rewrite casts or guess literal suffixes.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_UNNECESSARY_CASTS_BI
#Define FB_LINTER_UNNECESSARY_CASTS_BI
#Include Once "fb_linter_unnecessary_cast_facts.bi"

Function UnnecessaryCastPhysicalToken(ByRef Fact As SemanticExpressionFact, ByVal TokenText As String) As Integer
    TokenText = UCase(TokenText)
    If Left(TokenText, 2) = "__" Then TokenText = Mid(TokenText, 3)
    Dim As String ConceptText = Schema27Value(Fact.RowIndex, 10)
    Dim As String PrimitiveText = Fact.Primitive
    ' This is an attribution check after the compiler proved the cast. It
    ' cannot recognize a call, select its type or manufacture cast ownership.
    Select Case TokenText
    Case "CAST", "CPTR": Return -1
    Case "CBOOL": Return (ConceptText = "convert-to-boolean" AndAlso PrimitiveText = "boolean")
    Case "CSIGN": Return (ConceptText = "convert-to-signed")
    Case "CUNSG": Return (ConceptText = "convert-to-unsigned")
    Case "CSNG": Return (ConceptText = "convert-to-float" AndAlso PrimitiveText = "single")
    Case "CDBL": Return (ConceptText = "convert-to-float" AndAlso PrimitiveText = "double")
    Case "CINT", "CUINT": Return (ConceptText = "convert-to-integer" AndAlso SemanticExpressionIsInteger(Fact))
    Case "CBYTE": Return (ConceptText = "convert-to-integer" AndAlso PrimitiveText = "byte")
    Case "CUBYTE": Return (ConceptText = "convert-to-integer" AndAlso PrimitiveText = "ubyte")
    Case "CSHORT": Return (ConceptText = "convert-to-integer" AndAlso PrimitiveText = "short")
    Case "CUSHORT": Return (ConceptText = "convert-to-integer" AndAlso PrimitiveText = "ushort")
    Case "CLNG": Return (ConceptText = "convert-to-integer" AndAlso PrimitiveText = "long")
    Case "CULNG": Return (ConceptText = "convert-to-integer" AndAlso PrimitiveText = "ulong")
    Case "CLNGINT": Return (ConceptText = "convert-to-integer" AndAlso PrimitiveText = "longint")
    Case "CULNGINT": Return (ConceptText = "convert-to-integer" AndAlso PrimitiveText = "ulongint")
    Case Else: Return 0
    End Select
    Return 0
End Function

Sub RunUnnecessaryCastChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticUnnecessaryCastEnabled() = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ConstantExpressionFactsComplete = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: native casts require complete compiler ownership for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = UNUSED_ROUNDING_WORK_LIMIT, ModuleRow = Schema27First("M")
    Dim As LongInt RowIndex = 0
    Dim As Integer FileCount = 0, PendingCount = 0
    Dim As String FailureText
    Do While ModuleRow > 0
        If SemanticValueSpendWork(WorkLeft, "native cast capability budget exceeded", FailureText) = 0 Then Exit Do
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "lowered-ast") = 0 Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: native casts require original expression and node ownership for " + RootPath
            Exit Sub
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        Dim As Integer Eligible
        Dim As SemanticExpressionFact Fact
        If UnnecessaryCastEligible(RowIndex, Schema27Epoch, Eligible, Fact, WorkLeft, FailureText) = 0 Then Exit Do
        If Eligible Then
            Dim As SemanticExpressionOrigin Origin
            If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 Then
                FailureText = "native cast reporting origin is unavailable": Exit Do
            End If
            If Schema27Number(Origin.LocationRow, 10) - Schema27Number(Origin.LocationRow, 9) > UNUSED_ROUNDING_TOKEN_BYTE_LIMIT Then
                FailureText = "native cast reporting token exceeds its limit": Exit Do
            End If
            Dim As FormalSpanFinding Site
            Dim As String AnchorText
            If UnusedRoundingLocation(Origin.LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            If Origin.Generated = 0 AndAlso UnnecessaryCastPhysicalToken(Fact, AnchorText) = 0 Then
                FailureText = "native cast does not match its physical token": Exit Do
            End If
            Dim As Integer Duplicate
            For Slot As Integer = 0 To PendingCount - 1
                If SemanticValueSpendWork(WorkLeft, "native cast staging budget exceeded", FailureText) = 0 Then Exit For
                If Pending(Slot).LineNumber = Site.LineNumber AndAlso Pending(Slot).ColumnNumber = Site.ColumnNumber AndAlso _
                   ComparablePath(Pending(Slot).Path) = ComparablePath(Site.Path) Then Duplicate = -1: Exit For
            Next Slot
            If Len(FailureText) Then Exit Do
            If Duplicate = 0 Then
                If PendingCount >= UNUSED_ROUNDING_SITE_LIMIT Then FailureText = "native cast site limit exceeded": Exit Do
                If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                Pending(PendingCount) = Site: PendingCount += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: native cast publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, "FBL-NUM-037", _
            "Built-in cast preserves the operand's exact native type, value and storage. " + _
            "Retain operand evaluation and grouping when simplifying; no automatic rewrite is applied.", "num"
    Next Slot
End Sub

#EndIf
' end of fb_linter_unnecessary_casts.bi
