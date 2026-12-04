' Project: fb-linter compiler-owned design policies
' File: fb_linter_operator_policy.bi
' Purpose: Apply an explicitly selected restriction on user operator overloads.
' Responsibilities: Canonical identities, copy exceptions and honest source sites.
' This file intentionally does NOT parse signatures, infer defects or rewrite APIs.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_OPERATOR_POLICY_BI
#Define FB_LINTER_OPERATOR_POLICY_BI

Const OPERATOR_POLICY_WORK_LIMIT As LongInt = 8000000
Const OPERATOR_POLICY_SYMBOL_LIMIT As LongInt = 250000

' -------------------------------------------------------------------------
' Canonical operator contracts
' -------------------------------------------------------------------------

Function OperatorPolicyCopyAssignment(ByVal SymbolId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    With ContractSymbols(SymbolId)
        If .OperatorText <> "assign" OrElse .ExplicitCount <> 1 OrElse _
           .OwnerId < 1 OrElse .OwnerId > UBound(ContractSymbols) Then Return 0
        If ContractSymbols(.OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then Return 0
        Dim As LongInt EntryIndex = .FirstParameter - 1
        Dim As Integer Count, SameType
        Do While EntryIndex >= 0
            WorkLeft -= 1
            If WorkLeft < 0 OrElse EntryIndex >= ContractParameterCount Then
                FailureText = "operator copy-signature budget exceeded": Return 0
            End If
            Dim As LongInt ParameterId = ContractParameters(EntryIndex).SymbolId
            If ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) Then
                FailureText = "operator copy parameter is unavailable": Return 0
            End If
            ' The receiver is not an explicit argument. A typedef retains its
            ' resolved subtype; the low nine dtype bits exclude const qualifiers
            ' but retain pointer levels, so a pointer is not a by-value UDT copy.
            ' FB_DATATYPE_STRUCT is 20 in the pinned compiler's datatype table.
            If ParameterId <> .ReceiverParameterId Then
                Count += 1
                With ContractSymbols(ParameterId)
                    SameType = ((.DataTypeId And &H1FF) = 20 AndAlso _
                        .SubTypeId = ContractSymbols(SymbolId).OwnerId)
                End With
                ' A BYDESC array retains the element's UDT dtype/subtype.
                ' It is not a scalar copy, even when that element is this type.
                SameType And= Schema20Choice(ContractParameters(EntryIndex).ModeText, "|byref|byval|")
            End If
            EntryIndex = ContractParameters(EntryIndex).NextParameter - 1
        Loop
        If Count <> 1 Then FailureText = "operator copy signature disagrees with its explicit count": Return 0
        Return SameType
    End With
End Function

' -------------------------------------------------------------------------
' Native declaration and body anchors
' -------------------------------------------------------------------------

Sub RunSelectedOperatorPolicyChecks(ByRef RootPath As String, ByRef RuleId As String, _
    ByRef SelectedOperator As String)
    If SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "design") = 0 OrElse _
       Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: operator policy requires complete compiler contracts for " + RootPath: Exit Sub
    End If
    If UBound(ContractSymbols) > OPERATOR_POLICY_SYMBOL_LIMIT Then
        RecordAnalysisFailure "fb-linter: operator policy identity limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = OPERATOR_POLICY_WORK_LIMIT, ByteCount
    Dim As String FailureText
    Dim As LongInt Aliases(Any), Locations(Any)
    Dim As Integer Candidates(Any)
    Dim As String Names(Any)
    ReDim Aliases(0 To UBound(ContractSymbols)): ReDim Locations(0 To UBound(ContractSymbols))
    ReDim Candidates(0 To UBound(ContractSymbols)): ReDim Names(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "operator alias budget exceeded": Exit Do
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then
            Dim As LongInt OriginalId = Schema27Number(RowIndex, 2), CanonicalId = Schema27Number(RowIndex, 4)
            If OriginalId < 1 OrElse OriginalId > UBound(Aliases) OrElse _
               CanonicalId < 1 OrElse CanonicalId > UBound(Aliases) Then
                FailureText = "operator canonical identity is unavailable": Exit Do
            End If
            Aliases(OriginalId) = CanonicalId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "operator identity budget exceeded": Exit For
        With ContractSymbols(SymbolId)
            ' "compiler" origin also means the exporter could not mark a
            ' collapsed generated declaration. It is not proof of synthesis.
            ' The pinned compiler synthesizes only same-type LET operators;
            ' those are excluded by their resolved copy signature, not origin.
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .OriginText = "runtime" OrElse _
               .ProcedureKind <> "operator" Then Continue For
            If Len(.OperatorText) = 0 Then FailureText = "operator kind is unavailable": Exit For
            ' Policy selection uses the compiler's resolved operator kind.
            ' Built-in expression nodes and linkage aliases are not overloads.
            If Len(SelectedOperator) AndAlso .OperatorText <> SelectedOperator Then Continue For
            If OperatorPolicyCopyAssignment(SymbolId, WorkLeft, FailureText) Then Continue For
            Candidates(SymbolId) = -1
        End With
    Next SymbolId
    RowIndex = Schema27First("DCL")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "operator declaration budget exceeded": Exit Do
        If Schema20Choice(Schema27Value(RowIndex, 3), "|procedure-prototype|procedure-definition|") Then
            Dim As LongInt SymbolId = DeniedApiCanonical(Schema27Number(RowIndex, 2), Aliases(), WorkLeft)
            If WorkLeft < 0 Then FailureText = "operator declaration owner is unavailable": Exit Do
            If Candidates(SymbolId) AndAlso Locations(SymbolId) = 0 Then
                Dim As LongInt LocationRow = Schema27Find("LOC", "declaration", Schema27Value(RowIndex, 1), "range")
                If Schema27Value(LocationRow, 11) = "mapped" Then
                    Locations(SymbolId) = LocationRow: Names(SymbolId) = "OPERATOR"
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' A generated body may have no DCL because its logical opening and ending
    ' token collapse to the same expansion position. BLK still owns the actual
    ' procedure, and MR gives its real invocation rather than an editable span.
    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "operator body budget exceeded": Exit Do
        If Schema27Value(RowIndex, 5) = "procedure" Then
            Dim As LongInt SymbolId = DeniedApiCanonical(Schema27Number(RowIndex, 4), Aliases(), WorkLeft)
            If WorkLeft < 0 Then FailureText = "operator body owner is unavailable": Exit Do
            If Candidates(SymbolId) AndAlso Locations(SymbolId) = 0 Then
                Dim As LongInt OriginRow = Schema27Find("MR", "construct", Schema27Value(RowIndex, 1), "start")
                If OriginRow > 0 Then
                    If DeniedApiMacroSite(Schema27Number(OriginRow, 3), Locations(SymbolId), Names(SymbolId), WorkLeft, FailureText) = 0 Then Exit Do
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub

    ' F/T still proves wholly generated prototype-only operators. Lack of a
    ' physical site is not absence of an overload: retain an explicitly
    ' unlocated finding. Its model-local ID distinguishes same-kind overloads
    ' whose source extents are both unavailable, without guessing a signature.
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending(Any)
    ReDim Pending(0 To UBound(ContractSymbols))
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "operator source budget exceeded": Exit For
        If Candidates(SymbolId) = 0 Then Continue For
        Dim As String MessageText = "Selected operator-overload policy disallows compiler operator '" + _
            ContractSymbols(SymbolId).OperatorText + "'; prefer a named routine or document a policy exception."
        If SelectedOperator = "address-of" Then
            MessageText = "Selected address-operator policy disallows Operator @; it can return an address other than the object's storage. Prefer a named routine or document a policy exception."
        End If
        If Locations(SymbolId) > 0 Then
            Pending(PendingCount).NameText = Names(SymbolId)
            If DeniedNameAtLocation(Locations(SymbolId), PendingCount, Pending(), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
            If Names(SymbolId) <> "OPERATOR" Then MessageText += " In expansion '" + Names(SymbolId) + "'."
        Else
            Pending(PendingCount).Path = RootPath
            Pending(PendingCount).LineNumber = 0: Pending(PendingCount).ColumnNumber = 0
            MessageText += " No physical declaration site was exported for model-local operator identity " + LTrim(Str(SymbolId)) + "."
        End If
        Pending(PendingCount).NameText = MessageText
        PendingCount += 1
    Next SymbolId
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: operator publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, .NameText, "design"
        End With
    Next Slot
End Sub

Sub RunOperatorPolicyChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-DESIGN-011", SelectedOperator
    RunSelectedOperatorPolicyChecks RootPath, RuleId, SelectedOperator
End Sub

#EndIf
' end of fb_linter_operator_policy.bi
