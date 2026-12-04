' Project: fb-linter
' File: fb_linter_copy_rules.bi
' Purpose: Diagnose compiler-confirmed copy-operation hazards.
' Responsibilities: Base initialization, source writes, method effects and
' copy-LET interface policy.
' This file intentionally does NOT infer copy roles from names, resolve calls,
' change interfaces or rewrite constructor initialization automatically.
'
' H relations identify the compiler's copy constructors and LET operators.
' G relates a formal to its actual body variable. N/K retain typed storage
' and selected calls. Schema 20 has no statement coordinates for these AST
' nodes, so a proved body hazard is reported once at its constructor/operator
' header, not at an invented mutation location. All state is root-local.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_COPY_RULES_BI
#Define FB_LINTER_COPY_RULES_BI

' AST_OPOPT_ALLOCRES: without this bit GAS updates the left operand in place.
Const COPY_OPERATOR_ALLOCRES As LongInt = &H00000001
Const COPY_MAX_WORK As LongInt = 1000000


Type CopyEffectEdge
    CallerId As LongInt
    StorageId As LongInt
    NextEdge As LongInt
End Type

' -------------------------------------------------------------------------
' Typed storage paths, including immutable BYREF aliases
' -------------------------------------------------------------------------



Function CopyWriteDestination(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt

    Dim As LongInt TargetId, SlotIndex
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case 2
            Return .LeftId
        Case 3, 4
            ' The GAS frontend can lower x = x + 1 to an in-place BOP, while
            ' GCC retains ASSIGN. A branch target is not a storage write.
            If .OperatorOptionsKnown AndAlso .SymbolId = 0 AndAlso _
               (.OperatorOptions And COPY_OPERATOR_ALLOCRES) = 0 Then Return .LeftId
        Case 12
            If .MemoryOperation = "fill" OrElse .MemoryOperation = "move" OrElse _
               .MemoryOperation = "swap" Then Return .LeftId
        Case 11
            ' Scalar SWAP can lower to PUSH/assignment/POP on GAS.
            If .StackOperation = "pop" Then Return .LeftId
        Case 9
            TargetId = .SymbolId
            If TargetId < 1 OrElse TargetId > UBound(ContractSymbols) OrElse _
               .CallKind <> "runtime" Then Return 0
            ' Managed strings lower to runtime calls rather than ASSIGN.
            ' These are exact compiler-runtime identities, never user names.
            With ContractSymbols(TargetId)
                If .OriginText <> "runtime" Then Return 0
                Select Case .NameText
                Case "FB_STRASSIGN", "FB_STRCONCATASSIGN", "FB_WSTRASSIGN", _
                     "FB_WSTRASSIGNFROMA", "FB_WSTRASSIGNTOA", "FB_STRASSIGNEX"
                Case Else
                    Return 0
                End Select
            End With
            SlotIndex = ContractParameterAt(TargetId, 0)
            If SlotIndex >= 0 Then Return ContractCallArgument(NodeId, _
                ContractParameters(SlotIndex).SymbolId, WorkLeft)
        End Select
    End With
    Return 0
End Function


' -------------------------------------------------------------------------
' Compiler-owned copy roles and relevant base subobjects
' -------------------------------------------------------------------------

Function CopySourceSlot(ByVal ProcedureId As LongInt) As LongInt
    Dim As LongInt OwnerId = ContractSymbols(ProcedureId).OwnerId
    Dim As LongInt SlotIndex, ParameterId
    If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Return -1
    If ContractSymbols(ProcedureId).OriginText <> "source" Then Return -1
    With ContractSymbols(OwnerId)
        If ProcedureId <> .CopyConstructorId AndAlso ProcedureId <> .ConstCopyConstructorId AndAlso _
           ProcedureId <> .CopyAssignmentId AndAlso ProcedureId <> .ConstCopyAssignmentId Then Return -1
    End With
    If ContractSymbols(ProcedureId).ExplicitCount <> 1 Then Return -1
    SlotIndex = ContractParameterAt(ProcedureId, 0)
    If SlotIndex < 0 OrElse ContractParameters(SlotIndex).ModeText <> "byref" Then Return -1
    ParameterId = ContractParameters(SlotIndex).SymbolId
    If ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) Then Return -1
    If (ContractSymbols(ParameterId).DataTypeId And &H1FF) <> 20 OrElse _
       ContractSymbols(ParameterId).SubTypeId <> OwnerId Then Return -1
    Return SlotIndex
End Function

Function CopySourceVariable(ByVal ProcedureId As LongInt) As LongInt
    Dim As LongInt SlotIndex = CopySourceSlot(ProcedureId)
    If SlotIndex < 0 Then Return 0
    Return ContractParameters(SlotIndex).VariableId
End Function

Function CopyBaseHasState(ByVal TypeId As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt FieldId, VisitedCount
    Do While TypeId > 0
        WorkLeft -= 1
        VisitedCount += 1
        If WorkLeft < 0 OrElse VisitedCount > UBound(ContractSymbols) OrElse _
           TypeId > UBound(ContractSymbols) Then
            WorkLeft = -1
            Return 0
        End If
        FieldId = ContractSymbols(TypeId).FirstField
        Do While FieldId > 0
            WorkLeft -= 1
            If WorkLeft < 0 OrElse FieldId > UBound(ContractSymbols) Then
                WorkLeft = -1
                Return 0
            End If
            If ContractSymbols(FieldId).OriginText = "source" Then Return -1
            FieldId = ContractSymbols(FieldId).NextField
        Loop
        TypeId = ContractSymbols(TypeId).BaseTypeId
    Loop
    Return 0
End Function

Function CopyBaseIsPrivate(ByVal BaseId As LongInt) As Integer
    Dim As LongInt ConstructorId
    For ConstVersion As Integer = 0 To 1
        ConstructorId = ContractSymbols(BaseId).CopyConstructorId
        If ConstVersion Then ConstructorId = ContractSymbols(BaseId).ConstCopyConstructorId
        If ConstructorId > 0 AndAlso ConstructorId <= UBound(ContractSymbols) Then
            ' FBC gives synthesized copy members INTERNAL and PRIVATE even
            ' when source copying is permitted. Only a user-private contract
            ' is evidence that recommending BASE(source) would be inappropriate.
            If ContractSymbols(ConstructorId).OriginText = "source" AndAlso _
               ContractSymbols(ConstructorId).VisibilityText = "private" Then Return -1
        End If
    Next ConstVersion
    Return 0
End Function

Function CopyDefaultsBase(ByVal ProcedureId As LongInt, ByVal NodeId As LongInt, _
    Paths() As ContractStoragePath, ByRef WorkLeft As LongInt) As Integer

    Dim As LongInt OwnerId = ContractSymbols(ProcedureId).OwnerId
    Dim As LongInt BaseId, DestinationId, TargetId, RootId, FieldId
    Dim As LongInt DefaultId
    If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) OrElse _
       ContractSymbols(ProcedureId).ProcedureKind <> "constructor" Then Return 0
    BaseId = ContractSymbols(OwnerId).BaseTypeId
    If BaseId < 1 OrElse BaseId > UBound(ContractSymbols) Then Return 0
    DefaultId = ContractSymbols(BaseId).DefaultConstructorId
    With ContractNodes(NodeId)
        If .ClassId = 9 AndAlso DefaultId > 0 AndAlso .SymbolId = DefaultId Then
            TargetId = ContractSymbols(DefaultId).ReceiverParameterId
            If TargetId > 0 Then DestinationId = ContractCallArgument(NodeId, TargetId, WorkLeft)
        ElseIf .ClassId = 12 AndAlso DefaultId = 0 AndAlso .IsZeroFill AndAlso .FillByte = 0 Then
            DestinationId = .LeftId
        Else
            Return 0
        End If
    End With
    RootId = ContractStorageRoot(DestinationId, Paths(), WorkLeft)
    If RootId = 0 OrElse RootId <> ContractSymbols(ProcedureId).ReceiverVariableId Then Return 0
    FieldId = Paths(DestinationId).BaseFieldId
    If FieldId > 0 Then
        Return (ContractSymbols(FieldId).OwnerId = OwnerId AndAlso _
            ContractSymbols(FieldId).SubTypeId = BaseId)
    End If
    ' A trivial base may be cleared with the whole instance. FBC lays its
    ' base at offset zero; the retained byte count must cover that subobject.
    Return (ContractNodes(NodeId).ClassId = 12 AndAlso _
        Paths(DestinationId).FieldCount = 0 AndAlso _
        ContractNodes(NodeId).MemoryBytes >= ContractSymbols(BaseId).ElementBytes AndAlso _
        ContractSymbols(BaseId).ElementBytes > 0)
End Function

' -------------------------------------------------------------------------
' Stable reporting and bounded receiver-effect propagation
' -------------------------------------------------------------------------


Sub CopyCheckSignatures(ByRef FilePath As String)
    Dim As LongInt OwnerId, SlotIndex, ParameterId, DeclarationIndex
    Dim As String MessageText, PolicyText
    If (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse _
       RuleIsEnabled("FBL-CTOR-003", "ctor") = 0 Then Exit Sub
    For ProcedureId As LongInt = 1 To UBound(ContractSymbols)
        If ContractSymbols(ProcedureId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           ContractSymbols(ProcedureId).ProcedureKind <> "operator" OrElse _
           ContractSymbols(ProcedureId).OperatorText <> "assign" OrElse _
           ContractSymbols(ProcedureId).VisibilityText = "private" Then Continue For
        SlotIndex = CopySourceSlot(ProcedureId)
        If SlotIndex < 0 Then Continue For
        ParameterId = ContractParameters(SlotIndex).SymbolId
        PolicyText = ""
        If (ContractSymbols(ParameterId).DataTypeId And FBLINT_SEMANTIC_DATATYPE_CONST) = 0 Then _
            PolicyText = "a Const ByRef source"
        With ContractSymbols(ProcedureId)
            If (.Attributes And METHOD_SYMBOL_ATTRIB_CONST) <> 0 Then
                If Len(PolicyText) > 0 Then PolicyText += ", "
                PolicyText += "a non-Const receiver"
            End If
            If (.ProcedureAttributes And (FBLINT_SEMANTIC_PROC_ATTRIB_VIRTUAL Or _
                FBLINT_SEMANTIC_PROC_ATTRIB_ABSTRACT)) <> 0 Then
                If Len(PolicyText) > 0 Then PolicyText += ", "
                PolicyText += "non-virtual dispatch"
            End If
        End With
        If Len(PolicyText) = 0 Then Continue For
        MessageText = "Copy LET interface policy prefers " + PolicyText + _
            "; review intentional transfer/dispatch contracts and existing callers before changing this interface."
        If ContractSymbols(ProcedureId).BodyStartLine > 0 Then
            ContractReportBody FilePath, ProcedureId, "FBL-CTOR-003", "ctor", MessageText
        Else
            ' A declaration-only interface still has a compiler-owned formal
            ' site. It does not need an invented definition or a body variable.
            DeclarationIndex = ContractSymbols(ParameterId).FirstDeclaration - 1
            If DeclarationIndex >= 0 AndAlso DeclarationIndex < ContractDeclarationCount Then
                With ContractDeclarations(DeclarationIndex)
                    ContractReportAt FilePath, .SourcePath, .LineNumber, 0, _
                        "FBL-CTOR-003", "ctor", MessageText
                End With
            End If
        End If
    Next ProcedureId
End Sub

Sub RunCopyRuleChecks(ByRef FilePath As String)
    Dim As LongInt WorkLeft = COPY_MAX_WORK
    Dim As LongInt SymbolCount, NodeCount, CopyCount, ProcedureId, SourceId
    Dim As LongInt OwnerId, NodeId, DestinationId, RootId, CalleeId
    Dim As LongInt EdgeCount, EdgeIndex, QueueRead, QueueCount, BaseId
    Dim As LongInt SourceIds(Any), EffectHeads(Any), Queue(Any)
    Dim As Integer SourceWrites(Any), ReceiverWrites(Any), DefaultBases(Any)
    Dim As ContractStoragePath Paths(Any)
    Dim As CopyEffectEdge Edges(Any)
    Dim As String MessageText

    If SemanticCopyRulesEnabled() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    ContractSourceSuppressionCount = 0
    ReDim ContractSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1) As Integer
    ReDim ContractSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1) As ContractSourceSuppression
    CopyCheckSignatures FilePath
    ' Interface policy needs no AST-effect walk when neither hazard is selected.
    If (Options.Profile <> "strict" AndAlso SelectedRuleCount = 0) OrElse _
       (RuleIsEnabled("FBL-CTOR-001", "ctor") = 0 AndAlso _
        RuleIsEnabled("FBL-CTOR-002", "ctor") = 0) Then
        ContractSourceSuppressionCount = 0
        Erase ContractSuppressionSources
        Erase ContractSourceSuppressions
        Exit Sub
    End If
    SymbolCount = UBound(ContractSymbols)
    NodeCount = UBound(ContractNodes)
    If SymbolCount < 1 OrElse NodeCount < 1 Then
        ContractSourceSuppressionCount = 0
        Erase ContractSuppressionSources
        Erase ContractSourceSuppressions
        Exit Sub
    End If
    ReDim SourceIds(0 To SymbolCount) As LongInt
    For ProcedureId = 1 To SymbolCount
        If ContractSymbols(ProcedureId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Continue For
        SourceIds(ProcedureId) = CopySourceVariable(ProcedureId)
        If SourceIds(ProcedureId) > 0 Then CopyCount += 1
    Next ProcedureId
    If CopyCount = 0 Then
        ContractSourceSuppressionCount = 0
        Erase ContractSuppressionSources
        Erase ContractSourceSuppressions
        Exit Sub
    End If
    ReDim SourceWrites(0 To SymbolCount) As Integer
    ReDim ReceiverWrites(0 To SymbolCount) As Integer
    ReDim DefaultBases(0 To SymbolCount) As Integer
    ReDim EffectHeads(0 To SymbolCount) As LongInt
    ReDim Queue(0 To SymbolCount) As LongInt
    ReDim Paths(0 To NodeCount) As ContractStoragePath
    ReDim Edges(0 To NodeCount) As CopyEffectEdge
    For NodeId = 1 To NodeCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        OwnerId = ContractNodes(NodeId).OwnerId
        If OwnerId < 1 OrElse OwnerId > SymbolCount Then Continue For
        DestinationId = CopyWriteDestination(NodeId, WorkLeft)
        RootId = ContractStorageRoot(DestinationId, Paths(), WorkLeft)
        If TraceEnabled() AndAlso SourceIds(OwnerId) > 0 AndAlso DestinationId > 0 Then
            TraceLog "copy storage: procedure=" + LTrim(Str(OwnerId)) + _
                " node=" + LTrim(Str(NodeId)) + " root=" + LTrim(Str(RootId)) + _
                " source=" + LTrim(Str(SourceIds(OwnerId)))
        End If
        If RootId > 0 Then
            If RootId = SourceIds(OwnerId) Then SourceWrites(OwnerId) = -1
            If RootId = ContractSymbols(OwnerId).ReceiverVariableId Then ReceiverWrites(OwnerId) = -1
        End If
        If ContractNodes(NodeId).ClassId = 12 AndAlso ContractNodes(NodeId).MemoryOperation = "swap" Then
            RootId = ContractStorageRoot(ContractNodes(NodeId).RightId, Paths(), WorkLeft)
            If RootId > 0 Then
                If RootId = SourceIds(OwnerId) Then SourceWrites(OwnerId) = -1
                If RootId = ContractSymbols(OwnerId).ReceiverVariableId Then ReceiverWrites(OwnerId) = -1
            End If
        End If
        If SourceIds(OwnerId) > 0 AndAlso DefaultBases(OwnerId) = 0 Then _
            DefaultBases(OwnerId) = CopyDefaultsBase(OwnerId, NodeId, Paths(), WorkLeft)
        If ContractNodes(NodeId).ClassId <> 9 Then Continue For
        DestinationId = ContractMethodReceiver(NodeId, CalleeId, WorkLeft)
        RootId = ContractStorageRoot(DestinationId, Paths(), WorkLeft)
        If RootId < 1 OrElse (RootId <> SourceIds(OwnerId) AndAlso _
            RootId <> ContractSymbols(OwnerId).ReceiverVariableId) Then Continue For
        With Edges(EdgeCount)
            .CallerId = OwnerId
            .StorageId = RootId
            .NextEdge = EffectHeads(CalleeId)
        End With
        EffectHeads(CalleeId) = EdgeCount + 1
        EdgeCount += 1
    Next NodeId

    ' A write is evidence; a non-const signature is not. Reverse call edges
    ' propagate only already-proved receiver writes. Each receiver is queued
    ' once, so recursive calls without a write do not manufacture an effect.
    For ProcedureId = 1 To SymbolCount
        If ReceiverWrites(ProcedureId) Then
            Queue(QueueCount) = ProcedureId
            QueueCount += 1
        End If
    Next ProcedureId
    Do While QueueRead < QueueCount AndAlso WorkLeft >= 0
        CalleeId = Queue(QueueRead)
        QueueRead += 1
        EdgeIndex = EffectHeads(CalleeId) - 1
        Do While EdgeIndex >= 0
            WorkLeft -= 1
            If WorkLeft < 0 OrElse EdgeIndex >= EdgeCount Then
                WorkLeft = -1
                Exit Do
            End If
            With Edges(EdgeIndex)
                OwnerId = .CallerId
                If .StorageId = SourceIds(OwnerId) Then SourceWrites(OwnerId) = -1
                If .StorageId = ContractSymbols(OwnerId).ReceiverVariableId AndAlso _
                   ReceiverWrites(OwnerId) = 0 Then
                    ReceiverWrites(OwnerId) = -1
                    Queue(QueueCount) = OwnerId
                    QueueCount += 1
                End If
                EdgeIndex = .NextEdge - 1
            End With
        Loop
    Loop
    For ProcedureId = 1 To SymbolCount
        SourceId = SourceIds(ProcedureId)
        If SourceId < 1 Then Continue For
        If SourceWrites(ProcedureId) AndAlso RuleIsEnabled("FBL-CTOR-002", "ctor") Then
            MessageText = "Compiler-confirmed copy operation writes to its ByRef source or calls a method with proved receiver writes."
            ContractReportBody FilePath, ProcedureId, "FBL-CTOR-002", "ctor", MessageText
        End If
        If DefaultBases(ProcedureId) = 0 OrElse RuleIsEnabled("FBL-CTOR-001", "ctor") = 0 Then Continue For
        OwnerId = ContractSymbols(ProcedureId).OwnerId
        BaseId = ContractSymbols(OwnerId).BaseTypeId
        If CopyBaseIsPrivate(BaseId) OrElse CopyBaseHasState(BaseId, WorkLeft) = 0 Then Continue For
        MessageText = "Compiler-confirmed copy constructor default-initializes its stateful base instead of copying it; review inherited state."
        ContractReportBody FilePath, ProcedureId, "FBL-CTOR-001", "ctor", MessageText
    Next ProcedureId
    If WorkLeft < 0 Then
        Print "fblint: copy-operation analysis exceeded its independent storage-path/work bound: " + FilePath
        OperationalErrorCount += 1
    End If
    ContractSourceSuppressionCount = 0
    Erase ContractSuppressionSources
    Erase ContractSourceSuppressions
End Sub

#EndIf
' end of fb_linter_copy_rules.bi
