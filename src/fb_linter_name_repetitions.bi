' Project: fb-linter namespace naming policies
' File: fb_linter_name_repetitions.bi
' Purpose: Review public direct items repeating their containing namespace.
' Responsibilities: Actual ownership, physical words and configurable exceptions.
' This file intentionally does NOT infer scopes, rename APIs or review fields.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NAME_REPETITIONS_BI
#Define FB_LINTER_NAME_REPETITIONS_BI

Type NameRepetitionDeclaration
    WrittenName As String
    Site As FormalSpanFinding
    State As Integer
End Type

' Convert snake spelling only. Existing capitals carry word-boundary evidence
' and must not be discarded merely because BASIC lookup is case-insensitive.
Function NameRepetitionCamel(ByRef WrittenName As String) As String
    For Position As Integer = 1 To Len(WrittenName)
        Dim As Integer Code = Asc(WrittenName, Position)
        If Code >= Asc("A") AndAlso Code <= Asc("Z") Then Return WrittenName
    Next Position
    Dim As String ResultText
    Dim As Integer Capitalize = -1
    For Position As Integer = 1 To Len(WrittenName)
        Dim As String LetterText = Mid(WrittenName, Position, 1)
        If LetterText = "_" Then Capitalize = -1: Continue For
        If Capitalize Then LetterText = UCase(LetterText)
        ResultText += LetterText: Capitalize = 0
    Next Position
    Return ResultText
End Function

Function NameRepetitionAllowedPrefix(ByRef PrefixText As String, ByRef WorkLeft As LongInt) As Integer
    Dim As Integer First = 1, Last
    Do While First <= Len(Options.AllowedNamePrefixes)
        Last = InStr(First, Options.AllowedNamePrefixes, ";")
        If Last = 0 Then Last = Len(Options.AllowedNamePrefixes) + 1
        Dim As String ItemText = Trim(Mid(Options.AllowedNamePrefixes, First, Last - First))
        WorkLeft -= Len(ItemText) + Len(PrefixText) + 1
        If WorkLeft < 0 Then Return 0
        If Len(ItemText) AndAlso UCase(NameRepetitionCamel(ItemText)) = UCase(PrefixText) Then Return -1
        First = Last + 1
    Loop
    Return 0
End Function

Function NamespaceItemCandidate(ByVal SymbolId As LongInt) As Integer
    With ContractSymbols(SymbolId)
        If .OriginText <> "source" OrElse .VisibilityText <> "public" OrElse Len(.NameText) = 0 Then Return 0
        Dim As LongInt OwnerId = .OwnerId
        If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Return 0
        With ContractSymbols(OwnerId)
            If .ClassId <> SYMBOL_POLICY_NAMESPACE_CLASS OrElse .OriginText <> "source" OrElse _
               .VisibilityText <> "public" OrElse Len(.NameText) = 0 Then Return 0
        End With
        If PolicyForeign(SymbolId) Then Return 0
        Select Case .ClassId
        Case SYMBOL_POLICY_NAMESPACE_CLASS, FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM, _
             FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT, FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS, CONTRACT_SYMBOL_TYPEDEF
            Return -1
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_VAR
            Return ((.Attributes And SYMBOL_POLICY_NON_BINDING_ATTRIBUTES) = 0)
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_CONST
            ' Unscoped enum members may be imported into the namespace table;
            ' their accepted enum subtype still identifies the real group.
            If .SubTypeId > 0 AndAlso .SubTypeId <= UBound(ContractSymbols) Then
                If ContractSymbols(.SubTypeId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM Then Return 0
            End If
            Return -1
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_PROC
            Return (.ProcedureKind = "sub" OrElse .ProcedureKind = "function")
        End Select
    End With
    Return 0
End Function

Function NamespaceItemRepetition(ByRef ItemName As String, ByRef NamespaceName As String, _
    ByRef WorkLeft As LongInt) As String
    Dim As String ItemCamel = NameRepetitionCamel(ItemName)
    Dim As String OwnerCamel = NameRepetitionCamel(NamespaceName)
    WorkLeft -= Len(ItemCamel) + Len(OwnerCamel) + 1
    If WorkLeft < 0 OrElse Len(OwnerCamel) = 0 Then Return ""
    If UCase(ItemCamel) = UCase(OwnerCamel) Then
        If Options.AllowExactNameRepetitions = 0 Then Return "same name"
        Return ""
    End If
    If Len(ItemCamel) <= Len(OwnerCamel) Then Return ""
    If UCase(Left(ItemCamel, Len(OwnerCamel))) = UCase(OwnerCamel) Then
        Dim As Integer Code = Asc(ItemCamel, Len(OwnerCamel) + 1)
        If Code = Asc("_") OrElse (Code >= Asc("A") AndAlso Code <= Asc("Z")) OrElse _
           (Code >= Asc("0") AndAlso Code <= Asc("9")) Then Return "prefix"
    ElseIf UCase(Right(ItemCamel, Len(OwnerCamel))) = UCase(OwnerCamel) Then
        Dim As String PrefixText = Left(ItemCamel, Len(ItemCamel) - Len(OwnerCamel))
        If NameRepetitionAllowedPrefix(PrefixText, WorkLeft) = 0 Then Return "suffix"
    End If
    Return ""
End Function

' -------------------------------------------------------------------------
' Complete declaration evidence before publication
' -------------------------------------------------------------------------

Sub RunNamespaceItemNameChecks(ByRef RootPath As String)
    If SemanticNameRepetitionRulesEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: namespace item names require complete compiler ownership for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = DENIED_API_WORK_LIMIT, RowIndex, SymbolId, CandidateCount
    Dim As String FailureText
    For SymbolId = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If NamespaceItemCandidate(SymbolId) Then CandidateCount += 1
    Next SymbolId
    If CandidateCount = 0 Then Exit Sub
    Dim As NameRepetitionDeclaration Names()
    Dim As LongInt Aliases()
    ReDim Names(0 To UBound(ContractSymbols)): ReDim Aliases(0 To UBound(ContractSymbols))
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "namespace identity work budget exceeded": Exit Do
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then _
            Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As FormalSpanFinding OneSite(0 To 0)
    Dim As LongInt BindingOrdinal
    RowIndex = Schema27First("B")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: BindingOrdinal += 1
        If WorkLeft < 0 Then FailureText = "namespace declaration work budget exceeded": Exit Do
        If Schema27Value(RowIndex, 2) <> "declaration" Then
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        End If
        SymbolId = DeniedApiCanonical(Schema27Number(RowIndex, 1), Aliases(), WorkLeft)
        If SymbolId = 0 Then FailureText = "namespace declaration identity is unavailable": Exit Do
        If NamespaceItemCandidate(SymbolId) = 0 AndAlso _
           ContractSymbols(SymbolId).ClassId <> SYMBOL_POLICY_NAMESPACE_CLASS Then
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        End If
        If Schema27Find("MR", "binding", LTrim(Str(BindingOrdinal)), "name") > 0 Then
            If Names(SymbolId).State = 0 Then Names(SymbolId).State = 1
        ElseIf Names(SymbolId).State <> 2 Then
            Dim As LongInt LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
            OneSite(0).NameText = ContractSymbols(SymbolId).NameText
            If PolicyNormalizeName(OneSite(0).NameText, -1) = 0 Then
                FailureText = "namespace declaration name is unsupported": Exit Do
            End If
            If DeniedNameAtLocation(LocationRow, 0, OneSite(), SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText, @Names(SymbolId).WrittenName) = 0 Then Exit Do
            If PolicyNormalizeName(Names(SymbolId).WrittenName, -1) = 0 Then
                FailureText = "namespace physical spelling is unsupported": Exit Do
            End If
            Names(SymbolId).Site = OneSite(0): Names(SymbolId).State = 2
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "namespace generated-name budget exceeded": Exit Do
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 12) = "declaration-" Then
            SymbolId = DeniedApiCanonical(Schema27Number(RowIndex, 2), Aliases(), WorkLeft)
            If SymbolId = 0 Then FailureText = "namespace generated identity is unavailable": Exit Do
            If Names(SymbolId).State = 0 Then Names(SymbolId).State = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As FormalSpanFinding Pending()
    Dim As String Messages()
    Dim As Integer PendingCount
    ReDim Pending(0 To 31): ReDim Messages(0 To 31)
    For SymbolId = 1 To UBound(ContractSymbols)
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "namespace item work budget exceeded": Exit For
        If NamespaceItemCandidate(SymbolId) = 0 Then Continue For
        If DeniedNameForeignOwner(SymbolId, WorkLeft) Then
            If WorkLeft < 0 Then FailureText = "namespace ancestry is cyclic or unavailable"
            Continue For
        End If
        Dim As LongInt OwnerId = ContractSymbols(SymbolId).OwnerId
        If Names(SymbolId).State = 1 OrElse Names(OwnerId).State = 1 Then Continue For
        If Names(SymbolId).State <> 2 OrElse Names(OwnerId).State <> 2 Then
            FailureText = "namespace item lacks physical declaration evidence": Exit For
        End If
        Dim As String RepeatKind = NamespaceItemRepetition(Names(SymbolId).WrittenName, Names(OwnerId).WrittenName, WorkLeft)
        If Len(RepeatKind) = 0 Then Continue For
        Dim As String QualifiedName
        If AncestorQualifiedName(OwnerId, QualifiedName, WorkLeft) = 0 Then
            FailureText = "namespace item ownership is cyclic or unsupported": Exit For
        End If
        QualifiedName += "." + ContractSymbols(SymbolId).NameText
        If PendingCount > UBound(Pending) Then
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2): ReDim Preserve Messages(0 To UBound(Pending))
        End If
        Pending(PendingCount) = Names(SymbolId).Site
        Messages(PendingCount) = "Public item '" + QualifiedName + "' repeats its containing namespace as " + _
            RepeatKind + "; review whether the qualified path already supplies that context."
        PendingCount += 1
    Next SymbolId
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "namespace prefix work budget exceeded"
    If PendingCount > 0 AndAlso Len(FailureText) = 0 Then
        If PendingCount > WorkLeft \ _
           (CLngInt(FindingHashMaximumBucketCount) + PendingCount) Then _
            FailureText = "namespace item publication budget exceeded"
    End If
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-NAME-010", Messages(Slot), "naming"
    Next Slot
End Sub

#EndIf
' end of fb_linter_name_repetitions.bi
