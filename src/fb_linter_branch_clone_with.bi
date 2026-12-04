' Project: fb-linter branch clone policy
' File: fb_linter_branch_clone_with.bi
' Purpose: Validate parser-owned WITH receivers and their promoted locals.
' Responsibilities: Complete WITH receipts, bounded role indexing, and body keys.
' This file intentionally does NOT guess receiver temporaries from generated names.
#Ifndef FB_LINTER_BRANCH_CLONE_WITH_BI
#Define FB_LINTER_BRANCH_CLONE_WITH_BI

' -------------------------------------------------------------------------
' Receiver receipt validation
' -------------------------------------------------------------------------

Private Function BranchCloneWithNumber(ByRef TextValue As String, ByRef NumberValue As LongInt, _
    ByVal Minimum As LongInt = 0) As Integer
    If FblintParseSemanticInteger(TextValue, NumberValue) = 0 OrElse NumberValue < Minimum Then Return 0
    Return TextValue = LTrim(Str(NumberValue))
End Function

Private Function BranchCloneWithRootNamespace(ByVal SymbolId As LongInt, ByVal ModuleOrdinal As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(SymbolId)))
    If SymbolRow < 1 Then Return 0
    Return ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_NAMESPACE AndAlso _
        ContractSymbols(SymbolId).OwnerId = 0 AndAlso _
        Schema27Rows(SymbolRow).ModuleOrdinal = ModuleOrdinal
End Function

Private Function BranchCloneWithScopeBelongsTo(ByVal ScopeId As LongInt, ByVal OwnerId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    If ScopeId < 1 OrElse ScopeId > UBound(ContractSymbols) OrElse _
       ContractSymbols(ScopeId).ClassId <> SYMBOL_POLICY_SCOPE_CLASS Then Return 0
    Dim As LongInt CurrentOwner = ContractSymbols(ScopeId).OwnerId, Visits
    Do While CurrentOwner > 0 AndAlso CurrentOwner <= UBound(ContractSymbols)
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse Visits > MEMORY_SEMANTIC_DEPTH_LIMIT Then Return 0
        If CurrentOwner = OwnerId Then Return -1
        If ContractSymbols(CurrentOwner).ClassId <> SYMBOL_POLICY_SCOPE_CLASS Then Return 0
        CurrentOwner = ContractSymbols(CurrentOwner).OwnerId
    Loop
    Return 0
End Function

Private Function BranchCloneWithInputIndex(ByRef Bodies As BranchCloneBodies) As Integer
    Dim As LongInt Bound = UBound(ContractSymbols), ModuleCount = Schema27Count("M")
    Dim As LongInt ModuleInputs(), ModuleLocals(), ActualInputs(), ActualLocals()
    Dim As LongInt ModuleBlocks()
    Dim As UByte InputCountSeen(), LocalCountSeen()
    ReDim ModuleInputs(0 To ModuleCount), ModuleLocals(0 To ModuleCount)
    ReDim ActualInputs(0 To ModuleCount), ActualLocals(0 To ModuleCount)
    ReDim ModuleBlocks(0 To ModuleCount)
    ReDim InputCountSeen(0 To ModuleCount), LocalCountSeen(0 To ModuleCount)
    Dim As LongInt WorkLeft = Bodies.WorkLeft, HeaderCount, InputTotal, LocalTotal
    Dim As LongInt RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Bodies.FailureText = "branch clone WITH block budget exceeded": Return 0
        If Schema27Value(RowIndex, 5) = "with" Then
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            If ModuleOrdinal < 1 OrElse ModuleOrdinal > ModuleCount Then
                Bodies.FailureText = "branch clone WITH block module is invalid": Return 0
            End If
            HeaderCount += 1: ModuleBlocks(ModuleOrdinal) += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Bodies.FailureText = "branch clone WITH receipt budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len("with-receiver-input:")) = "with-receiver-input:" Then
            Dim As LongInt ConstructId, LocalCount
            If BranchCloneWithNumber(Mid(KeyText, Len("with-receiver-input:") + 1), ConstructId, 1) = 0 OrElse _
               FblintTsvFieldCount(Schema27Value(RowIndex, 4)) <> 5 OrElse _
               BranchCloneWithNumber(FblintTsvField(Schema27Value(RowIndex, 4), 4), LocalCount) = 0 Then
                Bodies.FailureText = "branch clone WITH input header is malformed": Return 0
            End If
            InputTotal += 1
            If InputTotal > HeaderCount OrElse LocalCount > Schema27RowCount - LocalTotal Then
                Bodies.FailureText = "branch clone WITH local count exceeds its row limit": Return 0
            End If
            LocalTotal += LocalCount
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If HeaderCount > Schema27RowCount OrElse HeaderCount > Schema27Count("BLK") OrElse InputTotal <> HeaderCount Then
        Bodies.FailureText = "branch clone WITH input count exceeds its block limit": Return 0
    End If
    Dim As LongInt ExtraBytes = (Schema27RowCount + 1) * SizeOf(Long) + _
        (HeaderCount + 1) * SizeOf(BranchCloneWithInput) + (LocalTotal + 1) * _
        (SizeOf(Long) + SizeOf(Long) + SizeOf(UByte)) + (Bound + 1) * SizeOf(Long) + _
        (Bound + 1) * (SizeOf(LongInt) + SizeOf(UByte)) + (ModuleCount + 1) * _
        (SizeOf(LongInt) * 5 + SizeOf(UByte) * 2)
    If ExtraBytes > BRANCH_CLONE_WITH_MEMORY_LIMIT Then
        Bodies.FailureText = "branch clone WITH scratch memory limit exceeded": Return 0
    End If
    ReDim Bodies.WithReceiverSlots(0 To Schema27RowCount)
    ReDim Bodies.WithReceivers(0 To HeaderCount)
    ReDim Bodies.WithReceiverLocalSymbols(0 To LocalTotal)
    ReDim Bodies.WithReceiverLocalProperties(0 To LocalTotal)
    ReDim Bodies.WithReceiverLocalMarkers(0 To LocalTotal)
    ReDim Bodies.WithReceiverLocalSeenSymbols(0 To Bound)
    ReDim Bodies.WithReceiverScopeLocalCounts(0 To Bound)
    ReDim Bodies.WithReceiverScopeSeen(0 To Bound)

    Dim As LongInt SymbolId
    For SymbolId = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 Then Bodies.FailureText = "branch clone WITH scope inventory budget exceeded": Return 0
        With ContractSymbols(SymbolId)
            If .CanonicalId = SymbolId AndAlso .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
               .OwnerId > 0 AndAlso .OwnerId <= Bound AndAlso _
               ContractSymbols(.OwnerId).ClassId = SYMBOL_POLICY_SCOPE_CLASS Then _
                Bodies.WithReceiverScopeLocalCounts(.OwnerId) += 1
        End With
    Next SymbolId

    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Bodies.FailureText = "branch clone WITH receipt budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3), ValueText = Schema27Value(RowIndex, 4)
        If Left(KeyText, Len("with-receiver-input-count:")) = "with-receiver-input-count:" OrElse _
           Left(KeyText, Len("with-receiver-local-count:")) = "with-receiver-local-count:" Then
            Dim As Integer IsInputCount = Left(KeyText, Len("with-receiver-input-count:")) = "with-receiver-input-count:"
            Dim As String PrefixText = IIf(IsInputCount, "with-receiver-input-count:", "with-receiver-local-count:")
            Dim As LongInt ModuleId, CountValue, OwnerId = Schema27Number(RowIndex, 2)
            If BranchCloneWithNumber(Mid(KeyText, Len(PrefixText) + 1), ModuleId, 1) = 0 OrElse _
               ModuleId > ModuleCount OrElse ModuleId <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               BranchCloneWithNumber(ValueText, CountValue) = 0 OrElse _
               BranchCloneWithRootNamespace(OwnerId, ModuleId) = 0 Then
                Bodies.FailureText = "branch clone WITH module count is malformed": Return 0
            End If
            If IsInputCount Then
                If InputCountSeen(ModuleId) Then Bodies.FailureText = "branch clone WITH input count is repeated": Return 0
                InputCountSeen(ModuleId) = 1: ModuleInputs(ModuleId) = CountValue
            Else
                If LocalCountSeen(ModuleId) Then Bodies.FailureText = "branch clone WITH local count is repeated": Return 0
                LocalCountSeen(ModuleId) = 1: ModuleLocals(ModuleId) = CountValue
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Bodies.FailureText = "branch clone WITH input budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len("with-receiver-input:")) = "with-receiver-input:" Then
            Dim As LongInt ConstructId, ExpressionId, BaseId, PointerValue, ScopeId, LocalCount
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            Dim As LongInt OwnerId = Schema27Number(RowIndex, 2)
            Dim As String Payload = Schema27Value(RowIndex, 4)
            If BranchCloneWithNumber(Mid(KeyText, Len("with-receiver-input:") + 1), ConstructId, 1) = 0 OrElse _
               FblintTsvFieldCount(Payload) <> 5 OrElse _
               BranchCloneWithNumber(FblintTsvField(Payload, 0), ExpressionId, 1) = 0 OrElse _
               BranchCloneWithNumber(FblintTsvField(Payload, 1), BaseId, 1) = 0 OrElse _
               BranchCloneWithNumber(FblintTsvField(Payload, 2), PointerValue) = 0 OrElse PointerValue > 1 OrElse _
               BranchCloneWithNumber(FblintTsvField(Payload, 3), ScopeId, 1) = 0 OrElse _
               BranchCloneWithNumber(FblintTsvField(Payload, 4), LocalCount) = 0 OrElse _
               OwnerId < 1 OrElse OwnerId > Bound OrElse ModuleOrdinal < 1 OrElse ModuleOrdinal > ModuleCount Then
                Bodies.FailureText = "branch clone WITH input payload is malformed": Return 0
            End If
            Dim As LongInt BlockRow = Schema27Find("BLK", LTrim(Str(ConstructId)))
            If BlockRow < 1 Then Bodies.FailureText = "branch clone WITH block is missing": Return 0
            Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(BlockRow, 3))
            Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(ExpressionId)))
            Dim As LongInt ExpressionOwner = Schema27Find("OWN", "expression", LTrim(Str(ExpressionId)))
            Dim As LongInt OwnerRow = Schema27Find("S", LTrim(Str(OwnerId)))
            Dim As LongInt BaseRow = Schema27Find("S", LTrim(Str(BaseId))), ScopeRow = Schema27Find("S", LTrim(Str(ScopeId)))
            If BlockRow < 1 OrElse Schema27Value(BlockRow, 5) <> "with" OrElse _
               Schema27Rows(BlockRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Number(BlockRow, 4) <> OwnerId OrElse _
               OwnerRow < 1 OrElse Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               (ContractSymbols(OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
                ContractSymbols(OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_NAMESPACE) OrElse _
               (ContractSymbols(OwnerId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_NAMESPACE AndAlso _
                ContractSymbols(OwnerId).OwnerId <> 0) OrElse _
               HeaderRow < 1 OrElse Schema27Rows(HeaderRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Number(HeaderRow, 4) <> OwnerId OrElse _
               ExpressionRow < 1 OrElse Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               ExpressionOwner < 1 OrElse Schema27Rows(ExpressionOwner).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Value(ExpressionOwner, 3) <> Schema27Value(HeaderRow, 1) OrElse _
               BaseId > Bound OrElse BaseRow < 1 OrElse _
               (ContractSymbols(BaseId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
                ContractSymbols(BaseId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD) OrElse _
               ScopeRow < 1 OrElse Schema27Rows(ScopeRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               BranchCloneWithScopeBelongsTo(ScopeId, OwnerId, WorkLeft) = 0 OrElse _
               Bodies.WithReceiverScopeSeen(ScopeId) <> 0 OrElse _
               Bodies.WithReceiverSlots(BlockRow) <> 0 OrElse _
               LocalCount <> Bodies.WithReceiverScopeLocalCounts(ScopeId) Then
                Bodies.FailureText = "branch clone WITH owner or receiver is inconsistent": Return 0
            End If
            If InputCountSeen(ModuleOrdinal) = 0 OrElse LocalCountSeen(ModuleOrdinal) = 0 Then
                Bodies.FailureText = "branch clone WITH module closure is missing": Return 0
            End If
            Bodies.WithReceiverScopeSeen(ScopeId) = 1
            Bodies.WithReceiverCount += 1
            If Bodies.WithReceiverCount > HeaderCount Then Bodies.FailureText = "branch clone WITH input overflow": Return 0
            With Bodies.WithReceivers(Bodies.WithReceiverCount)
                .PropertyRow = RowIndex: .BlockRow = BlockRow: .OwnerId = OwnerId: .ModuleOrdinal = ModuleOrdinal
                .ExpressionRow = ExpressionRow: .BaseSymbolId = BaseId: .PointerReceiver = CInt(PointerValue)
                .ScopeId = ScopeId: .LocalCount = LocalCount: .LocalStart = Bodies.WithReceiverLocalCount + 1
            End With
            Bodies.WithReceiverSlots(BlockRow) = CLng(Bodies.WithReceiverCount)
            ActualInputs(ModuleOrdinal) += 1
            For Ordinal As LongInt = 1 To LocalCount
                WorkLeft -= 1: If WorkLeft < 0 Then Bodies.FailureText = "branch clone WITH local budget exceeded": Return 0
                Dim As String LocalKey = "with-receiver-local:" + LTrim(Str(ConstructId)) + ":" + LTrim(Str(Ordinal))
                Dim As LongInt LocalRow = Schema27Find("K", "symbol", LTrim(Str(OwnerId)), LocalKey)
                Dim As String LocalPayload = Schema27Value(LocalRow, 4)
                Dim As LongInt LocalScope, LocalId, LocalSymbolRow
                If LocalRow < 1 OrElse Schema27Rows(LocalRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                   FblintTsvFieldCount(LocalPayload) <> 2 OrElse _
                   BranchCloneWithNumber(FblintTsvField(LocalPayload, 0), LocalScope, 1) = 0 OrElse LocalScope <> ScopeId OrElse _
                   BranchCloneWithNumber(FblintTsvField(LocalPayload, 1), LocalId, 1) = 0 OrElse LocalId > Bound Then
                    Bodies.FailureText = "branch clone WITH local receipt is malformed": Return 0
                End If
                LocalSymbolRow = Schema27Find("S", LTrim(Str(LocalId)))
                If LocalSymbolRow < 1 OrElse Schema27Rows(LocalSymbolRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                   ContractSymbols(LocalId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
                   ContractSymbols(LocalId).CanonicalId <> LocalId OrElse ContractSymbols(LocalId).OwnerId <> ScopeId OrElse _
                   Bodies.WithReceiverLocalSeenSymbols(LocalId) <> 0 Then
                    Bodies.FailureText = "branch clone WITH local symbol is inconsistent": Return 0
                End If
                Dim As LongInt CleanupRow = Schema27Find("K", "symbol", LTrim(Str(LocalId)), "automatic-cleanup")
                If CleanupRow < 1 OrElse Schema27Rows(CleanupRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                   Schema20Flag(Schema27Value(CleanupRow, 4)) = 0 OrElse _
                   (ContractSymbols(LocalId).ArrayRank <> 0 AndAlso Len(Bodies.ArrayShapes(LocalId)) = 0) Then
                    Bodies.FailureText = "branch clone WITH local properties are incomplete": Return 0
                End If
                Bodies.WithReceiverLocalCount += 1
                If Bodies.WithReceiverLocalCount > LocalTotal Then Bodies.FailureText = "branch clone WITH local overflow": Return 0
                Bodies.WithReceiverLocalSymbols(Bodies.WithReceiverLocalCount) = CLng(LocalId)
                Bodies.WithReceiverLocalProperties(Bodies.WithReceiverLocalCount) = CLng(LocalRow)
                Bodies.WithReceiverLocalSeenSymbols(LocalId) = CLng(Bodies.WithReceiverLocalCount)
                ActualLocals(ModuleOrdinal) += 1
            Next Ordinal
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Bodies.WithReceiverCount <> HeaderCount OrElse Bodies.WithReceiverLocalCount <> LocalTotal Then
        Bodies.FailureText = "branch clone WITH receipt totals disagree": Return 0
    End If
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        WorkLeft -= 1: If WorkLeft < 0 Then Bodies.FailureText = "branch clone WITH module count budget exceeded": Return 0
        Dim As Integer CapabilityAvailable = _
            Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "with-receiver-inputs"), 3) = "available"
        If (ModuleBlocks(ModuleOrdinal) > 0 AndAlso CapabilityAvailable = 0) OrElse _
           (CapabilityAvailable AndAlso _
             (InputCountSeen(ModuleOrdinal) = 0 OrElse LocalCountSeen(ModuleOrdinal) = 0 OrElse _
              ModuleInputs(ModuleOrdinal) <> ActualInputs(ModuleOrdinal) OrElse _
              ModuleLocals(ModuleOrdinal) <> ActualLocals(ModuleOrdinal))) OrElse _
           (CapabilityAvailable = 0 AndAlso _
             (InputCountSeen(ModuleOrdinal) OrElse LocalCountSeen(ModuleOrdinal) OrElse _
              ActualInputs(ModuleOrdinal) <> 0 OrElse ActualLocals(ModuleOrdinal) <> 0)) Then
            Bodies.FailureText = "branch clone WITH module counts are incomplete": Return 0
        End If
    Next ModuleOrdinal

    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Bodies.FailureText = "branch clone WITH block closure budget exceeded": Return 0
        If Schema27Value(RowIndex, 5) = "with" AndAlso Bodies.WithReceiverSlots(RowIndex) = 0 Then
            Bodies.FailureText = "branch clone WITH block lacks its receiver input": Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Bodies.FailureText = "branch clone WITH local closure budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len("with-receiver-local:")) = "with-receiver-local:" Then
            Dim As LongInt Separator = InStr(Len("with-receiver-local:") + 1, KeyText, ":")
            Dim As LongInt ConstructId, Ordinal
            If Separator < 1 OrElse _
               BranchCloneWithNumber(Mid(KeyText, Len("with-receiver-local:") + 1, Separator - Len("with-receiver-local:") - 1), _
                   ConstructId, 1) = 0 OrElse BranchCloneWithNumber(Mid(KeyText, Separator + 1), Ordinal, 1) = 0 Then
                Bodies.FailureText = "branch clone WITH local key is malformed": Return 0
            End If
            Dim As LongInt BlockRow = Schema27Find("BLK", LTrim(Str(ConstructId)))
            Dim As LongInt Slot = Bodies.WithReceiverSlots(BlockRow)
            If Slot < 1 OrElse Slot > Bodies.WithReceiverCount OrElse Ordinal > Bodies.WithReceivers(Slot).LocalCount Then
                Bodies.FailureText = "branch clone WITH local key has no owner": Return 0
            End If
            Dim As LongInt LocalIndex = Bodies.WithReceivers(Slot).LocalStart + Ordinal - 1
            If RowIndex <> Bodies.WithReceiverLocalProperties(LocalIndex) Then
                Bodies.FailureText = "branch clone WITH local key is duplicated": Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Bodies.FailureText = "branch clone WITH marker budget exceeded": Return 0
        Dim As String RoleText = Schema27Value(RowIndex, 5)
        If Left(RoleText, Len("with-receiver-")) = "with-receiver-" Then
            Dim As LongInt OwnerId = Schema27Number(RowIndex, 2), TargetId = Schema27Number(RowIndex, 4)
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse OwnerId < 1 OrElse OwnerId > Bound Then
                Bodies.FailureText = "branch clone WITH marker owner is malformed": Return 0
            End If
            If RoleText = "with-receiver-scope" OrElse RoleText = "with-receiver-base" OrElse _
               RoleText = "with-receiver-expression" Then
                Dim As LongInt ConstructId, Slot
                If BranchCloneWithNumber(Schema27Value(RowIndex, 6), ConstructId, 1) = 0 Then
                    Bodies.FailureText = "branch clone WITH marker key is malformed": Return 0
                End If
                Dim As LongInt BlockRow = Schema27Find("BLK", LTrim(Str(ConstructId)))
                Slot = Bodies.WithReceiverSlots(BlockRow)
                If Slot < 1 OrElse Slot > Bodies.WithReceiverCount Then
                    Bodies.FailureText = "branch clone WITH marker lacks an input": Return 0
                End If
                With Bodies.WithReceivers(Slot)
                    If OwnerId <> .OwnerId OrElse Schema27Rows(RowIndex).ModuleOrdinal <> .ModuleOrdinal Then
                        Bodies.FailureText = "branch clone WITH marker crosses an owner": Return 0
                    End If
                    Select Case RoleText
                    Case "with-receiver-scope"
                        If Schema27Value(RowIndex, 3) <> "symbol" OrElse TargetId <> .ScopeId OrElse .ScopeMarkerSeen Then
                            Bodies.FailureText = "branch clone WITH scope marker is inconsistent": Return 0
                        End If
                        .ScopeMarkerSeen = -1
                    Case "with-receiver-base"
                        If Schema27Value(RowIndex, 3) <> "symbol" OrElse TargetId <> .BaseSymbolId OrElse .BaseMarkerSeen Then
                            Bodies.FailureText = "branch clone WITH base marker is inconsistent": Return 0
                        End If
                        .BaseMarkerSeen = -1
                    Case "with-receiver-expression"
                        If Schema27Value(RowIndex, 3) <> "expression" OrElse TargetId <> Schema27Number(.ExpressionRow, 1) OrElse .ExpressionMarkerSeen Then
                            Bodies.FailureText = "branch clone WITH expression marker is inconsistent": Return 0
                        End If
                        .ExpressionMarkerSeen = -1
                    End Select
                End With
            ElseIf Left(RoleText, Len("with-receiver-local:")) = "with-receiver-local:" Then
                Dim As LongInt ConstructId, Ordinal
                If BranchCloneWithNumber(Mid(RoleText, Len("with-receiver-local:") + 1), ConstructId, 1) = 0 OrElse _
                   BranchCloneWithNumber(Schema27Value(RowIndex, 6), Ordinal, 1) = 0 Then
                    Bodies.FailureText = "branch clone WITH local marker key is malformed": Return 0
                End If
                Dim As LongInt BlockRow = Schema27Find("BLK", LTrim(Str(ConstructId))), Slot = Bodies.WithReceiverSlots(BlockRow)
                If Slot < 1 OrElse Slot > Bodies.WithReceiverCount OrElse Ordinal > Bodies.WithReceivers(Slot).LocalCount Then
                    Bodies.FailureText = "branch clone WITH local marker has no owner": Return 0
                End If
                Dim As LongInt LocalIndex = Bodies.WithReceivers(Slot).LocalStart + Ordinal - 1
                If Schema27Value(RowIndex, 3) <> "symbol" OrElse OwnerId <> Bodies.WithReceivers(Slot).OwnerId OrElse _
                   TargetId <> Bodies.WithReceiverLocalSymbols(LocalIndex) OrElse Bodies.WithReceiverLocalMarkers(LocalIndex) Then
                    Bodies.FailureText = "branch clone WITH local marker is inconsistent": Return 0
                End If
                Bodies.WithReceiverLocalMarkers(LocalIndex) = 1
            Else
                Bodies.FailureText = "branch clone WITH marker role is unknown": Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To Bodies.WithReceiverCount
        WorkLeft -= 1: If WorkLeft < 0 Then Bodies.FailureText = "branch clone WITH marker closure budget exceeded": Return 0
        With Bodies.WithReceivers(Slot)
            If .ScopeMarkerSeen = 0 OrElse .BaseMarkerSeen = 0 OrElse .ExpressionMarkerSeen = 0 Then
                Bodies.FailureText = "branch clone WITH receiver marker coverage is incomplete": Return 0
            End If
            For Ordinal As LongInt = 1 To .LocalCount
                Dim As LongInt LocalIndex = .LocalStart + Ordinal - 1
                If Bodies.WithReceiverLocalMarkers(LocalIndex) = 0 Then
                    Bodies.FailureText = "branch clone WITH local marker coverage is incomplete": Return 0
                End If
            Next Ordinal
        End With
    Next Slot
    Bodies.WorkLeft = WorkLeft
    Return -1
End Function

' -------------------------------------------------------------------------
' Branch body keys
' -------------------------------------------------------------------------

Private Function BranchCloneWithBind(ByVal SymbolId As LongInt, ByRef KeyText As String, _
    ByRef Bodies As BranchCloneBodies) As Integer
    SymbolId = EnumCanonicalSymbolId(SymbolId)
    If SymbolId < 1 OrElse SymbolId > UBound(Bodies.BindingKeys) OrElse Len(KeyText) = 0 Then Return 0
    If Len(Bodies.BindingKeys(SymbolId)) Then Return Bodies.BindingKeys(SymbolId) = KeyText
    Bodies.WorkLeft -= Len(KeyText)
    If Bodies.WorkLeft < 0 OrElse Bodies.BoundCount >= UBound(Bodies.BoundSymbols) Then Return 0
    Bodies.BoundCount += 1
    Bodies.BoundSymbols(Bodies.BoundCount) = CLng(SymbolId)
    Bodies.BindingKeys(SymbolId) = KeyText
    Return -1
End Function

Private Function BranchCloneWithStatementKey(ByVal StatementRow As LongInt, ByRef Bodies As BranchCloneBodies) As String
    If StatementRow < 1 OrElse StatementRow > Schema27RowCount Then Return ""
    Dim As LongInt EndRow = Schema27Find("STE", Schema27Value(StatementRow, 1))
    If EndRow < 1 OrElse Schema27Value(EndRow, 3) <> "parsed" Then Return ""
    Dim As String KeyText = Schema27Value(StatementRow, 9) + ":" + Schema27Value(EndRow, 2)
    Dim As LongInt NodeId = Bodies.Heads(StatementRow), OwnerId = Schema27Number(StatementRow, 4)
    Do While NodeId > 0
        Bodies.WorkLeft -= 1: If Bodies.WorkLeft < 0 Then Return ""
        Dim As String NodeKey = BranchCloneNodeKey(NodeId, Schema27Number(StatementRow, 1), OwnerId, _
            Bodies, Bodies.WorkLeft, Bodies.FailureText)
        If BranchCloneAppend(KeyText, NodeKey, Bodies) = 0 Then Return ""
        NodeId = Bodies.Links(NodeId)
    Loop
    Return KeyText
End Function

Private Function BranchCloneWithHeaderKey(ByVal BlockRow As LongInt, ByVal OwnerId As LongInt, _
    ByRef Bodies As BranchCloneBodies, ByRef SavedBindings As LongInt) As String
    Dim As LongInt Slot = Bodies.WithReceiverSlots(BlockRow)
    If Slot < 1 OrElse Slot > Bodies.WithReceiverCount Then Return ""
    Dim As BranchCloneWithInput InputValue = Bodies.WithReceivers(Slot)
    If InputValue.OwnerId <> OwnerId Then Bodies.FailureText = "branch clone WITH procedure owner is inconsistent": Return ""
    SavedBindings = Bodies.BoundCount
    Dim As String KeyText = "with:" + LTrim(Str(InputValue.PointerReceiver)) + ":locals:" + LTrim(Str(InputValue.LocalCount))
    For Ordinal As LongInt = 1 To InputValue.LocalCount
        Bodies.WorkLeft -= 1: If Bodies.WorkLeft < 0 Then Return ""
        Dim As LongInt LocalIndex = InputValue.LocalStart + Ordinal - 1
        Dim As LongInt SymbolId = Bodies.WithReceiverLocalSymbols(LocalIndex)
        If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then
            Bodies.FailureText = "branch clone WITH local symbol is missing": Return ""
        End If
        With ContractSymbols(SymbolId)
            Dim As LongInt CleanupRow = Schema27Find("K", "symbol", LTrim(Str(SymbolId)), "automatic-cleanup")
            If CleanupRow < 1 OrElse Schema27Rows(CleanupRow).ModuleOrdinal <> InputValue.ModuleOrdinal OrElse _
               Schema20Flag(Schema27Value(CleanupRow, 4)) = 0 Then
                Bodies.FailureText = "branch clone WITH local cleanup is missing": Return ""
            End If
            Dim As String LocalKey = "local:" + Bodies.CurrentPath + ":" + LTrim(Str(Ordinal)) + ":" + _
                LTrim(Str(.DataTypeId)) + ":" + LTrim(Str(.SubTypeId)) + ":" + LTrim(Str(.ElementBytes)) + ":" + _
                LTrim(Str(.ArrayRank)) + ":" + LTrim(Str(.Attributes)) + ":cleanup:" + Schema27Value(CleanupRow, 4)
            If SymbolId = InputValue.BaseSymbolId Then LocalKey += ":selected-base:" + LTrim(Str(InputValue.PointerReceiver))
            If BranchCloneWithBind(SymbolId, LocalKey, Bodies) = 0 Then Return ""
            If BranchCloneAppend(KeyText, LocalKey, Bodies) = 0 Then Return ""
            If .ArrayRank <> 0 Then
                If Len(Bodies.ArrayShapes(SymbolId)) = 0 OrElse _
                   BranchCloneAppend(KeyText, Bodies.ArrayShapes(SymbolId), Bodies) = 0 Then Return ""
            End If
        End With
    Next Ordinal
    Dim As LongInt BaseId = EnumCanonicalSymbolId(InputValue.BaseSymbolId)
    If BaseId < 1 OrElse BaseId > UBound(Bodies.BindingKeys) Then
        Bodies.FailureText = "branch clone WITH selected base is missing": Return ""
    End If
    If InputValue.PointerReceiver AndAlso Bodies.BindingKeys(BaseId) = "" Then
        Dim As String BaseKey = "with-base:" + Bodies.CurrentPath + ":" + _
            LTrim(Str(ContractSymbols(BaseId).DataTypeId)) + ":" + _
            LTrim(Str(ContractSymbols(BaseId).SubTypeId))
        If BranchCloneWithBind(BaseId, BaseKey, Bodies) = 0 Then Return ""
    End If
    Dim As String ExpressionKey = BranchCloneExpression(InputValue.ExpressionRow, OwnerId, Bodies)
    If Len(ExpressionKey) = 0 OrElse BranchCloneAppend(KeyText, ExpressionKey, Bodies) = 0 Then Return ""
    Dim As String HeaderKey = BranchCloneWithStatementKey(Schema27Find("ST", Schema27Value(BlockRow, 3)), Bodies)
    If Len(HeaderKey) = 0 OrElse BranchCloneAppend(KeyText, HeaderKey, Bodies) = 0 Then Return ""
    Return KeyText
End Function

#EndIf
' end of fb_linter_branch_clone_with.bi
