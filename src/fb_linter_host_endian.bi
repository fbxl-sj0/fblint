' Project: fb-linter portability checks
' File: fb_linter_host_endian.bi
' Purpose: Report selected native numeric byte conversions when explicitly requested.
' Responsibilities: Validate original operation receipts, coverage and physical sites.
' This file intentionally does NOT infer file formats, parse calls or rewrite code.
#Ifndef FB_LINTER_HOST_ENDIAN_BI
#Define FB_LINTER_HOST_ENDIAN_BI

' The compiler owns the byte-order choice. Runtime call matching alone loses
' constant CV calls; spelling alone confuses numeric reinterpretation overloads
' and source procedures with the builtins. Independent H/K groups and a module
' count close both gaps before any findings are published.
' Each accepted model is synchronous. Scratch state belongs to this invocation
' and cannot survive a reader reset or be shared across worker roots.
Const HOST_ENDIAN_WORK_LIMIT As LongInt = 64000000
Const HOST_ENDIAN_MEMORY_LIMIT As LongInt = 268435456
Const HOST_ENDIAN_SITE_LIMIT As LongInt = 100000

' -------------------------------------------------------------------------
' Original parser operations and target-selected runtime identities
' -------------------------------------------------------------------------

Private Function HostEndianOperation(ByVal RowIndex As LongInt, ByRef Fact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SemanticValueSpendWork(WorkLeft, "native byte input budget exceeded", FailureText) = 0 Then Return 0
    Dim As String IdentityText = Schema27Value(RowIndex, 2)
    Dim As SemanticExpressionFact Operand
    Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
    If Schema27Value(RowIndex, 1) <> "expression" OrElse Schema27Value(RowIndex, 3) <> "expression" OrElse _
       SemanticExpressionRead(Schema27Number(RowIndex, 2), Fact) = 0 OrElse _
       SemanticExpressionRead(Schema27Number(RowIndex, 4), Operand) = 0 Then Return 0
    If Fact.ModuleOrdinal <> ModuleOrdinal OrElse Operand.ModuleOrdinal <> ModuleOrdinal OrElse _
       Operand.Identity >= Fact.Identity OrElse Fact.StatementRow = 0 OrElse _
       Operand.StatementRow <> Fact.StatementRow OrElse _
       Schema27Value(Schema27Find("STE", Schema27Value(Fact.StatementRow, 1)), 3) <> "parsed" Then Return 0
    Dim As String Keys(0 To 4) = {"native-byte-kind", "native-byte-width", "native-byte-token", "native-byte-operand", "native-byte-callee"}
    For Slot As Integer = 0 To UBound(Keys)
        Dim As LongInt PropertyRow = Schema27Find("K", "expression", IdentityText, Keys(Slot))
        If PropertyRow = 0 OrElse Schema27Rows(PropertyRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
    Next Slot
    Dim As String KindText = ExpressionReceiptProperty(IdentityText, "native-byte-kind")
    Dim As String WidthText = ExpressionReceiptProperty(IdentityText, "native-byte-width")
    Dim As String TokenText = ExpressionReceiptProperty(IdentityText, "native-byte-token")
    Dim As LongInt ByteWidth, TokenId
    If FblintParseSemanticInteger(WidthText, ByteWidth) = 0 OrElse _
       FblintParseSemanticInteger(TokenText, TokenId) = 0 OrElse _
       WidthText <> LTrim(Str(ByteWidth)) OrElse TokenText <> LTrim(Str(TokenId)) OrElse _
       Schema27Value(RowIndex, 6) <> TokenText OrElse _
       ExpressionReceiptProperty(IdentityText, "native-byte-operand") <> Schema27Value(RowIndex, 4) Then Return 0
    If ByteWidth <> 2 AndAlso ByteWidth <> 4 AndAlso ByteWidth <> 8 Then Return 0
    ' These lexer IDs come from the pinned FB_TOKEN enum in core/fbint.bi.
    ' CVI/MKI accept explicit16/32/64 widths and dialect-dependent INTEGER.
    Dim As String AliasText
    Select Case TokenId
    Case 426: If KindText <> "unpack" OrElse ByteWidth <> 8 Then Return 0
        AliasText = "FB_CVD"
    Case 427: If KindText <> "unpack" OrElse ByteWidth <> 4 Then Return 0
        AliasText = "FB_CVS"
    Case 428: If KindText <> "unpack" Then Return 0
    Case 429: If KindText <> "unpack" OrElse ByteWidth <> 4 Then Return 0
    Case 430: If KindText <> "unpack" OrElse ByteWidth <> 2 Then Return 0
    Case 431: If KindText <> "unpack" OrElse ByteWidth <> 8 Then Return 0
    Case 432: If KindText <> "pack" OrElse ByteWidth <> 8 Then Return 0
        AliasText = "FB_MKD"
    Case 433: If KindText <> "pack" OrElse ByteWidth <> 4 Then Return 0
        AliasText = "FB_MKS"
    Case 434: If KindText <> "pack" Then Return 0
    Case 435: If KindText <> "pack" OrElse ByteWidth <> 4 Then Return 0
    Case 436: If KindText <> "pack" OrElse ByteWidth <> 2 Then Return 0
    Case 437: If KindText <> "pack" OrElse ByteWidth <> 8 Then Return 0
    Case Else: Return 0
    End Select
    If KindText = "unpack" Then
        Select Case Operand.Dtype And &H1FF
        Case 4, 7, 17, 18, 26
        Case Else: If ByteWidth <> 2 Then Return 0
        End Select
        If Fact.HasStorageBytes = 0 OrElse Fact.StorageBytes <> ByteWidth OrElse Fact.PointerDepth Then Return 0
        If Len(AliasText) = 0 Then
            Select Case ByteWidth
            Case 2: AliasText = "FB_CVSHORT"
            Case 4: AliasText = "FB_CVL"
            Case 8: AliasText = "FB_CVLONGINT"
            End Select
        End If
    Else
        If (Fact.Dtype And &H1FF) <> 17 Then Return 0
        If Len(AliasText) = 0 Then
            Select Case ByteWidth
            Case 2: AliasText = "FB_MKSHORT"
            Case 4: AliasText = "FB_MKL"
            Case 8: AliasText = "FB_MKLONGINT"
            End Select
        End If
    End If
    Dim As String CalleeText = ExpressionReceiptProperty(IdentityText, "native-byte-callee")
    Dim As LongInt CalleeId
    If FblintParseSemanticInteger(CalleeText, CalleeId) = 0 OrElse CalleeId < 0 OrElse CalleeText <> LTrim(Str(CalleeId)) Then Return 0
    If Fact.ClassId = 9 OrElse Fact.ClassId = 5 Then
        If Fact.ClassId = 9 AndAlso CalleeId <> Fact.SymbolId Then Return 0
        If Fact.ClassId = 5 AndAlso (TokenId <> 428 OrElse KindText <> "unpack") Then Return 0
        Dim As LongInt ProcedureRow = Schema27Find("T", CalleeText)
        Dim As String SelectedAlias = UCase(Schema27Value(ProcedureRow, 15))
        If ProcedureRow = 0 OrElse Schema27Rows(ProcedureRow).ModuleOrdinal <> ModuleOrdinal OrElse _
           Schema27Value(ProcedureRow, 3) <> "procedure" OrElse Schema27Value(ProcedureRow, 18) <> "runtime" Then Return 0
        If SelectedAlias <> AliasText Then
            If TokenId <> 434 OrElse SelectedAlias <> "FB_MKI" Then Return 0
            Dim As LongInt IntegerType = Schema27Find("Y", LTrim(Str(ModuleOrdinal)), "8")
            If Schema27Number(IntegerType, 4) <> ByteWidth Then Return 0
        End If
    ElseIf Fact.ClassId = 16 Then
        ' Only integer CV string constants fold in this grammar. Floating
        ' decoders retain their runtime call; packing never folds here.
        If CalleeId <> 0 OrElse KindText <> "unpack" OrElse TokenId < 428 OrElse TokenId > 431 OrElse _
           SemanticExpressionIsInteger(Fact) = 0 OrElse Fact.ValueRow = 0 Then Return 0
    Else
        Return 0
    End If
    Return -1
End Function

Private Function HostEndianInputs(Marked() As UByte, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Long Counts(), Closures()
    ReDim Counts(0 To Schema27Count("M")), Closures(0 To Schema27Count("M"))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 5) = "native-byte-input" Then
            Dim As SemanticExpressionFact Fact
            If HostEndianOperation(RowIndex, Fact, WorkLeft, FailureText) = 0 Then Exit Do
            If Marked(Fact.RowIndex) Then Exit Do
            Marked(Fact.RowIndex) = 1: Counts(Fact.ModuleOrdinal) += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If RowIndex <> 0 Then FailureText = "native byte conversion group is inconsistent": Return 0
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Left(KeyText, 12) = "native-byte-" Then
            If Left(KeyText, 18) = "native-byte-count:" Then
                Dim As LongInt CountValue, OwnerRow = Schema27Find("S", Schema27Value(RowIndex, 2))
                Dim As String CountText = Schema27Value(RowIndex, 4)
                If Schema27Value(RowIndex, 1) <> "symbol" OrElse OwnerRow = 0 OrElse _
                   Schema27Number(OwnerRow, 3) <> 8 OrElse Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                   Closures(ModuleOrdinal) OrElse Mid(KeyText, 19) <> LTrim(Str(ModuleOrdinal)) OrElse _
                   FblintParseSemanticInteger(CountText, CountValue) = 0 OrElse CountValue < 0 OrElse _
                   CountText <> LTrim(Str(CountValue)) OrElse CountValue <> Counts(ModuleOrdinal) Then Exit Do
                Closures(ModuleOrdinal) = CLng(RowIndex)
            Else
                Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 2))
                If Schema27Value(RowIndex, 1) <> "expression" OrElse ExpressionRow = 0 OrElse Marked(ExpressionRow) = 0 Then Exit Do
                If KeyText <> "native-byte-kind" AndAlso KeyText <> "native-byte-width" AndAlso _
                   KeyText <> "native-byte-token" AndAlso KeyText <> "native-byte-operand" AndAlso KeyText <> "native-byte-callee" Then Exit Do
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If RowIndex <> 0 Then FailureText = "native byte conversion coverage is inconsistent": Return 0
    For ModuleOrdinal As LongInt = 1 To UBound(Closures)
        If Closures(ModuleOrdinal) = 0 Then FailureText = "native byte conversion coverage is unavailable": Return 0
    Next ModuleOrdinal
    Return -1
End Function

' -------------------------------------------------------------------------
' Atomic root staging and publication
' -------------------------------------------------------------------------

Private Function HostEndianSiteBefore(ByRef FirstSite As FormalSpanFinding, ByRef SecondSite As FormalSpanFinding) As Integer
    If FirstSite.Path <> SecondSite.Path Then Return (FirstSite.Path < SecondSite.Path)
    If FirstSite.LineNumber <> SecondSite.LineNumber Then Return (FirstSite.LineNumber < SecondSite.LineNumber)
    Return (FirstSite.ColumnNumber <= SecondSite.ColumnNumber)
End Function

Private Function HostEndianSortSites(Sites() As FormalSpanFinding, ByVal SiteCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ' Nested expressions are exported inside-out. A bounded bottom-up merge
    ' restores physical order without recursive sorting or quadratic insertion.
    If SiteCount < 2 Then Return -1
    Dim As FormalSpanFinding Scratch()
    ReDim Scratch(0 To SiteCount - 1)
    Dim As LongInt RunSize = 1
    Do While RunSize < SiteCount
        For FirstSlot As LongInt = 0 To SiteCount - 1 Step RunSize * 2
            Dim As LongInt MiddleSlot = FirstSlot + RunSize, EndSlot = FirstSlot + RunSize * 2
            If MiddleSlot > SiteCount Then MiddleSlot = SiteCount
            If EndSlot > SiteCount Then EndSlot = SiteCount
            Dim As LongInt LeftSlot = FirstSlot, RightSlot = MiddleSlot
            For OutputSlot As LongInt = FirstSlot To EndSlot - 1
                If SemanticValueSpendWork(WorkLeft, "native byte site ordering budget exceeded", FailureText) = 0 Then Return 0
                Dim As Integer TakeLeft = (RightSlot >= EndSlot)
                If LeftSlot < MiddleSlot AndAlso RightSlot < EndSlot Then TakeLeft = HostEndianSiteBefore(Sites(LeftSlot), Sites(RightSlot))
                If LeftSlot >= MiddleSlot Then TakeLeft = 0
                If TakeLeft Then
                    Scratch(OutputSlot) = Sites(LeftSlot): LeftSlot += 1
                Else
                    Scratch(OutputSlot) = Sites(RightSlot): RightSlot += 1
                End If
            Next OutputSlot
        Next FirstSlot
        For Slot As LongInt = 0 To SiteCount - 1
            If SemanticValueSpendWork(WorkLeft, "native byte site ordering budget exceeded", FailureText) = 0 Then Return 0
            Sites(Slot) = Scratch(Slot)
        Next Slot
        RunSize *= 2
    Loop
    Return -1
End Function

Sub RunHostEndianChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-IO-025"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "io") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: native byte conversions require complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 2) = {"native-byte-conversion-inputs", "parsed-expression-origins", "parsed-macro-expressions"}
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: native byte conversions require " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    If Schema27RowCount * 64 > HOST_ENDIAN_MEMORY_LIMIT Then
        RecordAnalysisFailure "fb-linter: native byte conversion scratch limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As UByte Marked()
    ReDim Marked(0 To Schema27RowCount)
    Dim As LongInt WorkLeft = HOST_ENDIAN_WORK_LIMIT, PendingCount
    Dim As String FailureText
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    If HostEndianInputs(Marked(), WorkLeft, FailureText) Then
        Dim As LongInt RowIndex = Schema27First("E")
        Do While RowIndex > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            If Marked(RowIndex) Then
                Dim As SemanticExpressionFact Fact
                Dim As SemanticExpressionOrigin Origin
                If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 OrElse _
                   SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 Then
                    FailureText = "native byte conversion origin is unavailable": Exit Do
                End If
                ' The shared origin query resolves generated operations to a
                ' checked physical macro invocation. That anchor supports
                ' advice, but must never be treated as editable expansion bytes.
                If PendingCount >= HOST_ENDIAN_SITE_LIMIT Then FailureText = "native byte conversion site limit exceeded": Exit Do
                If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                Dim As AssignmentStorage Storage
                Storage.LocationRow = Origin.LocationRow
                If SelfAssignmentSite(Storage, Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit Do
                PendingCount += 1
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    End If
    If WorkLeft < 0 Then FailureText = "native byte conversion work budget exceeded"
    If Len(FailureText) = 0 Then HostEndianSortSites Pending(), PendingCount, WorkLeft, FailureText
    ' A macro can select several native operations at one invocation.
    ' Publish one piece of advice at that physical source site.
    If Len(FailureText) = 0 AndAlso PendingCount > 1 Then
        Dim As LongInt UniqueCount
        For Slot As LongInt = 0 To PendingCount - 1
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "native byte site deduplication budget exceeded": Exit For
            If UniqueCount > 0 Then
                With Pending(UniqueCount - 1)
                    If .Path = Pending(Slot).Path AndAlso .LineNumber = Pending(Slot).LineNumber AndAlso _
                       .ColumnNumber = Pending(Slot).ColumnNumber Then Continue For
                End With
            End If
            Pending(UniqueCount) = Pending(Slot)
            UniqueCount += 1
        Next Slot
        PendingCount = UniqueCount
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "This built-in numeric byte conversion uses the target's native byte order. " + _
        "Choose and document the byte order and numeric width for a portable format, or suppress this policy for intentional native data. No automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: native byte conversion publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "io"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_host_endian.bi
