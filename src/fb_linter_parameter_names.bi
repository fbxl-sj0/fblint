' Project: fb-linter declaration presentation policies
' File: fb_linter_parameter_names.bi
' Purpose: Review unnamed formals in compiler-owned, defined interfaces.
' Responsibilities: Exact written names, signature ownership and bounded exclusions.
' This file intentionally does NOT parse signatures, rename parameters or change ABI.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_PARAMETER_NAMES_BI
#Define FB_LINTER_PARAMETER_NAMES_BI

Function NamedFormalTypeList(ByRef OptionName As String, ByRef ValueText As String) As String
    Dim As String Result = AncestorIgnoreList(OptionName, ValueText)
    ValidateIdentifierList OptionName, Result, -1
    ' Qualified tag names require a name at every namespace boundary. Keep
    ' this stricter policy local instead of changing existing identifier lists.
    If InStr(Result, "..") > 0 Then
        Print "fb-linter: "; OptionName; " requires nonempty qualified-name components"
        End 2
    End If
    Return Result
End Function

Function NamedFormalCanonicalId(ByVal SymbolId As LongInt, AliasLinks() As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt Visits
    Do While SymbolId > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse SymbolId > UBound(AliasLinks) OrElse Visits > UBound(AliasLinks) Then Return 0
        If AliasLinks(SymbolId) = 0 Then Return SymbolId
        SymbolId = AliasLinks(SymbolId)
    Loop
    Return 0
End Function

Function NamedFormalIgnoredType(ByVal ParameterId As LongInt, ByVal IsDescriptor As Integer, _
    ByRef WorkLeft As LongInt) As Integer
    If Len(Options.IgnoredUnnamedParameterTypes) = 0 Then Return 0
    If IsDescriptor Then Return 0
    With ContractSymbols(ParameterId)
        ' A pointer or array of tag objects is not itself a tag argument.
        If (.DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) <> 0 OrElse _
           .SubTypeId = 0 Then Return 0
        Dim As LongInt TypeId = .SubTypeId
        If ContractSymbols(TypeId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT AndAlso _
           ContractSymbols(TypeId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS Then Return 0
        Dim As String QualifiedName
        If AncestorQualifiedName(TypeId, QualifiedName, WorkLeft) = 0 Then
            WorkLeft = -1: Return 0
        End If
        WorkLeft -= Len(QualifiedName) + Len(Options.IgnoredUnnamedParameterTypes)
        If WorkLeft < 0 Then Return 0
        Return InStr(";" + Options.IgnoredUnnamedParameterTypes + ";", ";" + UCase(QualifiedName) + ";") > 0
    End With
End Function

Function NamedFormalHasComment(ByRef RawText As String, ByRef EncodingText As String, _
    ByVal LocationRow As LongInt, ByVal IsDescriptor As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt StartByte = Schema27Number(LocationRow, 9)
    Dim As LongInt EndByte = Schema27Number(LocationRow, 10)
    Dim As LongInt ByteCount = EndByte - StartByte
    If StartByte < 0 OrElse ByteCount < 0 OrElse EndByte > Len(RawText) Then
        FailureText = "named-formal source bytes are invalid": Return 0
    End If
    WorkLeft -= ByteCount
    If WorkLeft < 0 Then FailureText = "named-formal comment budget exceeded": Return 0
    Dim As String SourceText = Mid(RawText, CInt(StartByte + 1), CInt(ByteCount))
    Dim As String Marker, DecodedText
    Select Case EncodingText
    Case "utf-16le": Marker = Chr(255, 254)
    Case "utf-16be": Marker = Chr(254, 255)
    Case "utf-32le": Marker = Chr(255, 254, 0, 0)
    Case "utf-32be": Marker = Chr(0, 0, 254, 255)
    End Select
    If Len(Marker) > 0 Then
        SourceText = Marker + SourceText
        If SourceUnicodeDecodeWide(SourceText, DecodedText, FailureText) = 0 Then Return 0
        SourceText = DecodedText
    End If
    ' A genuinely nameless occurrence observes the first grammar token rather
    ' than an identifier. Reject a forged empty name on an ordinary name range.
    Dim As LongInt NameRow = Schema27Find("LOC", "declaration", Schema27Value(LocationRow, 2), "range")
    If Schema27Value(NameRow, 4) <> Schema27Value(LocationRow, 4) OrElse _
       Schema27Number(NameRow, 5) <> Schema27Number(LocationRow, 5) OrElse _
       Schema27Number(NameRow, 6) <> Schema27Number(LocationRow, 6) OrElse _
       Schema27Number(NameRow, 5) <> Schema27Number(NameRow, 7) Then
        FailureText = "nameless-formal first-token observation is inconsistent": Return 0
    End If
    Dim As LongInt TokenChars = Schema27Number(NameRow, 8) - Schema27Number(NameRow, 6)
    If TokenChars <> 2 AndAlso TokenChars <> 5 AndAlso (TokenChars <> 1 OrElse IsDescriptor = 0) Then
        FailureText = "nameless-formal first token is unavailable": Return 0
    End If
    Dim As String FirstToken = LCase(Left(SourceText, CInt(TokenChars)))
    ' An unnamed array starts at '(' instead of a mode or AS token. Only the
    ' compiler's descriptor mode admits this case; a scalar cannot claim it.
    If FirstToken <> "as" AndAlso FirstToken <> "byval" AndAlso FirstToken <> "byref" AndAlso _
       (FirstToken <> "(" OrElse IsDescriptor = 0) Then
        FailureText = "nameless-formal first token does not match the compiler receipt": Return 0
    End If
    Dim As Integer Position = 1, EndPosition, BlockDepth, EscapeActive
    Dim As String SourceLine, MaskText, CommentTags
    Do While Position <= Len(SourceText)
        EndPosition = Position
        Do While EndPosition <= Len(SourceText)
            If Mid(SourceText, EndPosition, 1) = Chr(13) OrElse Mid(SourceText, EndPosition, 1) = Chr(10) Then Exit Do
            EndPosition += 1
        Loop
        SourceLine = Mid(SourceText, Position, EndPosition - Position)
        If SourceMaskLine(SourceLine, BlockDepth, EscapeActive, MaskText, 0, _
            ContractLanguageText = "fb", @CommentTags) = 0 Then
            FailureText = "named-formal comment boundaries are unavailable": Return 0
        End If
        If InStr(CommentTags, Chr(SOURCE_COMMENT_BLOCK_FIRST)) > 0 Then Return -1
        Position = EndPosition + 1
        If Mid(SourceText, EndPosition, 2) = Chr(13, 10) Then Position += 1
    Loop
    Return 0
End Function

Sub RunParameterNameChecks(ByRef RootPath As String)
    If (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse _
       RuleIsEnabled("FBL-API-020", "api") = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    Dim As String FailureText
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse UBound(ContractSymbols) < 1 Then
        FailureText = "parameter-name policy requires a complete compiler model"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            Dim As LongInt CapabilityRow = Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "formal-parameter-spans")
            If Schema27Value(CapabilityRow, 3) <> "available" Then
                FailureText = "written formal declarations are unavailable in this compiler export": Exit For
            End If
        Next ModuleOrdinal
    End If
    If Len(FailureText) > 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ByteCount
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    Dim As Integer Variadic(), HasBody()
    Dim As LongInt AliasLinks()
    ReDim Variadic(0 To Schema27Count("S"))
    ReDim HasBody(0 To Schema27Count("S"))
    ReDim AliasLinks(0 To Schema27Count("S"))
    ' H owns canonical-symbol links; J describes an AST jump table and cannot
    ' establish symbol replacement. P is occurrence-keyed, so body membership
    ' must use its actual procedure field instead of the record's lookup key.
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) <> "canonical-symbol" Then
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        End If
        Dim As LongInt OriginalId = Schema27Number(RowIndex, 2)
        Dim As LongInt ReplacementId = Schema27Number(RowIndex, 4)
        If WorkLeft < 0 OrElse OriginalId < 1 OrElse OriginalId > UBound(AliasLinks) OrElse _
           ReplacementId < 1 OrElse ReplacementId > UBound(AliasLinks) OrElse _
           Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 3) <> "symbol" Then
            FailureText = "named-formal canonical ownership is unavailable": Exit Do
        End If
        AliasLinks(OriginalId) = ReplacementId
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("P")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        Dim As LongInt ProcedureId = NamedFormalCanonicalId(Schema27Number(RowIndex, 1), AliasLinks(), WorkLeft)
        If ProcedureId < 1 OrElse ProcedureId > UBound(HasBody) OrElse WorkLeft < 0 Then
            FailureText = "named-formal body ownership is unavailable": Exit Do
        End If
        HasBody(ProcedureId) = -1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("G")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        Dim As LongInt ParameterId = NamedFormalCanonicalId(Schema27Number(RowIndex, 2), AliasLinks(), WorkLeft)
        If ParameterId < 1 OrElse ParameterId > UBound(Variadic) OrElse WorkLeft < 0 Then
            FailureText = "named-formal slot ownership budget exceeded": Exit Do
        End If
        ' Keep independent mode bits: an array descriptor must not gain a tag
        ' exemption, but it is still an ordinary formal for naming purposes.
        If Schema27Value(RowIndex, 4) = "vararg" Then Variadic(ParameterId) Or= 1
        If Schema27Value(RowIndex, 4) = "bydesc" Then Variadic(ParameterId) Or= 2
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("DCL")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "named-formal declaration budget exceeded": Exit Do
        If Schema27Value(RowIndex, 3) <> "parameter-prototype" OrElse Len(Schema27Value(RowIndex, 4)) > 0 Then
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        End If
        Dim As LongInt LocationRow = Schema27Find("LOC", "declaration", Schema27Value(RowIndex, 1), "formal")
        If LocationRow = 0 Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        Dim As LongInt ParameterRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
        Dim As LongInt ParameterId = NamedFormalCanonicalId(Schema27Number(RowIndex, 2), AliasLinks(), WorkLeft)
        Dim As LongInt ProcedureId = NamedFormalCanonicalId(Schema27Number(ParameterRow, 11), AliasLinks(), WorkLeft)
        If ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) OrElse _
           ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) OrElse WorkLeft < 0 Then
            FailureText = "named-formal signature ownership is unavailable": Exit Do
        End If
        With ContractSymbols(ProcedureId)
            ' Anonymous callback signatures and declaration-only foreign APIs
            ' have no owned body. Actual override IDs are independent evidence.
            If .ProcedureKind = "procedure-pointer" OrElse _
               (HasBody(ProcedureId) = 0 AndAlso .OverrideId = 0) OrElse _
               (Variadic(ParameterId) And 1) Then
                RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            End If
        End With
        If NamedFormalIgnoredType(ParameterId, Variadic(ParameterId) And 2, WorkLeft) Then
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        End If
        If WorkLeft < 0 Then FailureText = "named-formal type policy budget exceeded": Exit Do
        If Schema27Value(LocationRow, 11) <> "mapped" Then
            FailureText = "named-formal physical coordinates are unverified": Exit Do
        End If
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
        Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
        Dim As Integer FileSlot = 1
        Do While FileSlot <= FileCount
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "named-formal source lookup budget exceeded": Exit Do
            If VerifiedFiles(FileSlot) = FileRow Then Exit Do
            FileSlot += 1
        Loop
        If Len(FailureText) > 0 Then Exit Do
        If FileSlot > FileCount Then
            Dim As LongInt FileBytes = Schema27Number(FileRow, 3)
            If FileRow = 0 OrElse FileBytes < 0 OrElse FileBytes > FORMAL_SPAN_BYTE_LIMIT - ByteCount OrElse _
               FileCount >= FORMAL_SPAN_FILE_LIMIT Then
                FailureText = "named-formal source input budget exceeded": Exit Do
            End If
            FileCount += 1: FileSlot = FileCount
            Dim As String FilePath = Schema27Value(FileRow, 2)
            If FixReadBytes(FilePath, SourceBytes(FileSlot)) = 0 OrElse Len(SourceBytes(FileSlot)) <> FileBytes OrElse _
               SourceRevisionDigest(SourceBytes(FileSlot)) <> Schema27Value(FileRow, 4) Then
                FailureText = "named-formal source revision changed or is unavailable": Exit Do
            End If
            VerifiedFiles(FileSlot) = FileRow: ByteCount += FileBytes
        End If
        Dim As String EncodingText = Schema27Value(FileRow, 5)
        If NamedFormalHasComment(SourceBytes(FileSlot), EncodingText, LocationRow, _
            Variadic(ParameterId) And 2, WorkLeft, FailureText) Then
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        End If
        If Len(FailureText) > 0 Then Exit Do
        Dim As LongInt FirstLine = Schema27Number(LocationRow, 5)
        Dim As LongInt FirstColumn = Schema27Number(LocationRow, 6)
        If FirstLine > CONSTRUCT_METRIC_POSITION_LIMIT OrElse FirstColumn >= CONSTRUCT_METRIC_POSITION_LIMIT Then
            FailureText = "named-formal reporting coordinates exceed the supported range": Exit Do
        End If
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
        With Pending(PendingCount)
            .Path = Schema27Value(FileRow, 2)
            .LineNumber = CInt(FirstLine): .ColumnNumber = CInt(FirstColumn + 1)
            .NameText = OverrideQualifiedName(ProcedureId, WorkLeft)
        End With
        If WorkLeft < 0 Then FailureText = "named-formal procedure name budget exceeded": Exit Do
        PendingCount += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) > 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    If PendingCount > 0 Then
        If PendingCount > WorkLeft \ _
           (CLngInt(FindingHashMaximumBucketCount) + PendingCount) Then
            RecordAnalysisFailure "fb-linter: named-formal finding publication budget exceeded for " + RootPath
            Exit Sub
        End If
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As String RuleId = "FBL-API-020", CategoryText = "api", MessageText
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            MessageText = "A written prototype parameter is unnamed for " + .NameText + _
                "; give the interface a meaningful parameter name or document an intentional unused/tag slot."
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, CategoryText
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_parameter_names.bi
