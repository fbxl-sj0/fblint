' Project: fb-linter
' File: fb_linter_dispatch_rules.bi
' Purpose: Check virtual interfaces and compiler-selected ancestor dispatch.
' Responsibilities: Skipped overrides, destructor policy and virtual near misses.
' This file intentionally does NOT infer overrides from spelling, resolve calls,
' rename methods or change object layout and destruction contracts automatically.
'
' FBC reuses an overridden slot without implicitly making the new declaration
' VIRTUAL. Therefore a slot proves a relationship, not further overridability.
' The accepted H/F/G/U/K model owns these facts. All indexes are root-local.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_DISPATCH_RULES_BI
#Define FB_LINTER_DISPATCH_RULES_BI

Const DISPATCH_MAX_WORK As LongInt = 1000000

' Charge symbol indexing and every repeated traversal to the same root-local
' budget. A truncated analysis is an operational failure, not a clean result.

' -------------------------------------------------------------------------
' Canonical member indexes and bounded ancestry
' -------------------------------------------------------------------------

Function DispatchIsVirtual(ByVal ProcedureId As LongInt) As Integer
    Return ((ContractSymbols(ProcedureId).ProcedureAttributes And _
        (FBLINT_SEMANTIC_PROC_ATTRIB_VIRTUAL Or FBLINT_SEMANTIC_PROC_ATTRIB_ABSTRACT)) <> 0)
End Function

Function DispatchNamedMethod(ByVal ProcedureId As LongInt) As Integer
    If MethodIsNamedMember(ProcedureId) = 0 Then Return 0
    With ContractSymbols(ProcedureId)
        If (.ProcedureAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_METHOD) = 0 Then Return 0
        Select Case .ProcedureKind
        Case "sub", "function", "property-get", "property-set"
            Return -1
        End Select
    End With
    Return 0
End Function

Function DispatchOverrideReaches(ByVal ProcedureId As LongInt, ByVal TargetId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer

    Dim As LongInt Visits
    Do While ProcedureId > 0
        WorkLeft -= 1
        Visits += 1
        If WorkLeft < 0 OrElse Visits > UBound(ContractSymbols) OrElse _
           ProcedureId > UBound(ContractSymbols) Then
            WorkLeft = -1
            Return 0
        End If
        ProcedureId = ContractSymbols(ProcedureId).OverrideId
        If ProcedureId = TargetId Then Return -1
    Loop
    Return 0
End Function

Function DispatchOwnerOverrides(ByVal OwnerId As LongInt, ByVal TargetId As LongInt, _
    FirstMembers() As LongInt, NextMembers() As LongInt, ByRef WorkLeft As LongInt) As Integer

    Dim As LongInt MemberId = FirstMembers(OwnerId)
    Do While MemberId > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If ContractSymbols(MemberId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
            If DispatchOverrideReaches(MemberId, TargetId, WorkLeft) Then Return -1
        End If
        MemberId = NextMembers(MemberId)
    Loop
    Return 0
End Function

Function DispatchSkippedOwner(ByVal OwnerId As LongInt, ByVal TargetId As LongInt, _
    FirstMembers() As LongInt, NextMembers() As LongInt, ByRef WorkLeft As LongInt) As LongInt

    Dim As LongInt BaseId = ContractSymbols(OwnerId).BaseTypeId
    Dim As LongInt TargetOwner = ContractSymbols(TargetId).OwnerId
    Dim As LongInt SkippedOwner, Visits
    If BaseId = TargetOwner OrElse OwnerId = TargetOwner Then Return 0
    Do While BaseId > 0
        WorkLeft -= 1
        Visits += 1
        If WorkLeft < 0 OrElse Visits > UBound(ContractSymbols) OrElse _
           BaseId > UBound(ContractSymbols) Then
            WorkLeft = -1
            Return 0
        End If
        If BaseId = TargetOwner Then Return SkippedOwner
        If SkippedOwner = 0 AndAlso _
           DispatchOwnerOverrides(BaseId, TargetId, FirstMembers(), NextMembers(), WorkLeft) Then _
            SkippedOwner = BaseId
        BaseId = ContractSymbols(BaseId).BaseTypeId
    Loop
    Return 0
End Function

Function DispatchNearestNamedOwner(ByVal OwnerId As LongInt, ByRef NameText As String, _
    FirstMembers() As LongInt, NextMembers() As LongInt, ByRef WorkLeft As LongInt) As LongInt

    Dim As LongInt MemberId, Visits
    Do While OwnerId > 0
        WorkLeft -= 1
        Visits += 1
        If WorkLeft < 0 OrElse Visits > UBound(ContractSymbols) OrElse _
           OwnerId > UBound(ContractSymbols) Then
            WorkLeft = -1
            Return 0
        End If
        MemberId = FirstMembers(OwnerId)
        Do While MemberId > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            If ContractSymbols(MemberId).NameText = NameText Then Return OwnerId
            MemberId = NextMembers(MemberId)
        Loop
        OwnerId = ContractSymbols(OwnerId).BaseTypeId
    Loop
    Return 0
End Function

Sub DispatchReportDeclaration(ByRef RootPath As String, ByVal SymbolId As LongInt, _
    ByRef RuleId As String, ByRef MessageText As String, ByRef CategoryText As String = "method")

    Dim As LongInt DeclarationIndex = MethodFirstDeclaration(SymbolId)
    If DeclarationIndex < 0 AndAlso ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
        DeclarationIndex = MethodFirstDeclaration(ContractSymbols(SymbolId).OwnerId)
        If DeclarationIndex >= 0 Then MessageText += " The finding is anchored to its owning type."
    End If
    If DeclarationIndex >= 0 Then
        ContractReport RootPath, DeclarationIndex, RuleId, CategoryText, MessageText
    Else
        MessageText += " The compiler supplied no physical declaration range."
        ContractReportAt RootPath, RootPath, 0, 0, RuleId, CategoryText, MessageText
    End If
End Sub

' -------------------------------------------------------------------------
' Direct ancestor calls and destruction interfaces
' -------------------------------------------------------------------------

Sub DispatchCheckParentCalls(ByRef RootPath As String, FirstMembers() As LongInt, _
    NextMembers() As LongInt, ByRef WorkLeft As LongInt)

    Dim As ContractStoragePath Paths(Any)
    Dim As LongInt ProcedureId, OwnerId, TargetId, ReceiverId, RootId, SkippedOwner
    Dim As String MessageText
    ReDim Paths(0 To UBound(ContractNodes)) As ContractStoragePath
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        With ContractNodes(NodeId)
            If .ClassId <> 9 OrElse .CallKind <> "direct" Then Continue For
            ProcedureId = .OwnerId
            TargetId = .SymbolId
        End With
        If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) OrElse _
           TargetId < 1 OrElse TargetId > UBound(ContractSymbols) Then Continue For
        If ContractSymbols(ProcedureId).OriginText <> "source" OrElse _
           DispatchIsVirtual(TargetId) = 0 Then Continue For
        OwnerId = ContractSymbols(ProcedureId).OwnerId
        If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Continue For
        If ContractSymbols(OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then Continue For
        ReceiverId = ContractMethodReceiver(NodeId, TargetId, WorkLeft)
        RootId = ContractStorageRoot(ReceiverId, Paths(), WorkLeft)
        If RootId < 1 OrElse RootId <> ContractSymbols(ProcedureId).ReceiverVariableId Then Continue For
        ' This.Member is another subobject, not this method's inherited This.
        If Paths(ReceiverId).NonBaseFieldCount > 0 Then Continue For
        SkippedOwner = DispatchSkippedOwner(OwnerId, TargetId, FirstMembers(), NextMembers(), WorkLeft)
        If SkippedOwner < 1 Then Continue For
        MessageText = "Direct call to " + ContractSymbols(ContractSymbols(TargetId).OwnerId).NameText + _
            "." + ContractSymbols(TargetId).NameText + " on This bypasses its override in " + _
            ContractSymbols(SkippedOwner).NameText + "; review the intended Base implementation."
        ContractReportBody RootPath, ProcedureId, "FBL-METH-004", "method", MessageText
    Next NodeId
End Sub

Sub DispatchCheckDestructors(ByRef RootPath As String, ByRef WorkLeft As LongInt)
    Dim As LongInt DestructorId
    Dim As Integer IsVirtual
    Dim As String VisibilityText, MessageText
    For TypeId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        With ContractSymbols(TypeId)
            ' Slots zero and one are FBC's housekeeping/RTTI entries, not
            ' user polymorphism. Inherited callable slots count as well.
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
               .OriginText <> "source" OrElse .VirtualTableElements <= 2 Then Continue For
            DestructorId = .DestructorId
        End With
        IsVirtual = 0
        VisibilityText = "public"
        If DestructorId > 0 AndAlso DestructorId <= UBound(ContractSymbols) Then
            IsVirtual = DispatchIsVirtual(DestructorId)
            If ContractSymbols(DestructorId).OriginText = "source" Then _
                VisibilityText = ContractSymbols(DestructorId).VisibilityText
        End If
        If (VisibilityText = "public" AndAlso IsVirtual) OrElse _
           (VisibilityText = "protected" AndAlso IsVirtual = 0) Then Continue For
        MessageText = "Polymorphic type " + ContractSymbols(TypeId).NameText + _
            " has " + VisibilityText + IIf(IsVirtual, " virtual", " nonvirtual") + _
            " destruction; review a public virtual or protected nonvirtual destructor interface."
        If DestructorId = 0 Then MessageText += " No destructor was declared."
        If VisibilityText = "private" Then MessageText += " Preserve intentional private ownership when reviewing this policy."
        DispatchReportDeclaration RootPath, TypeId, "FBL-DTOR-001", MessageText
    Next TypeId
End Sub

' -------------------------------------------------------------------------
' Near names require an actual compatible virtual interface
' -------------------------------------------------------------------------

Function DispatchNameDistance(ByRef FirstName As String, ByRef SecondName As String, _
    ByVal Limit As Integer, ByRef WorkLeft As LongInt) As Integer

    Dim As Integer Previous(0 To MAX_VIRTUAL_NEAR_MISS_DISTANCE)
    Dim As Integer Current(0 To MAX_VIRTUAL_NEAR_MISS_DISTANCE)
    Dim As Integer FirstLength = Len(FirstName), SecondLength = Len(SecondName)
    Dim As Integer Cost, Best, RowMinimum
    If FirstLength > MAX_VIRTUAL_NEAR_MISS_DISTANCE OrElse _
       SecondLength > MAX_VIRTUAL_NEAR_MISS_DISTANCE OrElse _
       Abs(FirstLength - SecondLength) > Limit Then Return Limit + 1
    For ColumnNumber As Integer = 0 To SecondLength
        Previous(ColumnNumber) = ColumnNumber
    Next ColumnNumber
    For RowNumber As Integer = 1 To FirstLength
        Current(0) = RowNumber
        RowMinimum = RowNumber
        For ColumnNumber As Integer = 1 To SecondLength
            WorkLeft -= 1
            If WorkLeft < 0 Then Return Limit + 1
            Cost = IIf(Asc(FirstName, RowNumber) = Asc(SecondName, ColumnNumber), 0, 1)
            Best = Previous(ColumnNumber - 1) + Cost
            If Previous(ColumnNumber) + 1 < Best Then Best = Previous(ColumnNumber) + 1
            If Current(ColumnNumber - 1) + 1 < Best Then Best = Current(ColumnNumber - 1) + 1
            Current(ColumnNumber) = Best
            If Best < RowMinimum Then RowMinimum = Best
        Next ColumnNumber
        If RowMinimum > Limit Then Return Limit + 1
        For ColumnNumber As Integer = 0 To SecondLength
            Previous(ColumnNumber) = Current(ColumnNumber)
        Next ColumnNumber
    Next RowNumber
    Return Previous(SecondLength)
End Function

Function DispatchParameterAt(ByVal ProcedureId As LongInt, ByVal Ordinal As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt

    Dim As LongInt SlotIndex = ContractSymbols(ProcedureId).FirstParameter - 1
    Do While SlotIndex >= 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse SlotIndex >= ContractParameterCount Then
            WorkLeft = -1
            Return -1
        End If
        If ContractParameters(SlotIndex).Ordinal = Ordinal Then Return SlotIndex
        SlotIndex = ContractParameters(SlotIndex).NextParameter - 1
    Loop
    Return -1
End Function

Function DispatchReturnTypesAgree(ByVal DerivedId As LongInt, ByVal BaseId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer

    Dim As LongInt DerivedType = ContractSymbols(DerivedId).DataTypeId
    Dim As LongInt BaseType = ContractSymbols(BaseId).DataTypeId
    Dim As LongInt DerivedOwner = ContractSymbols(DerivedId).SubTypeId
    Dim As LongInt BaseOwner = ContractSymbols(BaseId).SubTypeId
    Dim As LongInt ConstQualifier
    If ContractSymbols(DerivedId).ReturnByRef <> ContractSymbols(BaseId).ReturnByRef Then Return 0
    If DerivedType = BaseType AndAlso DerivedOwner = BaseOwner Then Return -1
    ' Only one-level UDT pointers or ByRef UDT results can be covariant.
    ' Ordinary values, scalar pointers and additional pointer levels are not.
    If ((DerivedType And &H1FF) <> 52 OrElse (BaseType And &H1FF) <> 52) AndAlso _
       (ContractSymbols(DerivedId).ReturnByRef = 0 OrElse _
        (DerivedType And &H1FF) <> 20 OrElse (BaseType And &H1FF) <> 20) Then Return 0
    ' Const applies at level zero for ByRef UDTs and level one for pointees.
    ' A result may remove that qualifier, but it must not add constness that
    ' a mutable base interface does not promise. Other qualifiers stay exact.
    ConstQualifier = FBLINT_SEMANTIC_DATATYPE_CONST
    If (DerivedType And &H1FF) = 52 Then ConstQualifier Shl= 1
    If (DerivedType And Not ConstQualifier) <> (BaseType And Not ConstQualifier) OrElse _
       ((DerivedType And ConstQualifier) <> 0 AndAlso (BaseType And ConstQualifier) = 0) Then Return 0
    Do While DerivedOwner > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse DerivedOwner > UBound(ContractSymbols) Then
            WorkLeft = -1
            Return 0
        End If
        If DerivedOwner = BaseOwner Then Return -1
        DerivedOwner = ContractSymbols(DerivedOwner).BaseTypeId
    Loop
    Return 0
End Function

Function DispatchCallingConventionsAgree(ByRef DerivedMode As String, ByRef BaseMode As String) As Integer
    If DerivedMode = BaseMode Then Return -1
    ' FBC symbAreProcModesEqual(): these differ only in external name mangling,
    ' not in the virtual/procedure-pointer calling interface.
    Return ((DerivedMode = "stdcall" OrElse DerivedMode = "stdcall-ms") AndAlso _
        (BaseMode = "stdcall" OrElse BaseMode = "stdcall-ms"))
End Function

Function DispatchSignaturesAgree(ByVal DerivedId As LongInt, ByVal BaseId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer

    Dim As LongInt DerivedSlot, BaseSlot, DerivedParameter, BaseParameter
    Dim As LongInt DerivedType, BaseType
    With ContractSymbols(DerivedId)
        If .ProcedureKind <> ContractSymbols(BaseId).ProcedureKind OrElse _
           .ExplicitCount <> ContractSymbols(BaseId).ExplicitCount OrElse _
           DispatchCallingConventionsAgree(.CallingConvention, ContractSymbols(BaseId).CallingConvention) = 0 OrElse _
           ((.Attributes Xor ContractSymbols(BaseId).Attributes) And METHOD_SYMBOL_ATTRIB_CONST) <> 0 Then Return 0
    End With
    If DispatchReturnTypesAgree(DerivedId, BaseId, WorkLeft) = 0 Then Return 0
    For Ordinal As LongInt = 0 To ContractSymbols(DerivedId).ExplicitCount - 1
        DerivedSlot = DispatchParameterAt(DerivedId, Ordinal, WorkLeft)
        BaseSlot = DispatchParameterAt(BaseId, Ordinal, WorkLeft)
        If DerivedSlot < 0 OrElse BaseSlot < 0 Then Return 0
        If ContractParameters(DerivedSlot).ModeText <> ContractParameters(BaseSlot).ModeText OrElse _
           ContractParameters(DerivedSlot).DescriptorRank <> ContractParameters(BaseSlot).DescriptorRank Then Return 0
        DerivedParameter = ContractParameters(DerivedSlot).SymbolId
        BaseParameter = ContractParameters(BaseSlot).SymbolId
        If ContractSymbols(DerivedParameter).SubTypeId <> ContractSymbols(BaseParameter).SubTypeId Then Return 0
        DerivedType = ContractSymbols(DerivedParameter).DataTypeId
        BaseType = ContractSymbols(BaseParameter).DataTypeId
        If ContractParameters(DerivedSlot).ModeText = "byval" Then
            DerivedType And= Not FBLINT_SEMANTIC_DATATYPE_CONST
            BaseType And= Not FBLINT_SEMANTIC_DATATYPE_CONST
        End If
        If DerivedType <> BaseType Then Return 0
    Next Ordinal
    Return -1
End Function

Sub DispatchCheckNearMisses(ByRef RootPath As String, FirstMembers() As LongInt, _
    NextMembers() As LongInt, ByRef WorkLeft As LongInt)

    Dim As LongInt OwnerId, BaseOwner, CandidateId, NearestOwner
    Dim As Integer Distance
    Dim As String MessageText
    If Options.VirtualNearMissDistance = 0 Then Exit Sub
    For ProcedureId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If DispatchNamedMethod(ProcedureId) = 0 OrElse ContractSymbols(ProcedureId).OverrideId <> 0 Then Continue For
        OwnerId = ContractSymbols(ProcedureId).OwnerId
        BaseOwner = ContractSymbols(OwnerId).BaseTypeId
        Do While BaseOwner > 0
            WorkLeft -= 1
            If WorkLeft < 0 OrElse BaseOwner > UBound(ContractSymbols) Then
                WorkLeft = -1
                Exit Do
            End If
            CandidateId = FirstMembers(BaseOwner)
            Do While CandidateId > 0
                WorkLeft -= 1
                If WorkLeft < 0 Then Exit Do
                If DispatchNamedMethod(CandidateId) AndAlso DispatchIsVirtual(CandidateId) Then
                    Distance = DispatchNameDistance(ContractSymbols(ProcedureId).NameText, _
                        ContractSymbols(CandidateId).NameText, Options.VirtualNearMissDistance, WorkLeft)
                    If Distance > 0 AndAlso Distance <= Options.VirtualNearMissDistance Then
                        NearestOwner = DispatchNearestNamedOwner(ContractSymbols(OwnerId).BaseTypeId, _
                            ContractSymbols(CandidateId).NameText, FirstMembers(), NextMembers(), WorkLeft)
                        If NearestOwner = BaseOwner AndAlso _
                           DispatchOwnerOverrides(OwnerId, CandidateId, FirstMembers(), NextMembers(), WorkLeft) = 0 AndAlso _
                           DispatchSignaturesAgree(ProcedureId, CandidateId, WorkLeft) Then
                            MessageText = ContractSymbols(OwnerId).NameText + "." + _
                                ContractSymbols(ProcedureId).NameText + " has a nearby name and compatible signature for virtual " + _
                                ContractSymbols(BaseOwner).NameText + "." + ContractSymbols(CandidateId).NameText + _
                                "; review a possible misspelled override."
                            DispatchReportDeclaration RootPath, ProcedureId, "FBL-METH-005", MessageText
                        End If
                    End If
                End If
                CandidateId = NextMembers(CandidateId)
            Loop
            If WorkLeft < 0 Then Exit Do
            BaseOwner = ContractSymbols(BaseOwner).BaseTypeId
        Loop
        If WorkLeft < 0 Then Exit For
    Next ProcedureId
End Sub

' -------------------------------------------------------------------------
' Root ownership, selected policies and independent failure gate
' -------------------------------------------------------------------------

Sub RunDispatchRuleChecks(ByRef RootPath As String)
    Dim As LongInt WorkLeft = DISPATCH_MAX_WORK
    Dim As LongInt FirstMembers(Any), NextMembers(Any), OwnerId
    If SemanticDispatchRulesEnabled() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    ' Reserve the bounded linear index sweeps separately from path exploration.
    ' Large scalar initializers do not create additional virtual call paths.
    WorkLeft += UBound(ContractNodes) + 3 * UBound(ContractSymbols)
    ContractSourceSuppressionCount = 0
    ReDim ContractSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1) As Integer
    ReDim ContractSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1) As ContractSourceSuppression
    ReDim FirstMembers(0 To UBound(ContractSymbols)) As LongInt
    ReDim NextMembers(0 To UBound(ContractSymbols)) As LongInt
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        OwnerId = ContractSymbols(SymbolId).OwnerId
        If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Continue For
        If ContractSymbols(OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then Continue For
        NextMembers(SymbolId) = FirstMembers(OwnerId)
        FirstMembers(OwnerId) = SymbolId
    Next SymbolId
    If RuleIsEnabled("FBL-METH-004", "method") Then _
        DispatchCheckParentCalls RootPath, FirstMembers(), NextMembers(), WorkLeft
    If RuleIsEnabled("FBL-DTOR-001", "method") Then DispatchCheckDestructors RootPath, WorkLeft
    If RuleIsEnabled("FBL-METH-005", "method") Then _
        DispatchCheckNearMisses RootPath, FirstMembers(), NextMembers(), WorkLeft
    If WorkLeft < 0 Then RecordAnalysisFailure _
        "fb-linter: virtual-dispatch analysis exceeded its independent work/path bound for " + RootPath
    ContractSourceSuppressionCount = 0
    Erase ContractSuppressionSources
    Erase ContractSourceSuppressions
End Sub

#EndIf
' end of fb_linter_dispatch_rules.bi
