' Project: fb-linter
' File: fb_linter_contract_rules.bi
' Purpose: Check declarations and inherited APIs using compiler-defined slots.
' Responsibilities: Virtual defaults, ancestry and legacy physical-site helpers.
' This file intentionally does NOT resolve overloads or automatically alter APIs.
'
' Physical bindings identify written names, including names from included
' prototypes that are no longer present in the final compiler symbol snapshot.
' F/G/U relationships supply identity and inheritance; spelling never supplies
' an override relationship. Source-cache strings remain owned by the main cache.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_CONTRACT_RULES_BI
#Define FB_LINTER_CONTRACT_RULES_BI

#Include Once "fb_linter_semantic_producer.bi"

' FBC 1.20.4 ast.bi: scalar defaults are wrapped in TYPEINI/TYPEINI_ASSIGN.
Const CONTRACT_NODE_TYPEINI As LongInt = 36
Const CONTRACT_NODE_TYPEINI_ASSIGN As LongInt = 38
' FBC's NAKED procedure has an explicit ABI contract, not an ordinary body.
Const CONTRACT_PROC_ATTRIB_NAKED As LongInt = &H00000080

Type ContractSourceSuppression
    CacheIndex As LongInt
    LineNumber As LongInt
    RuleText As String
End Type

' Run-local caches are shared only between helpers in this file. They are
' erased before and after each root-module check; analysis is single-threaded.
Dim Shared ContractSuppressionSources() As Integer
Dim Shared ContractSourceSuppressions() As ContractSourceSuppression
Dim Shared As LongInt ContractSourceSuppressionCount

' -------------------------------------------------------------------------
' Physical declaration names and source-local reporting
' -------------------------------------------------------------------------

Function ContractDeclarationName(ByVal DeclarationIndex As LongInt, _
    ByRef NameOut As String) As Integer

    Dim As LongInt CacheIndex
    Dim As LongInt I
    Dim As String SourceLine
    Dim As String Ch

    NameOut = ""
    If DeclarationIndex < 0 OrElse DeclarationIndex >= ContractDeclarationCount Then Return 0
    With ContractDeclarations(DeclarationIndex)
        CacheIndex = SourceCacheLoad(.SourcePath) - 1
        If CacheIndex < 0 Then Return 0
        If SourceCacheFiles(CacheIndex).HasWideEncoding <> 0 OrElse _
           .LineNumber < 1 OrElse .LineNumber > SourceCacheFiles(CacheIndex).LineCount Then Return 0
        SourceLine = SourceCacheLines(SourceCacheFiles(CacheIndex).FirstLineIndex + .LineNumber - 1)
        If .StartColumn < 0 OrElse .EndColumn <= .StartColumn OrElse _
           .EndColumn > Len(SourceLine) Then Return 0
        ' The cache is byte-oriented, while B columns count UTF-16 units.
        ' A non-ASCII prefix needs a coordinate decoder, not a guessed offset.
        For I = 1 To .EndColumn
            If Asc(SourceLine, I) >= 128 Then Return 0
        Next I
        NameOut = UCase(Mid(SourceLine, .StartColumn + 1, .EndColumn - .StartColumn))
    End With
    If Len(NameOut) = 0 OrElse ParserIsIdentStart(Left(NameOut, 1)) = 0 Then Return 0
    Ch = Right(NameOut, 1)
    If InStr("%&!#$", Ch) > 0 Then NameOut = Left(NameOut, Len(NameOut) - 1)
    For I = 1 To Len(NameOut)
        If ParserIsIdentChar(Mid(NameOut, I, 1)) = 0 Then Return 0
    Next I
    Return -1
End Function

Function ContractFirstDeclaration(ByVal SymbolId As LongInt, _
    ByRef NameOut As String) As LongInt

    Dim As LongInt DeclarationIndex
    Dim As LongInt FirstIndex = -1
    Dim As LongInt VisitedCount
    Dim As String CandidateName

    NameOut = ""
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return -1
    DeclarationIndex = ContractSymbols(SymbolId).FirstDeclaration - 1
    Do While DeclarationIndex >= 0
        If DeclarationIndex >= ContractDeclarationCount Then Return -1
        VisitedCount += 1
        If VisitedCount > ContractDeclarationCount Then Return -1
        If ContractDeclarationName(DeclarationIndex, CandidateName) <> 0 Then
            FirstIndex = DeclarationIndex
            NameOut = CandidateName
        End If
        DeclarationIndex = ContractDeclarations(DeclarationIndex).NextDeclaration - 1
    Loop
    Return FirstIndex
End Function

Function ContractNamesAgree(ByRef FirstName As String, ByRef SecondName As String) As Integer
    Dim As String ShortName = UCase(FirstName)
    Dim As String LongName = UCase(SecondName)
    If Len(ShortName) = 0 OrElse Len(LongName) = 0 Then Return -1
    If Len(ShortName) > Len(LongName) Then Swap ShortName, LongName
    ' Like the upstream check's default policy, allow an implementation to
    ' add an input/output prefix or suffix without declaring an API mismatch.
    Return (Left(LongName, Len(ShortName)) = ShortName OrElse _
        Right(LongName, Len(ShortName)) = ShortName)
End Function

Function ContractNameIsKeyword(ByRef NameText As String) As Integer
    Dim As LongInt SymbolId
    For SymbolId = 1 To UBound(ContractSymbols)
        ' Schema 20 T class names retain the compiler's actual keyword table.
        If ContractSymbols(SymbolId).ClassId = 6 AndAlso _
           ContractSymbols(SymbolId).NameText = NameText Then Return -1
    Next SymbolId
    Return 0
End Function

Function ContractIncludedSuppressed(ByRef SourcePath As String, _
    ByVal LineNumber As LongInt, ByRef RuleId As String) As Integer

    Dim As LongInt CacheIndex = SourceCacheLoad(SourcePath) - 1
    Dim As LongInt I
    Dim As LongInt TargetLine
    Dim As LongInt SourceLineCount
    Dim As Integer UseDecodedLines
    Dim As Integer BlockDepth
    Dim As Integer HasReason
    Dim As String SourceLine
    Dim As String CommentText
    Dim As String CodeText
    Dim As String CommandText
    Dim As String RulesText

    If Options.HonorSuppressions = 0 OrElse CacheIndex < 0 Then Return 0
    If CacheIndex > UBound(ContractSuppressionSources) Then
        ReDim Preserve ContractSuppressionSources(0 To CacheIndex) As Integer
    End If
    If ContractSuppressionSources(CacheIndex) = 0 Then
        SourceLineCount = SourceCacheFiles(CacheIndex).LineCount
        UseDecodedLines = (SourceCacheFiles(CacheIndex).HasWideEncoding AndAlso _
            SourceCacheFiles(CacheIndex).UnicodeLineCount > 0 AndAlso _
            Len(SourceCacheFiles(CacheIndex).UnicodeError) = 0)
        If UseDecodedLines Then SourceLineCount = SourceCacheFiles(CacheIndex).UnicodeLineCount
        For I = 1 To SourceLineCount
            ' Wide input's raw bytes are not source tokens. The decoded view
            ' keeps physical line numbers while preserving comment syntax.
            If UseDecodedLines Then
                SourceLine = SourceCacheUnicodeLines(SourceCacheFiles(CacheIndex).FirstUnicodeLineIndex + I - 1)
            Else
                SourceLine = SourceCacheLines(SourceCacheFiles(CacheIndex).FirstLineIndex + I - 1)
            End If
            CommentText = SuppressionCommentText(SourceLine, BlockDepth)
            CodeText = StripBlockCommentsWithState(SourceLine, BlockDepth)
            If Len(CommentText) = 0 Then Continue For
            If ExtractLintSuppression(CommentText, CommandText, RulesText, HasReason) = 0 Then Continue For
            TargetLine = 0
            Select Case CommandText
            Case "DISABLE-LINE", "IGNORE-LINE", "ALLOW-LINE", "NOQA"
                TargetLine = I
            Case "DISABLE-NEXT-LINE", "IGNORE-NEXT-LINE", "ALLOW-NEXT-LINE"
                TargetLine = I + 1
            End Select
            If TargetLine = 0 Then Continue For
            If ContractSourceSuppressionCount > UBound(ContractSourceSuppressions) Then
                ' Other rule families release this shared cache when done.
                ' An erased array has UBOUND -1 and needs an initial capacity.
                Dim As LongInt NewCapacity = INITIAL_ARRAY_CAPACITY
                If UBound(ContractSourceSuppressions) >= 0 Then _
                    NewCapacity = (UBound(ContractSourceSuppressions) + 1) * 2
                If NewCapacity <= ContractSourceSuppressionCount Then _
                    NewCapacity = ContractSourceSuppressionCount + 1
                ReDim Preserve ContractSourceSuppressions(0 To NewCapacity - 1) As ContractSourceSuppression
            End If
            With ContractSourceSuppressions(ContractSourceSuppressionCount)
                .CacheIndex = CacheIndex
                .LineNumber = TargetLine
                .RuleText = RulesText
            End With
            ContractSourceSuppressionCount += 1
        Next I
        ContractSuppressionSources(CacheIndex) = -1
    End If
    For I = 0 To ContractSourceSuppressionCount - 1
        With ContractSourceSuppressions(I)
            If .CacheIndex = CacheIndex AndAlso .LineNumber = LineNumber Then
                If SuppressionRulesMatch(.RuleText, RuleId) Then Return -1
            End If
        End With
    Next I
    Return 0
End Function

Sub ContractReportAt(ByRef RootPath As String, ByRef SourcePath As String, _
    ByVal LineNumber As LongInt, ByVal StartColumn As LongInt, _
    ByRef RuleId As String, ByRef Category As String, ByRef MessageText As String)

    Dim As LongInt I
    Dim As String ReportPath
    Dim As String ReportKey
    ReportPath = SourcePath
    ReportKey = ComparablePath(ReportPath)
    If ReportKey = ComparablePath(RootPath) Then
        ReportPath = RootPath
        ' The ordinary root scan has already registered its line directives.
        ' Mark a real match used before the decoded cache hides the finding,
        ' otherwise --report-unused-suppressions contradicts this result.
        If FindingIsSuppressed(ReportPath, LineNumber, RuleId) Then Exit Sub
    End If
    ' Semantic coordinates refer to decoded source lines, including a wide
    ' encoded root. The later source-only root pass uses raw lines and cannot
    ' reliably apply those comments, so use the decoded cache for both paths.
    If ContractIncludedSuppressed(ReportPath, LineNumber, RuleId) Then Exit Sub
    ' An included declaration may occur in several independently compiled
    ' roots. Keep distinct contract messages, but not identical duplicates.
    For I = 0 To FindingCount - 1
        If Findings(I).RuleId = RuleId AndAlso Findings(I).Line = LineNumber AndAlso _
           Findings(I).Column = StartColumn + 1 AndAlso Findings(I).Message = MessageText Then
            If ComparablePath(Findings(I).Path) = ReportKey Then Exit Sub
        End If
    Next I
    AddFinding ReportPath, LineNumber, StartColumn + 1, RuleId, _
        SEVERITY_WARNING, Category, MessageText
End Sub

Sub ContractReport(ByRef RootPath As String, ByVal DeclarationIndex As LongInt, _
    ByRef RuleId As String, ByRef Category As String, ByRef MessageText As String)

    If DeclarationIndex < 0 OrElse DeclarationIndex >= ContractDeclarationCount Then Exit Sub
    With ContractDeclarations(DeclarationIndex)
        ContractReportAt RootPath, .SourcePath, .LineNumber, .StartColumn, RuleId, Category, MessageText
    End With
End Sub

' -------------------------------------------------------------------------
' Defaults and exact compiler-defined inheritance
' -------------------------------------------------------------------------

Function ContractDefaultConstant(ByVal ParameterId As LongInt, _
    ByRef ValueKey As String) As Integer

    Dim As LongInt NodeId
    Dim As LongInt ConstantCount
    Dim As Integer PendingCount
    Dim As Integer VisitedCount
    Dim As LongInt Pending(0 To FBLINT_MAX_SEMANTIC_PROCEDURE_HEADER_LINES - 1)

    ValueKey = ""
    If ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) Then Return 0
    NodeId = ContractSymbols(ParameterId).DefaultNodeId
    If NodeId < 1 Then Return 0
    Pending(0) = NodeId
    PendingCount = 1
    Do While PendingCount > 0
        PendingCount -= 1
        NodeId = Pending(PendingCount)
        If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
        VisitedCount += 1
        If VisitedCount > FBLINT_MAX_SEMANTIC_PROCEDURE_HEADER_LINES Then Return 0
        With ContractNodes(NodeId)
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_CONST
                If .DataTypeId <> ContractSymbols(ParameterId).DataTypeId OrElse _
                   Len(.ConstantKey) = 0 OrElse .LeftId <> 0 OrElse .RightId <> 0 Then Return 0
                ConstantCount += 1
                If ConstantCount > 1 Then Return 0
                ValueKey = .ConstantKey
            Case CONTRACT_NODE_TYPEINI, CONTRACT_NODE_TYPEINI_ASSIGN
                If .LeftId > 0 Then
                    If PendingCount >= UBound(Pending) Then Return 0
                    Pending(PendingCount) = .LeftId
                    PendingCount += 1
                End If
                If .RightId > 0 Then
                    If PendingCount >= UBound(Pending) Then Return 0
                    Pending(PendingCount) = .RightId
                    PendingCount += 1
                End If
            Case Else
                ' A call, address or reference is not a known unequal value.
                Return 0
            End Select
        End With
    Loop
    Return (ConstantCount = 1)
End Function

Sub ContractCheckVirtualParameter(ByRef RootPath As String, ByVal ProcedureId As LongInt, _
    ByVal ParameterIndex As LongInt, ByVal CheckDefaultChanges As Integer)

    Dim As LongInt ParameterId = ContractParameters(ParameterIndex).SymbolId
    Dim As LongInt DeclarationIndex
    Dim As LongInt BaseProcedureId = ContractSymbols(ProcedureId).OverrideId
    Dim As LongInt BaseIndex
    Dim As LongInt BaseParameterId
    Dim As String ParameterName
    Dim As String BaseKey
    Dim As String DerivedKey
    Dim As String MessageText

    DeclarationIndex = ContractFirstDeclaration(ParameterId, ParameterName)
    If DeclarationIndex < 0 Then
        ' Unnamed prototypes still have compiler-defined slots. Report the
        ' owning declaration when there is no editable parameter-name binding.
        DeclarationIndex = ContractFirstDeclaration(ProcedureId, ParameterName)
    End If
    If DeclarationIndex < 0 Then Exit Sub
    ' Written virtual defaults are published by the original-default consumer.
    ' The merged optional slot below still owns inherited contract comparisons.
    If BaseProcedureId < 1 OrElse BaseProcedureId > UBound(ContractSymbols) Then Exit Sub
    If ContractSymbols(ProcedureId).VirtualSlot <= 0 OrElse _
       ContractSymbols(ProcedureId).VirtualSlot <> ContractSymbols(BaseProcedureId).VirtualSlot OrElse _
       ContractSymbols(ProcedureId).ExplicitCount <> ContractSymbols(BaseProcedureId).ExplicitCount Then Exit Sub
    BaseIndex = ContractParameterAt(BaseProcedureId, ContractParameters(ParameterIndex).Ordinal)
    If BaseIndex < 0 Then Exit Sub
    BaseParameterId = ContractParameters(BaseIndex).SymbolId
    If CheckDefaultChanges Then
        MessageText = ""
        If ContractParameters(ParameterIndex).OptionalFlag <> ContractParameters(BaseIndex).OptionalFlag Then
            MessageText = "Override changes whether this inherited parameter is optional; calls through base and derived static types have different defaults."
        ElseIf ContractParameters(ParameterIndex).OptionalFlag Then
            If ContractDefaultConstant(ParameterId, DerivedKey) AndAlso _
               ContractDefaultConstant(BaseParameterId, BaseKey) Then
                If DerivedKey <> BaseKey Then
                    MessageText = "Override changes the compiler-folded inherited default (" + _
                        BaseKey + " to " + DerivedKey + "); omitted arguments depend on the caller's static type."
                End If
            End If
        End If
        If Len(MessageText) > 0 Then
            ContractReport RootPath, DeclarationIndex, "FBL-API-014", "api", MessageText
        End If
    End If
End Sub

Sub ContractCheckInheritedField(ByRef RootPath As String, ByVal FieldId As LongInt)
    Dim As LongInt OwnerId = ContractSymbols(FieldId).OwnerId
    Dim As LongInt BaseTypeId
    Dim As LongInt BaseFieldId
    Dim As LongInt BaseDepth
    Dim As LongInt FieldCount
    Dim As LongInt DeclarationIndex
    Dim As String FieldName
    Dim As String MessageText

    If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Exit Sub
    DeclarationIndex = ContractFirstDeclaration(FieldId, FieldName)
    If DeclarationIndex < 0 OrElse FieldName <> ContractSymbols(FieldId).NameText Then Exit Sub
    BaseTypeId = ContractSymbols(OwnerId).BaseTypeId
    Do While BaseTypeId > 0
        If BaseTypeId > UBound(ContractSymbols) Then Exit Sub
        BaseDepth += 1
        If BaseDepth > UBound(ContractSymbols) Then Exit Sub
        BaseFieldId = ContractSymbols(BaseTypeId).FirstField
        FieldCount = 0
        Do While BaseFieldId > 0
            If BaseFieldId > UBound(ContractSymbols) Then Exit Sub
            FieldCount += 1
            If FieldCount > UBound(ContractSymbols) Then Exit Sub
            If ContractSymbols(BaseFieldId).NameText = FieldName Then
                ' A private nearest member is not an accessible inherited API.
                If ContractSymbols(BaseFieldId).VisibilityText = "private" OrElse _
                   ContractSymbols(BaseFieldId).OriginText <> "source" Then Exit Sub
                MessageText = "Field " + FieldName + " hides an accessible field in base type " + _
                    ContractSymbols(BaseTypeId).NameText + "; the derived object contains separate storage for both fields."
                ContractReport RootPath, DeclarationIndex, "FBL-DECL-027", "decl", MessageText
                Exit Sub
            End If
            BaseFieldId = ContractSymbols(BaseFieldId).NextField
        Loop
        BaseTypeId = ContractSymbols(BaseTypeId).BaseTypeId
    Loop
End Sub

' -------------------------------------------------------------------------
' Member visibility, encapsulation and exact receiver use
' -------------------------------------------------------------------------

' -------------------------------------------------------------------------
' Compiler-resolved ancestor policy
' -------------------------------------------------------------------------

#Include Once "fb_linter_ancestor_rules.bi"

' -------------------------------------------------------------------------
' Root-module checks
' -------------------------------------------------------------------------

#Include Once "fb_linter_method_rules.bi"
#Include Once "fb_linter_property_rules.bi"
#Include Once "fb_linter_override_marker.bi"
#Include Once "fb_linter_public_method_budget.bi"
#Include Once "fb_linter_instance_field_budget.bi"

Sub RunContractRuleChecks(ByRef FilePath As String)
    Dim As LongInt SymbolId
    Dim As LongInt Ordinal
    Dim As LongInt ParameterIndex
    Dim As Integer DeepChecks = (Options.Profile = "strict" OrElse SelectedRuleCount > 0)
    Dim As Integer PolicyChecks = (Options.Profile = "style" OrElse SelectedRuleCount > 0)
    Dim As Integer CheckDefaults = DeepChecks AndAlso RuleIsEnabled("FBL-API-014", "api")
    Dim As Integer CheckFields = DeepChecks AndAlso RuleIsEnabled("FBL-DECL-027", "decl")
    Dim As Integer CheckAncestors = PolicyChecks AndAlso RuleIsEnabled("FBL-DESIGN-006", "design")
    Dim As Integer CheckMethods = DeepChecks AndAlso RuleIsEnabled("FBL-METH-003", "method")

    ContractSourceSuppressionCount = 0
    ReDim ContractSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1) As Integer
    ReDim ContractSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1) As ContractSourceSuppression
    RunPublicMethodBudgetChecks FilePath
    RunCanonicalInstanceFieldBudgetChecks FilePath
    RunPropertyPolicyChecks FilePath
    RunOverrideMarkerChecks FilePath

    If SemanticContractRulesEnabled() = 0 OrElse ContractFactsComplete = 0 OrElse _
       FblintSemanticAuthoritative = 0 OrElse FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticSchemaHasMetadata(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 Then Exit Sub
    If CheckAncestors Then ContractCheckAncestorDepth FilePath
    If CheckMethods Then MethodCheckShadowing FilePath
    For SymbolId = 1 To UBound(ContractSymbols)
        With ContractSymbols(SymbolId)
            If .OriginText <> "source" Then Continue For
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
                If .ProcedureKind = "procedure-pointer" Then Continue For
                For Ordinal = 0 To .ExplicitCount - 1
                    ParameterIndex = ContractParameterAt(SymbolId, Ordinal)
                    If ParameterIndex < 0 Then Continue For
                    If CheckDefaults Then
                        ContractCheckVirtualParameter FilePath, SymbolId, ParameterIndex, _
                            CheckDefaults
                    End If
                Next Ordinal
            ElseIf .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then
                If CheckFields Then ContractCheckInheritedField FilePath, SymbolId
            End If
        End With
    Next SymbolId
    ContractSourceSuppressionCount = 0
    Erase ContractSuppressionSources
    Erase ContractSourceSuppressions
End Sub

#EndIf
' end of fb_linter_contract_rules.bi
