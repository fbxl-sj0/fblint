' Project: fb-linter public length API policy
' File: fb_linter_length_api.bi
' Purpose: Review a public length API without a compatible emptiness query.
' Responsibilities: Native member ownership, signatures, lookup and exact sites.
' This file intentionally does NOT infer collections, purity or generate methods.
#Ifndef FB_LINTER_LENGTH_API_BI
#Define FB_LINTER_LENGTH_API_BI

' The companion convention is opt-in. FB code commonly spells is_empty as
' IsEmpty; both are accepted without pretending that arbitrary names mean it.
Const LENGTH_API_WORK_LIMIT As LongInt = 8000000
Const LENGTH_API_FINDING_LIMIT As LongInt = 100000

Private Function LengthApiIntegral(ByVal DataTypeId As LongInt) As Integer
    If (DataTypeId And 480) <> 0 Then Return 0
    ' Native integer base codes from symbols/symb.bi. BOOLEAN, ENUM and
    ' character types are not integer length results for this API convention.
    Select Case DataTypeId And 31
    Case 2, 3, 5, 6, 8, 9, 11, 12, 13, 14: Return -1
    End Select
    Return 0
End Function

Private Function LengthApiNativeSignature(ByVal SymbolId As LongInt) As Integer
    Dim As LongInt SignatureRow = Schema27Find("F", LTrim(Str(SymbolId)))
    If SignatureRow = 0 Then Return 0
    With ContractSymbols(SymbolId)
        ' F contains the lowered ABI result; T contains the source result.
        ' symbProcRecalcRealType leaves ordinary integer/Boolean values alone,
        ' but changes STRING, BYREF and some UDT results. Compare only the
        ' unlowered scalar cases used by this policy, not arbitrary ABI types.
        If .ReturnByRef <> ((.ProcedureAttributes And 2048) <> 0) Then Return 0
        If .ReturnByRef = 0 AndAlso (LengthApiIntegral(.DataTypeId) OrElse (.DataTypeId And 511) = 1) Then
            If Schema27Number(SignatureRow, 7) <> .DataTypeId OrElse Schema27Number(SignatureRow, 8) <> 0 Then Return 0
        End If
        ' Quiet companions need the same receiver consistency as reported
        ' APIs; a missing G must not masquerade as a static method.
        ' Native procedure attribute bit 1 denotes a non-static UDT member.
        If (.ProcedureAttributes And 2) <> 0 Then
            Dim As LongInt ReceiverId = .ReceiverParameterId
            If ReceiverId < 1 OrElse ReceiverId > UBound(ContractSymbols) OrElse _
               .OwnerId < 1 OrElse .OwnerId > UBound(ContractSymbols) Then Return 0
            If ContractSymbols(.OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
               ContractSymbols(ReceiverId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM OrElse _
               (ContractSymbols(ReceiverId).DataTypeId And 511) <> 20 OrElse _
               ContractSymbols(ReceiverId).SubTypeId <> .OwnerId Then Return 0
        ElseIf .ReceiverParameterId <> 0 Then
            Return 0
        End If
    End With
    Return -1
End Function

Private Function LengthApiPublicOwner(ByVal OwnerId As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt Visits
    Do While OwnerId > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse OwnerId > UBound(ContractSymbols) OrElse Visits > UBound(ContractSymbols) Then
            WorkLeft = -1: Return 0
        End If
        With ContractSymbols(OwnerId)
            If .VisibilityText = "private" OrElse .VisibilityText = "protected" Then Return 0
            OwnerId = .OwnerId
        End With
    Loop
    Return -1
End Function

Private Function LengthApiReceiver(ByVal SymbolId As LongInt) As LongInt
    With ContractSymbols(SymbolId)
        If .ReceiverParameterId > 0 Then Return .ReceiverParameterId
        ' FB overloads LEN with a global unary operator, not a member operator.
        ' Its selected UDT input supplies the API owner and CONST contract.
        If .ProcedureKind <> "operator" OrElse .OperatorText <> "length" OrElse _
           .ExplicitCount <> 1 OrElse .FirstParameter < 1 OrElse .FirstParameter > ContractParameterCount Then Return 0
        Return ContractParameters(.FirstParameter - 1).SymbolId
    End With
End Function

Private Function LengthApiOwner(ByVal SymbolId As LongInt) As LongInt
    Dim As LongInt ReceiverId = LengthApiReceiver(SymbolId)
    If ReceiverId < 1 OrElse ReceiverId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(ReceiverId)
        If (.DataTypeId And 511) <> 20 OrElse .SubTypeId < 1 OrElse .SubTypeId > UBound(ContractSymbols) Then Return 0
        If ContractSymbols(.SubTypeId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then Return 0
        Return .SubTypeId
    End With
End Function

Private Function LengthApiCandidate(ByVal SymbolId As LongInt) As Integer
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .OriginText <> "source" OrElse _
           .VisibilityText <> "public" OrElse _
           .ReturnByRef OrElse LengthApiIntegral(.DataTypeId) = 0 Then Return 0
        If LengthApiOwner(SymbolId) = 0 Then Return 0
        If .ProcedureKind = "operator" Then Return .OperatorText = "length"
        Return .NameText = "LEN" AndAlso .ExplicitCount = 0 AndAlso _
            (.ProcedureKind = "function" OrElse .ProcedureKind = "property-get")
    End With
End Function

Private Function LengthApiCompanionMatches(ByVal LengthId As LongInt, ByVal CompanionId As LongInt) As Integer
    With ContractSymbols(CompanionId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .VisibilityText <> "public" OrElse _
           .ReceiverParameterId < 1 OrElse .ReceiverParameterId > UBound(ContractSymbols) OrElse _
           .ExplicitCount <> 0 OrElse .ReturnByRef OrElse (.DataTypeId And 511) <> 1 OrElse _
           (.ProcedureKind <> "function" AndAlso .ProcedureKind <> "property-get") Then Return 0
        Dim As LongInt LengthReceiver = LengthApiReceiver(LengthId)
        If LengthReceiver < 1 OrElse LengthReceiver > UBound(ContractSymbols) Then Return 0
        ' A CONST length method cannot promise a companion that requires a
        ' mutable receiver. A mutable length method may use either receiver.
        If (ContractSymbols(LengthReceiver).DataTypeId And 512) <> 0 AndAlso _
           (ContractSymbols(.ReceiverParameterId).DataTypeId And 512) = 0 Then Return 0
    End With
    Return -1
End Function

Private Function LengthApiFindCompanion(ByVal LengthId As LongInt, ByRef WantedName As String, _
    FirstMembers() As Long, NextMembers() As Long, ByRef WorkLeft As LongInt, _
    ByRef HasNamedMember As Integer) As Integer
    Dim As LongInt OwnerId = LengthApiOwner(LengthId), Visits
    Do While OwnerId > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse OwnerId > UBound(ContractSymbols) OrElse Visits > UBound(ContractSymbols) Then
            WorkLeft = -1: Return 0
        End If
        Dim As LongInt MemberId = FirstMembers(OwnerId)
        Dim As Integer FoundHere = 0
        Do While MemberId > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            If ContractSymbols(MemberId).NameText = WantedName Then
                FoundHere = -1: HasNamedMember = -1
                If LengthApiCompanionMatches(LengthId, MemberId) Then Return -1
            End If
            MemberId = NextMembers(MemberId)
        Loop
        ' symbLookupAt checks the UDT's own hash before inherited imports.
        ' An own field, constant or unsuitable overload hides the same base
        ' name. Do not satisfy the API by finding an inaccessible base method.
        If FoundHere Then Return 0
        OwnerId = ContractSymbols(OwnerId).BaseTypeId
    Loop
    Return 0
End Function

Sub RunLengthApiChecks(ByRef RootPath As String)
    If SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-DESIGN-016", "design") = 0 OrElse _
       Options.SemanticAnalysis = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: length API policy requires complete native contracts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "procedure-typing-inputs"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: length API procedure headers are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As ProcedureTypeInput Headers()
    Dim As LongInt HeaderCount, WorkLeft = LENGTH_API_WORK_LIMIT, CandidateCount
    If IndexProcedureTypes(Headers(), HeaderCount) = 0 Then
        RecordAnalysisFailure "fb-linter: length API header coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As Long FirstMembers(), NextMembers(), HeaderSlots()
    ReDim FirstMembers(0 To UBound(ContractSymbols)): ReDim NextMembers(0 To UBound(ContractSymbols))
    ReDim HeaderSlots(0 To UBound(ContractSymbols))
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt OwnerId = ContractSymbols(SymbolId).OwnerId
        If OwnerId > 0 AndAlso OwnerId <= UBound(ContractSymbols) Then
            NextMembers(SymbolId) = FirstMembers(OwnerId): FirstMembers(OwnerId) = CLng(SymbolId)
        End If
        If LengthApiCandidate(SymbolId) Then CandidateCount += 1
    Next SymbolId
    If WorkLeft < 0 OrElse CandidateCount > LENGTH_API_FINDING_LIMIT Then
        RecordAnalysisFailure "fb-linter: length API index budget exceeded for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To HeaderCount
        WorkLeft -= 1
        Dim As LongInt SymbolId = Schema27Number(Headers(Slot).SymbolRow, 1)
        If WorkLeft < 0 OrElse SymbolId < 1 OrElse SymbolId > UBound(HeaderSlots) Then
            RecordAnalysisFailure "fb-linter: length API header identity is unavailable for " + RootPath: Exit Sub
        End If
        If LengthApiNativeSignature(SymbolId) = 0 Then
            RecordAnalysisFailure "fb-linter: length API native signature or receiver is incomplete for " + RootPath: Exit Sub
        End If
        ' Report one API declaration, not both its prototype and definition.
        If HeaderSlots(SymbolId) = 0 OrElse Headers(Slot).RoleText = "prototype" Then HeaderSlots(SymbolId) = CLng(Slot)
    Next Slot
    Dim As FormalSpanFinding Pending()
    Dim As String Messages()
    ReDim Pending(0 To CandidateCount): ReDim Messages(0 To CandidateCount)
    Dim As LongInt PendingCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), KeywordNames(Any), FailureText
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 OrElse _
       EmptyBodyKeywordNames(KeywordNames()) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "length API keyword identities are unavailable"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "length API work budget exceeded": Exit For
        If LengthApiCandidate(SymbolId) = 0 Then Continue For
        If LengthApiPublicOwner(LengthApiOwner(SymbolId), WorkLeft) = 0 Then
            If WorkLeft < 0 Then FailureText = "length API owner chain is invalid": Exit For
            Continue For
        End If
        Dim As Integer NamedMember = 0
        Dim As String WantedName = "IS_EMPTY"
        Dim As Integer Matched = LengthApiFindCompanion(SymbolId, WantedName, FirstMembers(), NextMembers(), WorkLeft, NamedMember)
        If Matched = 0 Then
            WantedName = "ISEMPTY"
            Matched = LengthApiFindCompanion(SymbolId, WantedName, FirstMembers(), NextMembers(), WorkLeft, NamedMember)
        End If
        If WorkLeft < 0 Then FailureText = "length API companion lookup exceeded its bound": Exit For
        If Matched Then Continue For
        Dim As LongInt HeaderSlot = HeaderSlots(SymbolId)
        If HeaderSlot = 0 Then FailureText = "length API declaration header is missing": Exit For
        Dim As LongInt StatementRow = Headers(HeaderSlot).StatementRow
        Dim As String StatementText = Schema27Value(StatementRow, 1)
        Dim As LongInt MacroRow = Schema27Find("MR", "statement", StatementText, "start"), LocationRow
        If MacroRow > 0 Then
            If DeniedApiMacroSite(Schema27Number(MacroRow, 3), LocationRow, Pending(PendingCount).NameText, WorkLeft, FailureText, -1) = 0 Then Exit For
        Else
            LocationRow = ParsedKeywordLocation(StatementRow, FailureText)
            Dim As LongInt TokenId = Schema27Number(StatementRow, 9)
            If TokenId < 1 OrElse TokenId > UBound(KeywordNames) OrElse Len(KeywordNames(TokenId)) = 0 Then
                FailureText = "length API header keyword is unavailable": Exit For
            End If
            Pending(PendingCount).NameText = KeywordNames(TokenId)
        End If
        If DeniedNameAtLocation(LocationRow, CInt(PendingCount), Pending(), SourceBytes(), VerifiedFiles(), _
            FileCount, WorkLeft, FailureText) = 0 Then Exit For
        Dim As String OwnerName = ContractSymbols(LengthApiOwner(SymbolId)).NameText
        Messages(PendingCount) = "Public length API in '" + OwnerName + "' has "
        If NamedMember Then
            Messages(PendingCount) += "an emptiness member without a compatible public zero-argument Boolean instance signature"
        Else
            Messages(PendingCount) += "no public IsEmpty/is_empty companion"
        End If
        Messages(PendingCount) += "; review the paired API and receiver CONST contract. No implementation or rewrite is inferred."
        PendingCount += 1
    Next SymbolId
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-DESIGN-016", Messages(Slot)) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: length API publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-DESIGN-016", Messages(Slot), "design", SEVERITY_INFO
    Next Slot
End Sub

#EndIf
' end of fb_linter_length_api.bi
