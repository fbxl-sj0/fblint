' Project: fb-linter swapped-argument analysis
' File: fb_linter_swapped_arguments.bi
' Purpose: Detect adjacent call arguments whose implicit conversions fit the opposite formals.
' Responsibilities: Prove selected targets, original types, conversion kinds and report sites.
' This file intentionally does NOT compare parameter names or rewrite source arguments.
'
' The predicate follows clang-tidy bugprone-swapped-arguments. It accepts only
' compiler-owned call, formal, expression and conversion identities. Explicit
' casts are already part of the original argument expression and remain quiet.
#Ifndef FB_LINTER_SWAPPED_ARGUMENTS_BI
#Define FB_LINTER_SWAPPED_ARGUMENTS_BI

#Include Once "fb_linter_call_api_inputs.bi"

Const SWAPPED_ARGUMENTS_RULE_ID As String = "FBL-API-040"
Const SWAPPED_ARGUMENTS_WORK_LIMIT As LongInt = 32000000
Const SWAPPED_ARGUMENTS_CONST_MASK As LongInt = &H200
Const SWAPPED_ARGUMENTS_CONSTRUCTION_NODE As LongInt = 10

Type SwappedArgumentEvidence
    Present As Integer
    NodeId As LongInt
    ExpressionRow As LongInt
    FromDtype As LongInt
    FromSubtype As LongInt
    ToDtype As LongInt
    ToSubtype As LongInt
    ConversionKind As Integer
End Type

' -------------------------------------------------------------------------
' Exact compiler type relationships
' -------------------------------------------------------------------------

Private Function SwappedArgumentsDtype(ByVal Dtype As LongInt) As LongInt
    Return Dtype And Not SWAPPED_ARGUMENTS_CONST_MASK
End Function

Private Function SwappedArgumentsExactType(ByVal LeftDtype As LongInt, _
    ByVal LeftSubtype As LongInt, ByVal RightDtype As LongInt, _
    ByVal RightSubtype As LongInt) As Integer
    Return (SwappedArgumentsDtype(LeftDtype) = _
        SwappedArgumentsDtype(RightDtype) AndAlso LeftSubtype = RightSubtype)
End Function

Private Function SwappedArgumentsIntegerType(ByVal Dtype As LongInt, _
    ByVal Subtype As LongInt) As Integer
    If Subtype <> 0 OrElse (Dtype And &H1E0) <> 0 Then Return 0
    Select Case Dtype And 31
    Case 1, 2, 3, 5, 6, 8, 9, 11 To 14
        Return -1
    End Select
    Return 0
End Function

Private Function SwappedArgumentsFloatType(ByVal Dtype As LongInt, _
    ByVal Subtype As LongInt) As Integer
    If Subtype <> 0 OrElse (Dtype And &H1E0) <> 0 Then Return 0
    Return ((Dtype And 31) = 15 OrElse (Dtype And 31) = 16)
End Function

Private Function SwappedArgumentsBooleanType(ByVal Dtype As LongInt, _
    ByVal Subtype As LongInt) As Integer
    Return (Subtype = 0 AndAlso (Dtype And &H1E0) = 0 AndAlso _
        (Dtype And 31) = 1)
End Function

Private Function SwappedArgumentsSemiEqual(ByVal LeftDtype As LongInt, _
    ByVal LeftSubtype As LongInt, ByVal RightDtype As LongInt, _
    ByVal RightSubtype As LongInt) As Integer
    If SwappedArgumentsExactType(LeftDtype, LeftSubtype, RightDtype, _
        RightSubtype) Then Return -1
    If SwappedArgumentsFloatType(LeftDtype, LeftSubtype) AndAlso _
       SwappedArgumentsFloatType(RightDtype, RightSubtype) Then Return -1
    If SwappedArgumentsIntegerType(LeftDtype, LeftSubtype) AndAlso _
       SwappedArgumentsIntegerType(RightDtype, RightSubtype) Then Return -1
    Return 0
End Function

Private Function SwappedArgumentsCandidateConversion(ByVal FromDtype As LongInt, _
    ByVal FromSubtype As LongInt, ByVal ToDtype As LongInt, _
    ByVal ToSubtype As LongInt, ByVal ConversionKind As Integer) As Integer
    If ConversionKind = 2 Then Return _
        (SwappedArgumentsExactType(FromDtype, FromSubtype, ToDtype, ToSubtype) = 0)
    If ConversionKind <> 1 Then Return 0
    If SwappedArgumentsExactType(FromDtype, FromSubtype, ToDtype, _
        ToSubtype) Then Return 0
    If SwappedArgumentsFloatType(FromDtype, FromSubtype) AndAlso _
       SwappedArgumentsIntegerType(ToDtype, ToSubtype) Then Return -1
    If SwappedArgumentsIntegerType(FromDtype, FromSubtype) AndAlso _
       SwappedArgumentsFloatType(ToDtype, ToSubtype) Then Return -1
    If SwappedArgumentsIntegerType(FromDtype, FromSubtype) AndAlso _
       SwappedArgumentsBooleanType(ToDtype, ToSubtype) Then Return -1
    If SwappedArgumentsBooleanType(FromDtype, FromSubtype) AndAlso _
       SwappedArgumentsIntegerType(ToDtype, ToSubtype) Then Return -1
    If (FromDtype And &H1E0) <> 0 AndAlso _
       SwappedArgumentsBooleanType(ToDtype, ToSubtype) Then Return -1
    Return 0
End Function

Private Function SwappedArgumentsPotentialPair(ByRef LeftArgument As SwappedArgumentEvidence, _
    ByRef RightArgument As SwappedArgumentEvidence) As Integer
    If SwappedArgumentsExactType(LeftArgument.ToDtype, LeftArgument.ToSubtype, _
       RightArgument.ToDtype, RightArgument.ToSubtype) OrElse _
       SwappedArgumentsExactType(LeftArgument.FromDtype, LeftArgument.FromSubtype, _
       RightArgument.FromDtype, RightArgument.FromSubtype) Then Return 0
    Dim As Integer RightEqual = SwappedArgumentsSemiEqual( _
        RightArgument.ToDtype, RightArgument.ToSubtype, _
        LeftArgument.FromDtype, LeftArgument.FromSubtype)
    If SwappedArgumentsExactType(LeftArgument.ToDtype, LeftArgument.ToSubtype, _
       RightArgument.FromDtype, RightArgument.FromSubtype) AndAlso _
       RightEqual Then Return -1
    Dim As Integer LeftEqual = SwappedArgumentsSemiEqual( _
        LeftArgument.ToDtype, LeftArgument.ToSubtype, _
        RightArgument.FromDtype, RightArgument.FromSubtype)
    If SwappedArgumentsExactType(RightArgument.ToDtype, RightArgument.ToSubtype, _
       LeftArgument.FromDtype, LeftArgument.FromSubtype) AndAlso _
       LeftEqual Then Return -1
    Return (RightEqual AndAlso LeftEqual AndAlso _
        SwappedArgumentsSemiEqual(RightArgument.ToDtype, _
        RightArgument.ToSubtype, LeftArgument.ToDtype, _
        LeftArgument.ToSubtype) = 0)
End Function

Private Function SwappedArgumentsTypeName(ByVal Dtype As LongInt, _
    ByVal Subtype As LongInt) As String
    Dim As String ResultText = Schema20PrimitiveName(CInt(Dtype And 31))
    If Len(ResultText) = 0 Then ResultText = "compiler type " + LTrim(Str(Dtype And 31))
    Dim As Integer PointerDepth = CInt((Dtype And &H1E0) Shr 5)
    For Depth As Integer = 1 To PointerDepth
        ResultText += " Ptr"
    Next Depth
    If Subtype <> 0 Then ResultText += " subtype " + LTrim(Str(Subtype))
    Return ResultText
End Function

' -------------------------------------------------------------------------
' Selected argument evidence
' -------------------------------------------------------------------------

Private Function SwappedArgumentsParameterSlot(ByVal ProcedureId As LongInt, _
    ByVal ParameterId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As LongInt
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt Slot = ContractSymbols(ProcedureId).FirstParameter
    Dim As LongInt Visits
    Do While Slot > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse Slot > ContractParameterCount OrElse _
           Visits > ContractParameterCount Then
            FailureText = "swapped-argument formal chain is invalid or exceeds work budget"
            Return 0
        End If
        If ContractParameters(Slot - 1).SymbolId = ParameterId Then Return Slot
        Slot = ContractParameters(Slot - 1).NextParameter
    Loop
    Return 0
End Function

Private Function SwappedArgumentsReadEvidence(ByVal ArgumentId As LongInt, _
    ByVal FormalId As LongInt, ByRef Evidence As SwappedArgumentEvidence, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If ArgumentId < 1 OrElse ArgumentId > UBound(ContractNodes) OrElse _
       FormalId < 1 OrElse FormalId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt InputProperty = Schema27Find("K", "node", _
        LTrim(Str(ArgumentId)), "call-argument-expression")
    If InputProperty = 0 Then
        FailureText = "swapped-argument source expression is unavailable"
        Return 0
    End If
    Dim As LongInt ExpressionRow = Schema27Find("E", _
        Schema27Value(InputProperty, 4))
    If ExpressionRow = 0 Then
        FailureText = "swapped-argument source expression is missing"
        Return 0
    End If
    Dim As LongInt ConversionId = ContractNodes(ArgumentId).LeftId
    If ConversionId < 1 OrElse ConversionId > UBound(ContractNodes) Then Return -1
    With ContractNodes(ConversionId)
        If SwappedArgumentsExactType(.DataTypeId, .SubTypeId, _
           ContractSymbols(FormalId).DataTypeId, _
           ContractSymbols(FormalId).SubTypeId) = 0 Then Return -1
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
            If .LeftId < 1 OrElse .LeftId > UBound(ContractNodes) OrElse _
               SwappedArgumentsExactType(ContractNodes(.LeftId).DataTypeId, _
               ContractNodes(.LeftId).SubTypeId, _
               Schema27Number(ExpressionRow, 12), _
               Schema27Number(ExpressionRow, 14)) = 0 Then Return -1
            Evidence.ConversionKind = 1
        ElseIf (.ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso _
                LCase(.OperatorText) = "cast") OrElse _
               .ClassId = SWAPPED_ARGUMENTS_CONSTRUCTION_NODE Then
            Evidence.ConversionKind = 2
        Else
            Return -1
        End If
    End With
    Evidence.Present = -1
    Evidence.NodeId = ArgumentId
    Evidence.ExpressionRow = ExpressionRow
    Evidence.FromDtype = Schema27Number(ExpressionRow, 12)
    Evidence.FromSubtype = Schema27Number(ExpressionRow, 14)
    Evidence.ToDtype = ContractSymbols(FormalId).DataTypeId
    Evidence.ToSubtype = ContractSymbols(FormalId).SubTypeId
    Return -1
End Function

Private Function SwappedArgumentsCollect(ByVal CallId As LongInt, _
    ByVal ProcedureId As LongInt, Evidence() As SwappedArgumentEvidence, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Count = ContractSymbols(ProcedureId).ExplicitCount
    ReDim Evidence(0 To Count)
    Dim As LongInt ActualProcedureId = ProcedureId, ReceiverOffset
    Dim As LongInt SourceSlots()
    If ContractNodes(CallId).CallKind = "virtual" Then
        ActualProcedureId = ContractNodes(CallId).SymbolId
        If ActualProcedureId < 1 OrElse _
           ActualProcedureId > UBound(ContractSymbols) Then
            FailureText = "swapped-argument virtual signature is unavailable"
            Return 0
        End If
        If ContractSymbols(ProcedureId).ReceiverParameterId > 0 Then _
            ReceiverOffset = 1
        If ReceiverOffset <> 1 OrElse _
           ContractSymbols(ActualProcedureId).ProcedureKind <> "procedure-pointer" OrElse _
           ContractSymbols(ActualProcedureId).ExplicitCount <> Count + 1 Then
            FailureText = "swapped-argument virtual signature disagrees with its static interface"
            Return 0
        End If
        ReDim SourceSlots(0 To Count)
        Dim As LongInt SourceSlot = ContractSymbols(ProcedureId).FirstParameter
        Do While SourceSlot > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "swapped-argument static interface exceeds work budget": Return 0
            With ContractParameters(SourceSlot - 1)
                If .Ordinal >= 0 AndAlso .Ordinal < Count Then _
                    SourceSlots(.Ordinal) = SourceSlot
                SourceSlot = .NextParameter
            End With
        Loop
    End If
    Dim As LongInt ArgumentId = ContractNodes(CallId).RightId, Visits
    Do While ArgumentId > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse ArgumentId > UBound(ContractNodes) OrElse _
           Visits > UBound(ContractNodes) Then
            FailureText = "swapped-argument chain is invalid or exceeds work budget"
            Return 0
        End If
        With ContractNodes(ArgumentId)
            If .ClassId <> 22 Then FailureText = "swapped-argument input is not a compiler ARG": Return 0
            ' The common contract stores THIS separately from caller-supplied
            ' formals. Its exact selected identity is not an absent argument.
            If .SymbolId > 0 AndAlso .SymbolId = _
               ContractSymbols(ActualProcedureId).ReceiverParameterId Then
                ArgumentId = .RightId
                Continue Do
            End If
            Dim As LongInt Slot = SwappedArgumentsParameterSlot( _
                ActualProcedureId, .SymbolId, WorkLeft, FailureText)
            If Len(FailureText) Then Return 0
            If Slot = 0 Then
                FailureText = "swapped-argument selected formal is unavailable (call " + _
                    LTrim(Str(CallId)) + ", procedure " + LTrim(Str(ActualProcedureId)) + _
                    ", formal " + LTrim(Str(.SymbolId)) + ")"
                Return 0
            End If
            Dim As LongInt Ordinal = ContractParameters(Slot - 1).Ordinal - ReceiverOffset
            Dim As LongInt FormalId = .SymbolId
            Dim As String ModeText = ContractParameters(Slot - 1).ModeText
            If ReceiverOffset AndAlso Ordinal >= 0 Then
                If Ordinal >= Count OrElse SourceSlots(Ordinal) = 0 Then
                    FailureText = "swapped-argument static formal mapping is unavailable"
                    Return 0
                End If
                FormalId = ContractParameters(SourceSlots(Ordinal) - 1).SymbolId
                ModeText = ContractParameters(SourceSlots(Ordinal) - 1).ModeText
            End If
            If Ordinal >= 0 AndAlso ModeText <> "vararg" Then
                If Ordinal >= Count OrElse Evidence(Ordinal).Present Then
                    FailureText = "swapped-argument ordinal is invalid or repeated"
                    Return 0
                End If
                Dim As LongInt DefaultRow = Schema27Find("K", "node", _
                    LTrim(Str(ArgumentId)), "default-argument")
                If Schema27Number(DefaultRow, 4) = 0 Then
                    If SwappedArgumentsReadEvidence(ArgumentId, FormalId, _
                       Evidence(Ordinal), WorkLeft, FailureText) = 0 Then Return 0
                End If
            End If
            ArgumentId = .RightId
        End With
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Atomic rule pass
' -------------------------------------------------------------------------

Sub RunSwappedArgumentChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled(SWAPPED_ARGUMENTS_RULE_ID, "api") = 0 Then Exit Sub
    Dim As String FailureText
    If CompilerConstructMetricsAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then
        FailureText = "swapped arguments require complete compiler interfaces"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            Dim As String ModuleId = LTrim(Str(ModuleOrdinal))
            If Schema27Value(Schema27Find("CAP", ModuleId, _
               "lowered-ast"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", ModuleId, _
               "selected-call-argument-inputs"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", ModuleId, _
               "source-call-bindings"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", ModuleId, _
               "typed-source-expressions"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", ModuleId, _
               "procedure-typing-inputs"), 3) <> "available" Then
                FailureText = "swapped-argument call typing is unavailable"
                Exit For
            End If
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As ParameterApiIndex Context
    Dim As LongInt WorkLeft = SWAPPED_ARGUMENTS_WORK_LIMIT, PendingCount
    If SemanticVerifySourceInputs(WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    If IndexParameterApis(Context, 0, WorkLeft, FailureText, -1) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt Bindings()
    ReDim Bindings(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "swapped-argument relationship budget exceeded": Exit Do
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "binding" AndAlso _
           Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            If NodeId < 1 OrElse NodeId > UBound(Bindings) OrElse _
               Bindings(NodeId) <> 0 Then
                FailureText = "swapped-argument call binding is invalid or repeated"
                Exit Do
            End If
            Bindings(NodeId) = Schema27Number(RowIndex, 4)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As FormalSpanFinding Pending(), Site
    Dim As String Messages()
    ReDim Pending(0 To 31): ReDim Messages(0 To 31)
    For CallId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "swapped-argument call budget exceeded": Exit For
        If Len(FailureText) Then Exit For
        With ContractNodes(CallId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
            Dim As LongInt ProcedureId
            Select Case .CallKind
            Case "direct": ProcedureId = .SymbolId
            Case "virtual": ProcedureId = .StaticTargetId
            Case Else: Continue For
            End Select
            If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then
                FailureText = "swapped-argument selected target is invalid": Exit For
            End If
            If ContractSymbols(ProcedureId).ClassId <> _
               FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
               ContractSymbols(ProcedureId).ExplicitCount < 2 Then Continue For
            Dim As SwappedArgumentEvidence Arguments()
            If SwappedArgumentsCollect(CallId, ProcedureId, Arguments(), _
               WorkLeft, FailureText) = 0 Then Exit For
            Dim As UByte UsedRight()
            ReDim UsedRight(0 To UBound(Arguments))
            For Ordinal As LongInt = 1 To UBound(Arguments) - 1
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "swapped-argument pair budget exceeded": Exit For
                If Arguments(Ordinal - 1).Present = 0 OrElse _
                   Arguments(Ordinal).Present = 0 OrElse UsedRight(Ordinal) Then Continue For
                If SwappedArgumentsCandidateConversion( _
                   Arguments(Ordinal - 1).FromDtype, _
                   Arguments(Ordinal - 1).FromSubtype, _
                   Arguments(Ordinal - 1).ToDtype, _
                   Arguments(Ordinal - 1).ToSubtype, _
                   Arguments(Ordinal - 1).ConversionKind) = 0 OrElse _
                   SwappedArgumentsCandidateConversion( _
                   Arguments(Ordinal).FromDtype, _
                   Arguments(Ordinal).FromSubtype, _
                   Arguments(Ordinal).ToDtype, _
                   Arguments(Ordinal).ToSubtype, _
                   Arguments(Ordinal).ConversionKind) = 0 OrElse _
                   SwappedArgumentsPotentialPair(Arguments(Ordinal - 1), _
                   Arguments(Ordinal)) = 0 Then Continue For
                Dim As Integer SiteStatus = CallApiCallSite(RootPath, CallId, _
                    Bindings(), Site, FailureText)
                If SiteStatus = 0 Then Exit For
                If SiteStatus > 0 Then Continue For
                If PendingCount > UBound(Pending) Then
                    Dim As LongInt Capacity = (UBound(Pending) + 1) * 2
                    ReDim Preserve Pending(0 To Capacity - 1)
                    ReDim Preserve Messages(0 To Capacity - 1)
                End If
                Pending(PendingCount) = Site
                Messages(PendingCount) = "Adjacent arguments require implicit conversions from " + _
                    SwappedArgumentsTypeName(Arguments(Ordinal - 1).FromDtype, _
                    Arguments(Ordinal - 1).FromSubtype) + " to " + _
                    SwappedArgumentsTypeName(Arguments(Ordinal - 1).ToDtype, _
                    Arguments(Ordinal - 1).ToSubtype) + " and from " + _
                    SwappedArgumentsTypeName(Arguments(Ordinal).FromDtype, _
                    Arguments(Ordinal).FromSubtype) + " to " + _
                    SwappedArgumentsTypeName(Arguments(Ordinal).ToDtype, _
                    Arguments(Ordinal).ToSubtype) + _
                    "; their selected types fit the opposite formal slots. " + _
                    "Review whether the arguments were swapped."
                PendingCount += 1: UsedRight(Ordinal) = 1
            Next Ordinal
        End With
    Next CallId
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            If PlanFindingPublication(Pending(Slot).Path, _
               Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
               SWAPPED_ARGUMENTS_RULE_ID, Messages(Slot)) = 0 Then Exit For
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: swapped-argument publication budget exceeded for " + RootPath
            Exit Sub
        End If
    End If
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, _
            Pending(Slot).ColumnNumber, SWAPPED_ARGUMENTS_RULE_ID, _
            Messages(Slot), "api"
    Next Slot
End Sub

#EndIf
' end of fb_linter_swapped_arguments.bi
