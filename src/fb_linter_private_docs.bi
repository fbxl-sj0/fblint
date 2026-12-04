' Project: fb-linter private documentation
' File: fb_linter_private_docs.bi
' Purpose: Review missing documentation on compiler-selected non-public source items.
' Responsibilities: Comment ownership, per-symbol coverage and atomic policy findings.
' This file intentionally does NOT change visibility, signatures or documentation text.
#Ifndef FB_LINTER_PRIVATE_DOCS_BI
#Define FB_LINTER_PRIVATE_DOCS_BI
#Include Once "fb_linter_private_doc_inputs.bi"
#Include Once "fb_linter_private_doc_groups.bi"

Private Function PrivateDocLine(ByRef TextValue As String, ByRef SourcePath As String, _
    ByVal LineNumber As Integer, ByVal ColumnStart As Integer, ByRef EmptyHeader As ParameterDocHeader, _
    ByRef FenceKind As Integer, ByRef FileScope As Integer, ByRef Coverage As ParameterDocCoverage, _
    Pending() As PrivateUseFinding, ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As Integer Position = 1
    Do While ParameterDocSpace(TextValue, Position)
        Dim As String Ch = Mid(TextValue, Position, 1)
        If Ch <> "'" AndAlso Ch <> "*" AndAlso Ch <> "!" Then Exit Do
        Position += 1
    Loop
    ' A linter control is metadata, not documentation. Its suppression must
    ' retain the usual honor-suppressions behavior at final publication.
    If LCase(Mid(TextValue, Position, 7)) = "fblint:" Then
        WorkLeft -= Len(TextValue) + 1: Return WorkLeft >= 0
    End If
    Return ParameterDocLine(TextValue, SourcePath, LineNumber, ColumnStart, EmptyHeader, FenceKind, FileScope, _
        Coverage, Pending(), PendingCount, WorkLeft, FailureText)
End Function

Sub RunPrivateDocumentationChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-DOC-025", "doc") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse Schema27FactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: private documentation requires complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For FeatureIndex As Integer = 0 To 6
            Dim As String Feature
            Select Case FeatureIndex
            Case 0: Feature = "procedure-typing-inputs"
            Case 1: Feature = "identifier-type-hints"
            Case 2: Feature = "accepted-line-comment-markers"
            Case 3: Feature = "accepted-block-comment-spans"
            Case 4: Feature = "statement-opening-tokens"
            Case 5: Feature = "declaration-typing-inputs"
            Case 6: Feature = "procedure-callback-inputs"
            End Select
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), Feature), 3) <> "available" Then
                RecordAnalysisFailure "fb-linter: private documentation requires " + Feature + " for " + RootPath: Exit Sub
            End If
        Next FeatureIndex
    Next ModuleOrdinal
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), WorkLeft = PARAMETER_DOC_WORK_LIMIT, ByteCount
    Dim As Integer FileCount
    DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    WorkLeft += ByteCount * 8
    Dim As ProcedureTypeInput Headers()
    Dim As PrivateDocHeader Metadata()
    Dim As PrivateDocItem Items()
    Dim As LongInt HeaderCount, ItemCount
    If Len(FailureText) = 0 Then PrivateDocInputs Headers(), HeaderCount, Metadata(), Items(), ItemCount, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText
    Dim As ParameterDocRegion Regions()
    Dim As Integer RegionCount
    If Len(FailureText) = 0 Then ParameterDocRegions Headers(), HeaderCount, Regions(), RegionCount, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText
    Dim As ParameterDocGroup Groups()
    Dim As Integer GroupCount
    If Len(FailureText) = 0 Then PrivateDocGroups Regions(), RegionCount, Groups(), GroupCount, SourceBytes(), Metadata(), WorkLeft, FailureText
    Dim As UByte Documented(), Reported()
    ReDim Documented(0 To UBound(ContractSymbols)), Reported(0 To UBound(ContractSymbols))
    Dim As UByte HeaderDocumented()
    ReDim HeaderDocumented(0 To HeaderCount)
    Dim As PrivateUseFinding UnusedPending(), Pending()
    Dim As LongInt UnusedPendingCount, PendingCount
    ReDim UnusedPending(0 To 31), Pending(0 To 31)
    For GroupId As Integer = 1 To GroupCount
        If Len(FailureText) Then Exit For
        Dim As Integer HeaderSlot = Groups(GroupId).OwnerHeader
        If HeaderSlot = 0 Then Continue For
        Dim As ParameterDocHeader EmptyHeader
        EmptyHeader.HasAnonymous = -1
        Dim As ParameterDocCoverage Coverage
        ParameterDocCoverageInit Coverage
        Dim As Integer FenceKind, FileScope, RegionId = Groups(GroupId).FirstRegion
        Do While RegionId > 0 AndAlso Len(FailureText) = 0
            Dim As KeywordContinuationCursor Cursor = Regions(RegionId).Cursor
            Dim As String SourcePath = Schema27Value(Cursor.FileRow, 2)
            Dim As String TextValue
            Dim As Integer LineNumber = Cursor.LineNumber, ColumnStart = Cursor.ColumnNumber
            Do While Cursor.Offset < Cursor.Limit
                Dim As UInteger CodePoint
                Dim As Integer ByteLength
                If KeywordContinuationScalar(SourceBytes(Cursor.FileSlot), Cursor, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Exit Do
                If CodePoint = 10 OrElse CodePoint = 13 Then
                    If PrivateDocLine(TextValue, SourcePath, LineNumber, ColumnStart, EmptyHeader, FenceKind, FileScope, _
                        Coverage, UnusedPending(), UnusedPendingCount, WorkLeft, FailureText) = 0 Then Exit Do
                    TextValue = ""
                Else
                    TextValue += SourceUnicodeScalarText(CodePoint)
                End If
                If KeywordContinuationAdvance(SourceBytes(Cursor.FileSlot), Cursor, WorkLeft, FailureText) = 0 Then Exit Do
                If CodePoint = 10 OrElse CodePoint = 13 Then LineNumber = Cursor.LineNumber: ColumnStart = Cursor.ColumnNumber
            Loop
            If Len(FailureText) = 0 AndAlso Len(TextValue) Then
                PrivateDocLine TextValue, SourcePath, LineNumber, ColumnStart, EmptyHeader, FenceKind, FileScope, _
                    Coverage, UnusedPending(), UnusedPendingCount, WorkLeft, FailureText
            End If
            RegionId = Regions(RegionId).NextComment
        Loop
        If FileScope = 0 AndAlso Coverage.HasText Then HeaderDocumented(HeaderSlot) = 1
    Next GroupId
    For Slot As LongInt = 1 To ItemCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        If HeaderDocumented(Items(Slot).HeaderSlot) Then Documented(Items(Slot).SymbolId) = 1
    Next Slot
    For Slot As LongInt = 1 To ItemCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt SymbolId = Items(Slot).SymbolId
        If Documented(SymbolId) OrElse Reported(SymbolId) Then Continue For
        Reported(SymbolId) = 1
        Dim As String NameText = ContractSymbols(SymbolId).NameText
        If Len(NameText) = 0 Then NameText = ContractSymbols(SymbolId).ProcedureKind
        Dim As String MessageText = "Non-public source item '" + NameText + _
            "' has no associated documentation comment. Describe its purpose or contract under this explicit documentation policy."
        PrivateUseAppend Pending(), PendingCount, Items(Slot).Site, "FBL-DOC-025", MessageText, WorkLeft
    Next Slot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "private documentation work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: private documentation publication budget exceeded for " + RootPath: Exit Sub
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "doc"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_private_docs.bi
