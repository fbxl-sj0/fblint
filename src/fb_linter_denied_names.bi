' Project: fb-linter declaration naming policy
' File: fb_linter_denied_names.bi
' Purpose: Apply configured denied names to actual named declaration kinds.
' Responsibilities: Exact/regex precedence, body-formal identity and honest sites.
' This file intentionally does NOT parse declarations, rename APIs or use Python regexes.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_DENIED_NAMES_BI
#Define FB_LINTER_DENIED_NAMES_BI

' TRE uses POSIX extended syntax. Match offset zero reproduces an initial-name
' match rather than silently turning a policy into a substring search. The
' name is canonical ASCII, case-insensitive, with a BASIC suffix normalized.
Function DeniedNamePatternMatch(ByRef NameText As String, Patterns() As OverrideIgnoredPattern, _
    ByVal Count As Integer, ByRef WorkLeft As LongInt) As Integer
    Dim As regmatch_t MatchRange
    For Index As Integer = 0 To Count - 1
        WorkLeft -= Len(NameText) + Len(Patterns(Index).SourceText) + 1
        If WorkLeft < 0 Then Return 0
        Dim As Integer Result = tre_regnexec(@Patterns(Index).Compiled, StrPtr(NameText), Len(NameText), 1, @MatchRange, 0)
        If Result = REG_OK AndAlso MatchRange.rm_so = 0 Then Return -1
        If Result <> REG_OK AndAlso Result <> REG_NOMATCH Then WorkLeft = -1: Return 0
    Next Index
    Return 0
End Function

Function DeniedNameForeignOwner(ByVal SymbolId As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt Visits
    Do While SymbolId > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse SymbolId > UBound(ContractSymbols) OrElse Visits > UBound(ContractSymbols) Then
            WorkLeft = -1: Return -1
        End If
        ' A module initializer has a compiler-created ABI alias, but its
        ' source locals are not foreign interfaces. Only a source-owned
        ' ancestor can impose the inherited naming contract reviewed here.
        If ContractSymbols(SymbolId).OriginText = "source" AndAlso PolicyForeign(SymbolId) Then Return -1
        SymbolId = ContractSymbols(SymbolId).OwnerId
    Loop
    Return 0
End Function

Function DeniedNameKind(ByVal SymbolId As LongInt, BodyParameters() As LongInt, _
    ByRef WorkLeft As LongInt) As String
    With ContractSymbols(SymbolId)
        If .OriginText <> "source" OrElse DeniedNameForeignOwner(SymbolId, WorkLeft) Then Return ""
        If BodyParameters(SymbolId) > 0 Then
            Dim As LongInt ProcedureId = ContractSymbols(BodyParameters(SymbolId)).OwnerId
            If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then WorkLeft = -1: Return ""
            If ContractSymbols(ProcedureId).OverrideId > 0 OrElse _
               DeniedNameForeignOwner(ProcedureId, WorkLeft) Then Return ""
            Return "Parameter"
        End If
        If PolicyNamedSymbol(SymbolId) = 0 Then Return ""
        Select Case .ClassId
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_VAR: Return "Variable"
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_CONST: Return "Constant"
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD: Return "Field"
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM: Return "Enum"
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT, FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS: Return "Type"
        Case CONTRACT_SYMBOL_TYPEDEF: Return "Type alias"
        Case SYMBOL_POLICY_NAMESPACE_CLASS: Return "Namespace"
        Case SYMBOL_POLICY_DEFINE_CLASS: Return "Macro"
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_PROC
            If .OverrideId = 0 Then Return "Procedure"
        End Select
    End With
    Return ""
End Function

Function DeniedNameAtLocation(ByVal LocationRow As LongInt, ByVal PendingIndex As Integer, _
    Pending() As FormalSpanFinding, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal WrittenNameOut As String Ptr = 0, ByVal AcceptedNameLimit As Integer = 0) As Integer
    If Schema27Value(LocationRow, 11) <> "mapped" Then
        FailureText = "denied-name physical coordinates are unavailable": Return 0
    End If
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As Integer FileSlot = 1
    Do While FileSlot <= FileCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "denied-name source work budget exceeded": Return 0
        If VerifiedFiles(FileSlot) = FileRow Then Exit Do
        FileSlot += 1
    Loop
    If FileSlot > FileCount Then FailureText = "denied-name source identity is unavailable": Return 0
    Dim As LongInt StartByte = Schema27Number(LocationRow, 9), EndByte = Schema27Number(LocationRow, 10)
    If StartByte < 0 OrElse EndByte <= StartByte OrElse EndByte > Len(SourceBytes(FileSlot)) Then
        FailureText = "denied-name byte range is invalid": Return 0
    End If
    WorkLeft -= EndByte - StartByte
    If WorkLeft < 0 Then FailureText = "denied-name decoding work budget exceeded": Return 0
    Dim As String NameText = Mid(SourceBytes(FileSlot), CInt(StartByte + 1), CInt(EndByte - StartByte))
    Dim As String Marker, DecodedText
    Select Case Schema27Value(FileRow, 5)
    Case "utf-16le": Marker = Chr(255, 254)
    Case "utf-16be": Marker = Chr(254, 255)
    Case "utf-32le": Marker = Chr(255, 254, 0, 0)
    Case "utf-32be": Marker = Chr(0, 0, 254, 255)
    End Select
    If Len(Marker) Then
        NameText = Marker + NameText
        If SourceUnicodeDecodeWide(NameText, DecodedText, FailureText) = 0 Then Return 0
        NameText = DecodedText
    End If
    ' Naming policies need the actual spelling for word boundaries. The optional
    ' output belongs to the caller and is published only after identity checks.
    Dim As String PhysicalName = NameText
    NameText = UCase(NameText)
    If PolicyNormalizeName(NameText, -1) = 0 Then
        FailureText = "denied-name physical spelling disagrees with compiler identity": Return 0
    End If
    ' FBC accepts at most FB_MAXNAMELEN (128) identifier characters and warns
    ' when truncating a longer token. Only consumers with an accepted native
    ' spelling may opt in; all previous callers keep their exact-match contract.
    If AcceptedNameLimit <> 0 AndAlso AcceptedNameLimit <> 128 Then
        FailureText = "unsupported accepted identifier length": Return 0
    End If
    If AcceptedNameLimit = 128 AndAlso Len(Pending(PendingIndex).NameText) = 128 AndAlso Len(NameText) > 128 Then
        NameText = Left(NameText, 128): PhysicalName = Left(PhysicalName, 128)
    End If
    If NameText <> Pending(PendingIndex).NameText Then
        FailureText = "denied-name physical spelling disagrees with compiler identity": Return 0
    End If
    Dim As LongInt LineNumber = Schema27Number(LocationRow, 5), ColumnNumber = Schema27Number(LocationRow, 6)
    If LineNumber > CONSTRUCT_METRIC_POSITION_LIMIT OrElse ColumnNumber >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "denied-name reporting coordinates exceed the supported range": Return 0
    End If
    With Pending(PendingIndex)
        .Path = Schema27Value(FileRow, 2)
        .LineNumber = CInt(LineNumber): .ColumnNumber = CInt(ColumnNumber + 1)
    End With
    If WrittenNameOut <> 0 Then *WrittenNameOut = PhysicalName
    Return -1
End Function

Function DeniedVerifySources(SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByRef FileCount As Integer, ByRef ByteCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt RowIndex = Schema27First("FILE")
    Do While RowIndex > 0
        WorkLeft -= 1
        Dim As LongInt FileBytes = Schema27Number(RowIndex, 3)
        If WorkLeft < 0 OrElse FileBytes < 0 OrElse FileBytes > FORMAL_SPAN_BYTE_LIMIT - ByteCount OrElse _
           FileCount >= FORMAL_SPAN_FILE_LIMIT Then
            FailureText = "denied-name source input budget exceeded": Return 0
        End If
        Dim As String FilePath = Schema27Value(RowIndex, 2)
        FileCount += 1
        If FixReadBytes(FilePath, SourceBytes(FileCount)) = 0 OrElse Len(SourceBytes(FileCount)) <> FileBytes Then
            FailureText = "denied-name source revision is unavailable": Return 0
        End If
        If SourceRevisionDigest(SourceBytes(FileCount)) <> Schema27Value(RowIndex, 4) Then
            FailureText = "denied-name source revision changed": Return 0
        End If
        VerifiedFiles(FileCount) = RowIndex
        ByteCount += FileBytes
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Sub RunDisallowedNameChecks(ByRef RootPath As String)
    If (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse _
       RuleIsEnabled("FBL-NAME-008", "naming") = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If Len(Options.DisallowedNames) = 0 AndAlso Len(Options.DisallowedNamePatterns) = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: denied-name policy requires complete compiler ownership for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ByteCount
    Dim As OverrideIgnoredPattern DeniedPatterns(Any), AllowedPatterns(Any)
    Dim As Integer DeniedCount, AllowedCount, PendingCount, FileCount
    Dim As String FailureText
    If OverrideCompilePatterns(Options.DisallowedNamePatterns, DeniedPatterns(), DeniedCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: denied-name configuration " + FailureText: Exit Sub
    End If
    If OverrideCompilePatterns(Options.AllowedNamePatterns, AllowedPatterns(), AllowedCount, FailureText) = 0 Then
        OverrideFreePatterns DeniedPatterns(), DeniedCount
        RecordAnalysisFailure "fb-linter: allowed-name configuration " + FailureText: Exit Sub
    End If
    Dim As LongInt BodyParameters(), ParameterVariables(), AliasLinks(), PendingSymbols()
    Dim As Integer PendingBySymbol()
    ReDim BodyParameters(0 To UBound(ContractSymbols))
    ReDim ParameterVariables(0 To UBound(ContractSymbols))
    ReDim AliasLinks(0 To Schema27Count("S"))
    ReDim PendingBySymbol(0 To UBound(ContractSymbols))
    ReDim PendingSymbols(0 To UBound(ContractSymbols))
    Dim As FormalSpanFinding Pending()
    Dim As String Messages()
    ReDim Pending(0 To UBound(ContractSymbols))
    ReDim Messages(0 To UBound(ContractSymbols))
    For ParameterIndex As LongInt = 0 To ContractParameterCount - 1
        WorkLeft -= 1
        With ContractParameters(ParameterIndex)
            If .Ordinal < 0 OrElse .VariableId < 1 Then Continue For
            BodyParameters(.VariableId) = .SymbolId
            ParameterVariables(.SymbolId) = .VariableId
        End With
    Next ParameterIndex
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then
            Dim As LongInt OriginalId = Schema27Number(RowIndex, 2), ReplacementId = Schema27Number(RowIndex, 4)
            If OriginalId < 1 OrElse OriginalId > UBound(AliasLinks) OrElse _
               ReplacementId < 1 OrElse ReplacementId > UBound(AliasLinks) Then
                WorkLeft = -1: Exit Do
            End If
            AliasLinks(OriginalId) = ReplacementId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Positive compiler identities reserve slot zero for no symbol. One queued
    ' claim belongs to one declaration identity, not each reopening or use.
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As String KindText = DeniedNameKind(SymbolId, BodyParameters(), WorkLeft), NameText
        If Len(KindText) = 0 Then Continue For
        If PolicyCanonicalName(SymbolId, NameText) = 0 Then Continue For
        If PolicyNameInList(NameText, Options.AllowedNames, WorkLeft) OrElse _
           DeniedNamePatternMatch(NameText, AllowedPatterns(), AllowedCount, WorkLeft) Then Continue For
        If PolicyNameInList(NameText, Options.DisallowedNames, WorkLeft) = 0 AndAlso _
           DeniedNamePatternMatch(NameText, DeniedPatterns(), DeniedCount, WorkLeft) = 0 Then Continue For
        PendingBySymbol(SymbolId) = PendingCount + 1
        PendingSymbols(PendingCount) = SymbolId
        Pending(PendingCount).NameText = NameText
        Messages(PendingCount) = KindText + " '" + NameText + _
            "' uses a configured disallowed name or pattern; choose a descriptive name."
        PendingCount += 1
    Next SymbolId
    OverrideFreePatterns DeniedPatterns(), DeniedCount
    OverrideFreePatterns AllowedPatterns(), AllowedCount
    If WorkLeft < 0 Then FailureText = "denied-name configuration/ownership work budget exceeded"
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    If PendingCount > 0 AndAlso Len(FailureText) = 0 Then _
        DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    ' Only a parser-owned parameter-definition occurrence identifies a body
    ' name. A prototype, interned callback or renamed prototype is not one.
    RowIndex = Schema27First("DCL")
    Do While RowIndex > 0 AndAlso PendingCount > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "denied-name declaration work budget exceeded": Exit Do
        If Schema27Value(RowIndex, 3) = "parameter-definition" Then
            Dim As LongInt ParameterId = NamedFormalCanonicalId(Schema27Number(RowIndex, 2), AliasLinks(), WorkLeft)
            If ParameterId < 1 OrElse ParameterId > UBound(ParameterVariables) Then
                FailureText = "denied-name formal identity is unavailable": Exit Do
            End If
            Dim As LongInt SymbolId = ParameterVariables(ParameterId)
            If SymbolId > 0 AndAlso PendingBySymbol(SymbolId) > 0 Then
                Dim As Integer Slot = PendingBySymbol(SymbolId) - 1
                Dim As String WrittenName = UCase(Schema27Value(RowIndex, 4))
                If PolicyNormalizeName(WrittenName, -1) AndAlso WrittenName = Pending(Slot).NameText Then
                    Dim As LongInt LocationRow = Schema27Find("LOC", "declaration", Schema27Value(RowIndex, 1), "range")
                    If LocationRow > 0 Then
                        If DeniedNameAtLocation(LocationRow, Slot, Pending(), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' A physical declaration is preferred over a reference. Generated and
    ' implicit bindings can still use their first actual physical identifier.
    For DeclarationPass As Integer = 1 To 0 Step -1
        Dim As LongInt BindingOrdinal
        RowIndex = Schema27First("B")
        Do While RowIndex > 0 AndAlso PendingCount > 0 AndAlso Len(FailureText) = 0
            WorkLeft -= 1: BindingOrdinal += 1
            If WorkLeft < 0 Then FailureText = "denied-name binding work budget exceeded": Exit Do
            Dim As LongInt SymbolId = NamedFormalCanonicalId(Schema27Number(RowIndex, 1), AliasLinks(), WorkLeft)
            If SymbolId < 1 OrElse SymbolId > UBound(PendingBySymbol) Then
                FailureText = "denied-name binding identity is unavailable": Exit Do
            End If
            Dim As Integer Slot = PendingBySymbol(SymbolId) - 1
            If Slot >= 0 AndAlso Len(Pending(Slot).Path) = 0 AndAlso _
               (Schema27Value(RowIndex, 2) = "declaration") = (DeclarationPass <> 0) AndAlso _
               Schema27Find("MR", "binding", LTrim(Str(BindingOrdinal)), "name") = 0 Then
                Dim As LongInt LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
                If DeniedNameAtLocation(LocationRow, Slot, Pending(), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    Next DeclarationPass
    If PendingCount > 0 AndAlso Len(FailureText) = 0 Then
        ' Legacy honest fallback anchors can walk owner chains. Reserve their
        ' worst-case traversal and finding deduplication before publishing.
        If PendingCount > WorkLeft \ (CLngInt(UBound(ContractSymbols)) + _
           FindingHashMaximumBucketCount + PendingCount + 1) Then _
            FailureText = "denied-name finding publication budget exceeded"
    End If
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0: ContractSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ContractSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ContractSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If Len(.Path) Then
                ConstantReportAt .Path, .LineNumber, .ColumnNumber, "FBL-NAME-008", Messages(Slot), "naming"
            Else
                PolicyReportSymbol RootPath, PendingSymbols(Slot), "FBL-NAME-008", Messages(Slot), WorkLeft
            End If
        End With
    Next Slot
    ContractSourceSuppressionCount = 0
    Erase ContractSuppressionSources: Erase ContractSourceSuppressions
End Sub

#EndIf
' end of fb_linter_denied_names.bi
