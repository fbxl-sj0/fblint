' Project: fb-linter procedure interface policy
' File: fb_linter_variadic_policy.bi
' Purpose: Review defined untyped variadic interfaces without guessing linkage.
' Responsibilities: Actual bodies, compiler slots and fresh source anchors.
' This file intentionally does NOT rewrite signatures or inspect argument memory.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_VARIADIC_POLICY_BI
#Define FB_LINTER_VARIADIC_POLICY_BI

Function VariadicDefinitionMarker(ByVal SymbolId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt Slot = ContractSymbols(SymbolId).FirstParameter - 1, Visits
    Dim As Integer HasMarker
    Do While Slot >= 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse Slot >= ContractParameterCount OrElse Visits > ContractParameterCount Then
            FailureText = "variadic parameter ownership is missing or cyclic": Return 0
        End If
        With ContractParameters(Slot)
            If .ModeText = "vararg" Then
                If .Ordinal <> ContractSymbols(SymbolId).ExplicitCount - 1 Then
                    FailureText = "variadic marker is not the final compiler slot": Return 0
                End If
                HasMarker = -1
            End If
            Slot = .NextParameter - 1
        End With
    Loop
    Return HasMarker
End Function

' The declaration range is an honest header anchor, not a claim that the
' keyword or generated procedure name is editable. Macro declarations use
' their actual invocation ancestry instead of fabricated name coordinates.
Function VariadicDefinitionSite(ByVal DefinitionRow As LongInt, ByVal SymbolOrigin As LongInt, ByVal PendingIndex As Integer, _
    Pending() As FormalSpanFinding, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String IdentityText = Schema27Value(DefinitionRow, 1)
    Dim As LongInt LocationRow = Schema27Find("LOC", "declaration", IdentityText, "range")
    If Schema27Value(LocationRow, 11) = "mapped" Then
        Dim As String CoordinateText
        For FieldIndex As Integer = 4 To 11
            If FieldIndex > 4 Then CoordinateText += Chr(9)
            CoordinateText += Schema27Value(LocationRow, FieldIndex)
        Next FieldIndex
        Return DeniedApiConstructionSite(CoordinateText, Pending(PendingIndex), VerifiedFiles(), _
            SourceBytes(), FileCount, WorkLeft, FailureText)
    End If
    Dim As LongInt OriginRow = Schema27Find("MR", "declaration", IdentityText, "name")
    Dim As LongInt ExpansionId = SymbolOrigin
    If OriginRow > 0 Then ExpansionId = Schema27Number(OriginRow, 3)
    If ExpansionId = 0 Then FailureText = "variadic definition has no physical header or macro origin": Return 0
    If DeniedApiMacroSite(ExpansionId, LocationRow, Pending(PendingIndex).NameText, _
        WorkLeft, FailureText) = 0 Then Return 0
    Return DeniedNameAtLocation(LocationRow, PendingIndex, Pending(), SourceBytes(), VerifiedFiles(), _
        FileCount, WorkLeft, FailureText)
End Function

' -------------------------------------------------------------------------
' Complete evidence before publication
' -------------------------------------------------------------------------

Sub RunVariadicDefinitionChecks(ByRef RootPath As String)
    If SemanticVariadicRulesEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    Dim As String FailureText
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "variadic policy requires complete compiler ownership"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            Dim As LongInt CapabilityRow = Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "procedure-linkage")
            If Schema27Value(CapabilityRow, 3) <> "available" Then
                FailureText = "variadic policy requires procedure-linkage": Exit For
            End If
        Next ModuleOrdinal
    End If
    ' Optional style advice follows the other semantic policies when the
    ' producer is unavailable. An explicit request still requires evidence.
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = DENIED_API_WORK_LIMIT, RowIndex, SymbolId
    Dim As String Linkages(), Messages()
    Dim As LongInt Aliases(), Definitions(), Origins()
    Dim As Integer Bodies()
    ReDim Aliases(0 To UBound(ContractSymbols)): ReDim Definitions(0 To UBound(ContractSymbols))
    ReDim Origins(0 To UBound(ContractSymbols))
    ReDim Linkages(0 To UBound(ContractSymbols)): ReDim Bodies(0 To UBound(ContractSymbols))
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "variadic identity budget exceeded": Exit Do
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then _
            Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For FactPass As Integer = 0 To 3
        Dim As String TagText
        Select Case FactPass
        Case 0: TagText = "K"
        Case 1: TagText = "P"
        Case 2: TagText = "DCL"
        Case 3: TagText = "MR"
        End Select
        RowIndex = Schema27First(TagText)
        Do While RowIndex > 0 AndAlso Len(FailureText) = 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "variadic definition budget exceeded": Exit Do
            Dim As LongInt RawId
            Select Case FactPass
            Case 0
                If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 3) <> "procedure-linkage" Then
                    RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
                End If
                RawId = Schema27Number(RowIndex, 2)
            Case 1: RawId = Schema27Number(RowIndex, 1)
            Case 2
                If Schema27Value(RowIndex, 3) <> "procedure-definition" Then
                    RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
                End If
                RawId = Schema27Number(RowIndex, 2)
            Case 3
                If Schema27Value(RowIndex, 1) <> "symbol" OrElse Left(Schema27Value(RowIndex, 4), 12) <> "declaration-" Then
                    RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
                End If
                RawId = Schema27Number(RowIndex, 2)
            End Select
            SymbolId = DeniedApiCanonical(RawId, Aliases(), WorkLeft)
            If SymbolId = 0 Then
                FailureText = "variadic procedure identity is unavailable": Exit Do
            End If
            If FactPass = 3 AndAlso ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
                RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            End If
            If ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
                FailureText = "variadic procedure identity is unavailable": Exit Do
            End If
            Select Case FactPass
            Case 0
                Dim As String LinkageText = Schema27Value(RowIndex, 4)
                If Schema20Choice(LinkageText, "|basic|c|windows|windows-ms|c++|pascal|rtlib|") = 0 OrElse _
                   (Len(Linkages(SymbolId)) AndAlso Linkages(SymbolId) <> LinkageText) Then
                    FailureText = "variadic procedure linkage is unknown or conflicting": Exit Do
                End If
                Linkages(SymbolId) = LinkageText
            Case 1: Bodies(SymbolId) = -1
            Case 2: Definitions(SymbolId) = RowIndex
            Case 3: Origins(SymbolId) = Schema27Number(RowIndex, 3)
            End Select
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    Next FactPass
    Dim As FormalSpanFinding Pending(Any)
    ReDim Pending(0 To 31): ReDim Messages(0 To 31)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt ByteCount
    Dim As Integer FileCount, PendingCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    For SymbolId = 1 To UBound(ContractSymbols)
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "variadic candidate budget exceeded": Exit For
        With ContractSymbols(SymbolId)
            If Bodies(SymbolId) = 0 OrElse .OriginText <> "source" OrElse _
               (.ProcedureKind <> "sub" AndAlso .ProcedureKind <> "function") Then Continue For
        End With
        If VariadicDefinitionMarker(SymbolId, WorkLeft, FailureText) = 0 Then Continue For
        ' Foreign interfaces keep their accepted linkage even when their body
        ' is outside EXTERN. CDECL and an alias alone do not supply this proof.
        If Schema20Choice(Linkages(SymbolId), "|c|windows|windows-ms|rtlib|") Then Continue For
        If Schema20Choice(Linkages(SymbolId), "|basic|c++|pascal|") = 0 Then
            FailureText = "variadic definition linkage is unavailable": Exit For
        End If
        If Definitions(SymbolId) = 0 AndAlso Origins(SymbolId) = 0 Then
            FailureText = "variadic definition header is unavailable: " + ContractSymbols(SymbolId).NameText: Exit For
        End If
        Dim As String QualifiedName
        If DeniedApiQualifiedName(SymbolId, QualifiedName, WorkLeft) = 0 Then
            FailureText = "variadic definition owner is unavailable": Exit For
        End If
        If PendingCount > UBound(Pending) Then
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
            ReDim Preserve Messages(0 To UBound(Pending))
        End If
        If VariadicDefinitionSite(Definitions(SymbolId), Origins(SymbolId), PendingCount, Pending(), SourceBytes(), VerifiedFiles(), _
            FileCount, WorkLeft, FailureText) = 0 Then Exit For
        Messages(PendingCount) = "Defined procedure '" + QualifiedName + _
            "' has an untyped variadic interface; review typed overloads or an explicit array contract."
        PendingCount += 1
    Next SymbolId
    If PendingCount > 0 AndAlso Len(FailureText) = 0 Then
        If PendingCount > WorkLeft \ _
           (CLngInt(FindingHashMaximumBucketCount) + PendingCount) Then _
            FailureText = "variadic publication budget exceeded"
    End If
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-API-023", Messages(Slot), "api"
    Next Slot
End Sub

#EndIf
' end of fb_linter_variadic_policy.bi
