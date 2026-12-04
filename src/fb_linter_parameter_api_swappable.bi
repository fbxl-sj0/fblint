' Project: fb-linter
' File: fb_linter_parameter_api_swappable.bi
' Purpose: Model parameter ranges whose values callers can legally exchange.
' Responsibilities: Type mixability, name filters and exact body-use relations.
' This file intentionally does NOT parse signatures or propose API rewrites.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_PARAMETER_API_SWAPPABLE_BI
#Define FB_LINTER_PARAMETER_API_SWAPPABLE_BI

Const PARAMETER_API_MIX_EXACT As Integer = 1
Const PARAMETER_API_MIX_NUMERIC As Integer = 2
Const PARAMETER_API_INITIAL_FEATURE_CAPACITY As LongInt = 64
Const PARAMETER_API_NODE_CALL_CONSTRUCTOR As LongInt = 10
Const PARAMETER_API_NODE_MEMORY As LongInt = 12
Const PARAMETER_API_NODE_INDEX As LongInt = 18
Const PARAMETER_API_NODE_FIELD As LongInt = 19
Const PARAMETER_API_NODE_ARGUMENT As LongInt = 22
Const PARAMETER_API_NODE_NONINDEXED_ARRAY As LongInt = 25
Const PARAMETER_API_NODE_BOUND_CHECK As LongInt = 31
Const PARAMETER_API_NODE_POINTER_CHECK As LongInt = 32
Const PARAMETER_API_NODE_TYPE_INITIALIZER_FIRST As LongInt = 36
Const PARAMETER_API_NODE_TYPE_INITIALIZER_LAST As LongInt = 42
Const PARAMETER_API_NODE_UTF_STRING_INDEX As LongInt = 44

Type ParameterApiSwappableIndex
    Definitions(Any) As UByte
    ArgumentOrdinals(Any) As LongInt
End Type

Type ParameterApiUsageFeature
    ParameterOrdinal As LongInt
    NextFeature As LongInt
End Type

' -------------------------------------------------------------------------
' Name and type filters
' -------------------------------------------------------------------------

Private Function ParameterApiIgnoredSwappableName(ByVal ParameterId As LongInt, _
    ByRef NameText As String) As Integer
    With ContractSymbols(ParameterId)
        If .HasDeclaredParameterName = 0 AndAlso Len(.NameText) = 0 Then Return -1
    End With
    Select Case LCase(Trim(NameText))
    Case "", "iterator", "begin", "end", "first", "last", "lhs", "rhs"
        Return -1
    End Select
    Return 0
End Function

Private Function ParameterApiSimilarOrderedNames(ByRef FirstName As String, _
    ByRef SecondName As String) As Integer
    ' Preserve the established FreeBASIC policy for arg1/arg2 and other dummy
    ' ordinal pairs. A meaningful base such as point1/point2 communicates its
    ' ordering and receives the upstream one-character similarity exemption.
    If ParameterApiGenericName(FirstName) AndAlso ParameterApiGenericName(SecondName) Then Return 0
    Dim As String FirstText = LCase(Trim(FirstName)), SecondText = LCase(Trim(SecondName))
    Dim As LongInt NameWidth = Len(FirstText)
    If Len(SecondText) > NameWidth Then NameWidth = Len(SecondText)
    If NameWidth <= 1 Then Return 0
    FirstText += String(NameWidth - Len(FirstText), Chr(0))
    SecondText += String(NameWidth - Len(SecondText), Chr(0))
    If Left(FirstText, NameWidth - 1) = Left(SecondText, NameWidth - 1) Then Return -1
    FirstText = String(NameWidth - Len(Trim(FirstName)), Chr(0)) + LCase(Trim(FirstName))
    SecondText = String(NameWidth - Len(Trim(SecondName)), Chr(0)) + LCase(Trim(SecondName))
    Return (Right(FirstText, NameWidth - 1) = Right(SecondText, NameWidth - 1))
End Function

Private Function ParameterApiIgnoredSwappableType(ByVal Slot As LongInt) As Integer
    If Slot < 1 OrElse Slot > ContractParameterCount Then Return -1
    With ContractParameters(Slot - 1)
        If .ModeText = "vararg" OrElse .ModeText = "bydesc" Then Return -1
        Dim As LongInt ParameterId = .SymbolId
        If ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) Then Return -1
        ' Boolean flags normally describe independent switches rather than a
        ' positional domain. This mirrors clang-tidy's default bool exclusion.
        If FblintSemanticCompilerNumericTypeCode(ContractSymbols(ParameterId).DataTypeId) = _
           FBLINT_SEMANTIC_TYPE_BOOLEAN Then Return -1
    End With
    Return 0
End Function

Private Function ParameterApiMixKind(ByVal LeftSlot As LongInt, ByVal RightSlot As LongInt) As Integer
    If LeftSlot < 1 OrElse LeftSlot > ContractParameterCount OrElse _
       RightSlot < 1 OrElse RightSlot > ContractParameterCount Then Return 0
    With ContractParameters(LeftSlot - 1)
        If .ModeText <> ContractParameters(RightSlot - 1).ModeText OrElse _
           .DescriptorRank <> ContractParameters(RightSlot - 1).DescriptorRank Then Return 0
        If ParameterApiSameType(LeftSlot, RightSlot) Then Return PARAMETER_API_MIX_EXACT
        ' FreeBASIC accepts conversions between built-in scalar numeric values
        ' in both call directions. Writable aliases and descriptors require an
        ' exact type because a temporary or copyback changes their semantics.
        If .ModeText <> "byval" OrElse .DescriptorRank <> 0 Then Return 0
        Dim As LongInt LeftId = .SymbolId
        Dim As LongInt RightId = ContractParameters(RightSlot - 1).SymbolId
        If LeftId < 1 OrElse LeftId > UBound(ContractSymbols) OrElse _
           RightId < 1 OrElse RightId > UBound(ContractSymbols) Then Return 0
        If ContractSymbols(LeftId).SubTypeId <> 0 OrElse _
           ContractSymbols(RightId).SubTypeId <> 0 Then Return 0
        Dim As Integer LeftType = FblintSemanticCompilerNumericTypeCode( _
            ContractSymbols(LeftId).DataTypeId)
        Dim As Integer RightType = FblintSemanticCompilerNumericTypeCode( _
            ContractSymbols(RightId).DataTypeId)
        If LeftType = 0 OrElse RightType = 0 OrElse _
           LeftType = FBLINT_SEMANTIC_TYPE_BOOLEAN OrElse _
           RightType = FBLINT_SEMANTIC_TYPE_BOOLEAN Then Return 0
        Return PARAMETER_API_MIX_NUMERIC
    End With
End Function

' -------------------------------------------------------------------------
' Complete compiler-owned inputs
' -------------------------------------------------------------------------

Private Function IndexParameterApiSwappable(ByRef Index As ParameterApiSwappableIndex, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt SymbolBound = UBound(ContractSymbols), NodeBound = UBound(ContractNodes)
    If SymbolBound < 0 OrElse NodeBound < 0 Then
        FailureText = "swappable-parameter identity bounds are unavailable": Return 0
    End If
    ReDim Index.Definitions(0 To SymbolBound)
    ReDim Index.ArgumentOrdinals(0 To NodeBound)
    Dim As LongInt RowIndex = Schema27First("DCL")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "swappable-parameter definition budget exceeded": Return 0
        If Schema27Value(RowIndex, 3) = "procedure-definition" Then
            Dim As LongInt ProcedureId = ParameterApiCanonical(Schema27Number(RowIndex, 2))
            If ProcedureId < 1 OrElse ProcedureId > SymbolBound Then
                FailureText = "swappable-parameter definition identity is invalid": Return 0
            End If
            Index.Definitions(ProcedureId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("EV")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "swappable-parameter argument budget exceeded": Return 0
        If Schema27Value(RowIndex, 4) = "argument" Then
            Dim As LongInt ArgumentId = Schema27Number(RowIndex, 2)
            Dim As LongInt Ordinal = Schema27Number(RowIndex, 3) + 1
            If ArgumentId < 1 OrElse ArgumentId > NodeBound OrElse Ordinal < 1 OrElse _
               Ordinal > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then
                FailureText = "swappable-parameter argument ordinal is invalid": Return 0
            End If
            If Index.ArgumentOrdinals(ArgumentId) <> 0 AndAlso _
               Index.ArgumentOrdinals(ArgumentId) <> Ordinal Then
                FailureText = "swappable-parameter argument ordinal is repeated": Return 0
            End If
            Index.ArgumentOrdinals(ArgumentId) = Ordinal
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Body-use relations
' -------------------------------------------------------------------------

Private Sub ParameterApiMarkRelated(Related() As UByte, ByVal ParameterCount As LongInt, _
    ByVal FirstOrdinal As LongInt, ByVal SecondOrdinal As LongInt)
    If FirstOrdinal < 0 OrElse FirstOrdinal >= ParameterCount OrElse _
       SecondOrdinal < 0 OrElse SecondOrdinal >= ParameterCount OrElse _
       FirstOrdinal = SecondOrdinal Then Exit Sub
    Related(FirstOrdinal * ParameterCount + SecondOrdinal) = 1
    Related(SecondOrdinal * ParameterCount + FirstOrdinal) = 1
End Sub

Private Function ParameterApiAddUsageFeature(Heads() As LongInt, Features() As ParameterApiUsageFeature, _
    ByRef FeatureCount As LongInt, ByVal Key As LongInt, ByVal ParameterOrdinal As LongInt, _
    Related() As UByte, ByVal ParameterCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If Key < 1 OrElse Key > UBound(Heads) Then Return -1
    Dim As LongInt FeatureIndex = Heads(Key)
    Do While FeatureIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse FeatureIndex > FeatureCount Then
            FailureText = "swappable-parameter usage feature is invalid or exceeds its budget": Return 0
        End If
        If Features(FeatureIndex).ParameterOrdinal = ParameterOrdinal Then Return -1
        ParameterApiMarkRelated Related(), ParameterCount, _
            Features(FeatureIndex).ParameterOrdinal, ParameterOrdinal
        FeatureIndex = Features(FeatureIndex).NextFeature
    Loop
    WorkLeft -= 1
    If WorkLeft < 0 Then FailureText = "swappable-parameter usage storage exceeds its budget": Return 0
    FeatureCount += 1
    If FeatureCount > UBound(Features) Then
        Dim As LongInt Capacity = (UBound(Features) + 1) * 2
        If Capacity < PARAMETER_API_INITIAL_FEATURE_CAPACITY Then _
            Capacity = PARAMETER_API_INITIAL_FEATURE_CAPACITY
        If Capacity > FBLINT_MAX_SEMANTIC_SYMBOL_TYPES Then _
            Capacity = FBLINT_MAX_SEMANTIC_SYMBOL_TYPES
        If FeatureCount >= Capacity Then
            FailureText = "swappable-parameter usage feature capacity exceeded": Return 0
        End If
        ReDim Preserve Features(0 To Capacity - 1)
    End If
    Features(FeatureCount).ParameterOrdinal = ParameterOrdinal
    Features(FeatureCount).NextFeature = Heads(Key)
    Heads(Key) = FeatureCount
    Return -1
End Function

Private Function ParameterApiExpressionNode(ByVal ClassId As LongInt) As Integer
    Select Case ClassId
    Case FBLINT_SEMANTIC_NODE_CLASS_BOP, FBLINT_SEMANTIC_NODE_CLASS_UOP, _
         FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_ADDROF, _
         FBLINT_SEMANTIC_NODE_CLASS_CALL, FBLINT_SEMANTIC_NODE_CLASS_DEREF, _
         FBLINT_SEMANTIC_NODE_CLASS_IIF, PARAMETER_API_NODE_CALL_CONSTRUCTOR, _
         PARAMETER_API_NODE_MEMORY, PARAMETER_API_NODE_INDEX, PARAMETER_API_NODE_FIELD, _
         PARAMETER_API_NODE_ARGUMENT, PARAMETER_API_NODE_NONINDEXED_ARRAY, _
         PARAMETER_API_NODE_BOUND_CHECK, PARAMETER_API_NODE_POINTER_CHECK, _
         PARAMETER_API_NODE_TYPE_INITIALIZER_FIRST To PARAMETER_API_NODE_TYPE_INITIALIZER_LAST, _
         PARAMETER_API_NODE_UTF_STRING_INDEX
        Return -1
    End Select
    Return 0
End Function

Private Function ParameterApiTargetFormal(ByVal TargetId As LongInt, ByVal Ordinal As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    If TargetId < 1 OrElse TargetId > UBound(ContractSymbols) OrElse _
       ContractSymbols(TargetId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
       Ordinal < 0 OrElse Ordinal >= FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then Return 0
    Dim As LongInt Slot = ContractSymbols(TargetId).FirstParameter, Visits
    Do While Slot > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse Slot > ContractParameterCount OrElse _
           Visits > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then
            FailureText = "swappable-parameter selected formal chain is invalid or exceeds its budget": Return -1
        End If
        With ContractParameters(Slot - 1)
            If .Ordinal = Ordinal Then Return .SymbolId
            Slot = .NextParameter
        End With
    Loop
    Return 0
End Function

Private Function ParameterApiResultAssignment(ByVal AssignmentId As LongInt, _
    ByVal ChildId As LongInt) As Integer
    With ContractNodes(AssignmentId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN OrElse .RightId <> ChildId OrElse _
           .LeftId < 1 OrElse .LeftId > UBound(ContractNodes) Then Return 0
        Dim As LongInt ResultId = ContractNodes(.LeftId).SymbolId
        If ResultId < 1 OrElse ResultId > UBound(ContractSymbols) Then Return 0
        Return ((ContractSymbols(ResultId).Attributes And _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT) <> 0)
    End With
End Function

Private Function ParameterApiBuildRelations(ByRef Swappable As ParameterApiSwappableIndex, _
    ByVal ProcedureId As LongInt, _
    Slots() As LongInt, ByVal ParameterCount As LongInt, Related() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt SymbolBound = UBound(ContractSymbols), NodeBound = UBound(ContractNodes)
    Dim As LongInt OrdinalByVariable()
    ReDim OrdinalByVariable(0 To SymbolBound)
    For Ordinal As LongInt = 0 To ParameterCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "swappable-parameter body binding budget exceeded": Return 0
        Dim As LongInt Slot = Slots(Ordinal)
        If Slot < 1 OrElse Slot > ContractParameterCount Then
            FailureText = "swappable-parameter ordered slot is invalid": Return 0
        End If
        Dim As LongInt VariableId = ContractParameters(Slot - 1).VariableId
        If VariableId < 1 OrElse VariableId > SymbolBound OrElse _
           ContractSymbols(VariableId).OwnerId <> ProcedureId Then
            FailureText = "swappable-parameter body binding is unavailable": Return 0
        End If
        If OrdinalByVariable(VariableId) <> 0 Then
            FailureText = "swappable-parameter body binding is repeated": Return 0
        End If
        OrdinalByVariable(VariableId) = Ordinal + 1
    Next Ordinal

    Dim As LongInt ExpressionHeads(), MemberHeads(), CallHeads()
    ReDim ExpressionHeads(0 To NodeBound)
    ReDim MemberHeads(0 To SymbolBound): ReDim CallHeads(0 To SymbolBound)
    Dim As ParameterApiUsageFeature ExpressionFeatures(), MemberFeatures(), CallFeatures()
    ReDim ExpressionFeatures(0 To PARAMETER_API_INITIAL_FEATURE_CAPACITY - 1)
    ReDim MemberFeatures(0 To PARAMETER_API_INITIAL_FEATURE_CAPACITY - 1)
    ReDim CallFeatures(0 To PARAMETER_API_INITIAL_FEATURE_CAPACITY - 1)
    Dim As LongInt ExpressionCount, MemberCount, CallCount
    Dim As UByte Returned()
    ReDim Returned(0 To ParameterCount - 1)

    For NodeId As LongInt = 1 To NodeBound
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "swappable-parameter AST budget exceeded": Return 0
        Dim As LongInt ParameterOrdinal
        With ContractNodes(NodeId)
            If .OwnerId <> ProcedureId OrElse .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
               .SymbolId < 1 OrElse .SymbolId > SymbolBound Then Continue For
            Dim As LongInt StoredOrdinal = OrdinalByVariable(.SymbolId)
            If StoredOrdinal = 0 Then Continue For
            ParameterOrdinal = StoredOrdinal - 1
        End With

        Dim As LongInt CurrentId = NodeId, ExpressionRoot, Depth
        Dim As Integer HasArgument
        Do
            WorkLeft -= 1: Depth += 1
            If WorkLeft < 0 OrElse Depth > FBLINT_SEMANTIC_MAX_AST_PATH_DEPTH Then
                FailureText = "swappable-parameter AST parent traversal exceeds its budget": Return 0
            End If
            Dim As LongInt ParentId = ContractNodes(CurrentId).ParentId
            If ParentId < 1 OrElse ParentId > NodeBound Then Exit Do
            With ContractNodes(ParentId)
                If .OwnerId <> ProcedureId Then
                    FailureText = "swappable-parameter AST parent changes procedure owner": Return 0
                End If
                If ParameterApiExpressionNode(.ClassId) Then ExpressionRoot = ParentId
                If .ClassId = PARAMETER_API_NODE_FIELD AndAlso .LeftId = CurrentId AndAlso .SymbolId > 0 Then
                    If ParameterApiAddUsageFeature(MemberHeads(), MemberFeatures(), MemberCount, _
                       .SymbolId, ParameterOrdinal, Related(), ParameterCount, WorkLeft, FailureText) = 0 Then Return 0
                End If
                If .ClassId = PARAMETER_API_NODE_ARGUMENT AndAlso Swappable.ArgumentOrdinals(ParentId) > 0 Then
                    HasArgument = -1
                    Dim As LongInt CallId = ParentId, CallDepth
                    Do While CallId > 0 AndAlso CallId <= NodeBound AndAlso _
                        ContractNodes(CallId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL
                        WorkLeft -= 1: CallDepth += 1
                        If WorkLeft < 0 OrElse CallDepth > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then
                            FailureText = "swappable-parameter call traversal exceeds its budget": Return 0
                        End If
                        CallId = ContractNodes(CallId).ParentId
                    Loop
                    If CallId > 0 AndAlso CallId <= NodeBound AndAlso _
                       ContractNodes(CallId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso _
                       ContractNodes(CallId).CallKind = "direct" Then
                        Dim As LongInt TargetId = ContractNodes(CallId).StaticTargetId
                        If TargetId = 0 Then TargetId = ContractNodes(CallId).SymbolId
                        Dim As LongInt FormalId = ParameterApiTargetFormal(TargetId, _
                            Swappable.ArgumentOrdinals(ParentId) - 1, WorkLeft, FailureText)
                        If FormalId < 0 Then Return 0
                        If FormalId = 0 AndAlso Swappable.ArgumentOrdinals(ParentId) = 1 AndAlso _
                           TargetId > 0 AndAlso TargetId <= SymbolBound Then _
                            FormalId = ContractSymbols(TargetId).ReceiverParameterId
                        If FormalId > 0 Then
                            If ParameterApiAddUsageFeature(CallHeads(), CallFeatures(), CallCount, _
                               FormalId, ParameterOrdinal, Related(), ParameterCount, WorkLeft, FailureText) = 0 Then Return 0
                        End If
                    End If
                End If
                If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso HasArgument = 0 AndAlso _
                   .CallKind = "direct" Then
                    Dim As LongInt MethodTarget = .StaticTargetId
                    If MethodTarget = 0 Then MethodTarget = .SymbolId
                    If MethodTarget > 0 AndAlso MethodTarget <= SymbolBound Then
                        Dim As LongInt ReceiverId = ContractSymbols(MethodTarget).ReceiverParameterId
                        If ReceiverId > 0 Then
                            If ParameterApiAddUsageFeature(CallHeads(), CallFeatures(), CallCount, _
                               ReceiverId, ParameterOrdinal, Related(), ParameterCount, WorkLeft, FailureText) = 0 Then Return 0
                        End If
                    End If
                End If
                If ParameterApiResultAssignment(ParentId, CurrentId) Then Returned(ParameterOrdinal) = 1
                If ParameterApiExpressionNode(.ClassId) = 0 Then Exit Do
            End With
            CurrentId = ParentId
        Loop
        If ExpressionRoot > 0 Then
            If ParameterApiAddUsageFeature(ExpressionHeads(), ExpressionFeatures(), ExpressionCount, _
               ExpressionRoot, ParameterOrdinal, Related(), ParameterCount, WorkLeft, FailureText) = 0 Then Return 0
        End If
    Next NodeId

    For FirstOrdinal As LongInt = 0 To ParameterCount - 2
        If Returned(FirstOrdinal) = 0 Then Continue For
        For SecondOrdinal As LongInt = FirstOrdinal + 1 To ParameterCount - 1
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "swappable-parameter return relation budget exceeded": Return 0
            If Returned(SecondOrdinal) Then _
                ParameterApiMarkRelated Related(), ParameterCount, FirstOrdinal, SecondOrdinal
        Next SecondOrdinal
    Next FirstOrdinal
    Return -1
End Function

' -------------------------------------------------------------------------
' Adjacent range analysis
' -------------------------------------------------------------------------

Private Function ParameterApiCollectSlots(ByVal ProcedureId As LongInt, Slots() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    Dim As LongInt Count = ContractSymbols(ProcedureId).ExplicitCount
    If Count < 0 OrElse Count > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then
        FailureText = "swappable-parameter formal count is invalid": Return -1
    End If
    ReDim Slots(0 To IIf(Count > 0, Count - 1, 0))
    Dim As LongInt Slot = ContractSymbols(ProcedureId).FirstParameter, Seen
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Slot > ContractParameterCount OrElse Seen >= Count Then
            FailureText = "swappable-parameter formal chain is invalid or exceeds its budget": Return -1
        End If
        Dim As LongInt Ordinal = ContractParameters(Slot - 1).Ordinal
        If Ordinal < 0 OrElse Ordinal >= Count OrElse Slots(Ordinal) <> 0 Then
            FailureText = "swappable-parameter formal ordinal is invalid or repeated": Return -1
        End If
        Slots(Ordinal) = Slot: Seen += 1
        Slot = ContractParameters(Slot - 1).NextParameter
    Loop
    If Seen <> Count Then FailureText = "swappable-parameter formal chain is incomplete": Return -1
    Return Count
End Function

Private Function RunEasilySwappableParameterChecks(ByRef RootPath As String, _
    ByRef ApiIndex As ParameterApiIndex, Pending() As FormalSpanFinding, Rules() As String, _
    Messages() As String, ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As ParameterApiSwappableIndex Swappable
    If IndexParameterApiSwappable(Swappable, WorkLeft, FailureText) = 0 Then Return 0
    For ProcedureId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "swappable-parameter procedure budget exceeded": Return 0
        If ParameterApiProcedure(ProcedureId) = 0 OrElse Swappable.Definitions(ProcedureId) = 0 OrElse _
           ContractSymbols(ProcedureId).BodyHasOpaqueCode Then Continue For
        Select Case ContractSymbols(ProcedureId).ProcedureKind
        Case "sub", "function", "constructor"
        Case Else: Continue For
        End Select
        If (ContractSymbols(ProcedureId).ProcedureAttributes And _
           FBLINT_SEMANTIC_PROC_ATTRIB_OPERATOR) <> 0 Then Continue For

        Dim As LongInt Slots()
        Dim As LongInt ParameterCount = ParameterApiCollectSlots(ProcedureId, Slots(), WorkLeft, FailureText)
        If ParameterCount < 0 Then Return 0
        If ParameterCount < 2 Then Continue For
        ' A variadic tail has no body variable or pairwise type contract.
        ' Validate its collected signature, then exclude the whole variadic
        ' interface as clang-tidy's definition policy does.
        Dim As Integer HasVariadicTail
        For Ordinal As LongInt = 0 To ParameterCount - 1
            If ContractParameters(Slots(Ordinal) - 1).ModeText = "vararg" Then
                HasVariadicTail = -1
                Exit For
            End If
        Next Ordinal
        If HasVariadicTail Then Continue For
        Dim As UByte Related()
        ReDim Related(0 To ParameterCount * ParameterCount - 1)
        WorkLeft -= ParameterCount * ParameterCount
        If WorkLeft < 0 Then FailureText = "swappable-parameter relation storage exceeds its budget": Return 0
        If ParameterApiBuildRelations(Swappable, ProcedureId, Slots(), _
           ParameterCount, Related(), WorkLeft, FailureText) = 0 Then Return 0

        Dim As LongInt StartOrdinal
        Do While StartOrdinal < ParameterCount
            Dim As LongInt StartSlot = Slots(StartOrdinal)
            Dim As LongInt StartId = ContractParameters(StartSlot - 1).SymbolId
            Dim As String StartName = ParameterApiName(StartId, StartOrdinal)
            If ParameterApiIgnoredSwappableType(StartSlot) OrElse _
               ParameterApiIgnoredSwappableName(StartId, StartName) Then
                StartOrdinal += 1: Continue Do
            End If
            Dim As LongInt RangeLength = 1, LastOrdinal = StartOrdinal
            Dim As Integer HasNumericMix
            For CandidateOrdinal As LongInt = StartOrdinal + 1 To ParameterCount - 1
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "swappable-parameter range budget exceeded": Return 0
                Dim As LongInt CandidateSlot = Slots(CandidateOrdinal)
                Dim As LongInt CandidateId = ContractParameters(CandidateSlot - 1).SymbolId
                Dim As String CandidateName = ParameterApiName(CandidateId, CandidateOrdinal)
                If ParameterApiIgnoredSwappableType(CandidateSlot) OrElse _
                   ParameterApiIgnoredSwappableName(CandidateId, CandidateName) Then Exit For
                Dim As LongInt PreviousId = ContractParameters(Slots(CandidateOrdinal - 1) - 1).SymbolId
                Dim As String PreviousName = ParameterApiName(PreviousId, CandidateOrdinal - 1)
                If ParameterApiSimilarOrderedNames(PreviousName, CandidateName) Then Exit For
                Dim As Integer MixFound, RelatedFound, CandidateNumeric
                For EarlierOrdinal As LongInt = StartOrdinal To CandidateOrdinal - 1
                    WorkLeft -= 1
                    If WorkLeft < 0 Then FailureText = "swappable-parameter pair budget exceeded": Return 0
                    If Related(CandidateOrdinal * ParameterCount + EarlierOrdinal) Then
                        RelatedFound = -1: Exit For
                    End If
                    Dim As Integer MixKind = ParameterApiMixKind(Slots(EarlierOrdinal), CandidateSlot)
                    If MixKind Then MixFound = -1
                    If MixKind = PARAMETER_API_MIX_NUMERIC Then CandidateNumeric = -1
                Next EarlierOrdinal
                If RelatedFound OrElse MixFound = 0 Then Exit For
                If CandidateNumeric Then HasNumericMix = -1
                RangeLength += 1: LastOrdinal = CandidateOrdinal
            Next CandidateOrdinal
            If RangeLength >= 2 Then
                Dim As LongInt LastId = ContractParameters(Slots(LastOrdinal) - 1).SymbolId
                Dim As String LastName = ParameterApiName(LastId, LastOrdinal), MessageText
                If RangeLength = 2 Then
                    MessageText = "Adjacent parameters `" + StartName + "` and `" + LastName + "` have "
                Else
                    MessageText = LTrim(Str(RangeLength)) + " adjacent parameters from `" + StartName + _
                        "` through `" + LastName + "` have "
                End If
                If HasNumericMix Then
                    MessageText += "compiler-resolved types that convert in both call directions"
                Else
                    MessageText += "the same compiler-resolved type and passing mode"
                End If
                MessageText += "; their names and independent body uses do not make an accidental exchange obvious. Consider distinct UDT wrappers or one options record when order is semantically important."
                If ParameterApiStage(RootPath, ApiIndex, StartId, ProcedureId, _
                   "FBL-API-001", MessageText, Pending(), Rules(), Messages(), _
                   PendingCount, WorkLeft, FailureText) = 0 Then Return 0
            End If
            StartOrdinal += RangeLength
        Loop
    Next ProcedureId
    Return -1
End Function

#EndIf
' end of fb_linter_parameter_api_swappable.bi
