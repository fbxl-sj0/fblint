' Project: fb-linter derived-value slicing checks
' File: fb_linter_slicing_rules.bi
' Purpose: Detect derived UDT values copied into base UDT storage.
' Responsibilities: Prove inheritance, copy boundaries, discarded state and
' discarded overrides from compiler-owned semantic identities.
' This file intentionally does NOT infer types from names, inspect pointers or
' ByRef transfers, or rewrite procedure contracts and storage declarations.
#Ifndef FB_LINTER_SLICING_RULES_BI
#Define FB_LINTER_SLICING_RULES_BI

Const SLICING_RULE_ID As String = "FBL-UDT-002"
Const SLICING_RULE_CATEGORY As String = "udt"

Const SLICING_FINDING_LIMIT As LongInt = 4096
Const SLICING_OVERRIDE_NAME_LIMIT As Integer = 4

Type SlicingFinding
    Origin As SemanticExpressionOrigin
    DerivedTypeId As LongInt
    BaseTypeId As LongInt
    ExtraBytes As LongInt
    OverrideCount As LongInt
    OverrideNames As String
End Type

' -------------------------------------------------------------------------
' Canonical UDT ancestry and discarded behavior
' -------------------------------------------------------------------------

Function SlicingTypeSupported(ByVal TypeId As LongInt) As Integer
    If TypeId < 1 OrElse TypeId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(TypeId)
        Return (.ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT AndAlso _
            .OriginText = "source" AndAlso .IsUnion = 0 AndAlso _
            .ElementBytes >= 0 AndAlso ObjectInitializationLayoutFinal(TypeId))
    End With
End Function

Function SlicingIsSameOrDerived(ByVal DerivedTypeId As LongInt, _
    ByVal BaseTypeId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef Valid As Integer) As Integer

    Valid = -1
    If SlicingTypeSupported(DerivedTypeId) = 0 OrElse _
       SlicingTypeSupported(BaseTypeId) = 0 Then Valid = 0: Return 0
    Dim As LongInt CurrentId = DerivedTypeId
    Dim As Integer Depth
    Do While CurrentId > 0
        WorkLeft -= 1
        Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse _
           CurrentId > UBound(ContractSymbols) Then Valid = 0: Return 0
        If CurrentId = BaseTypeId Then Return -1
        Dim As LongInt NextId = ContractSymbols(CurrentId).BaseTypeId
        If NextId = CurrentId Then Valid = 0: Return 0
        If NextId > 0 AndAlso SlicingTypeSupported(NextId) = 0 Then _
            Valid = 0: Return 0
        CurrentId = NextId
    Loop
    Return 0
End Function

Function SlicingTypeOnDiscardedPath(ByVal OwnerTypeId As LongInt, _
    ByVal DerivedTypeId As LongInt, ByVal BaseTypeId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef Valid As Integer) As Integer

    Valid = -1
    Dim As LongInt CurrentId = DerivedTypeId
    Dim As Integer Depth
    Do While CurrentId > 0 AndAlso CurrentId <> BaseTypeId
        WorkLeft -= 1
        Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse _
           CurrentId > UBound(ContractSymbols) Then Valid = 0: Return 0
        If CurrentId = OwnerTypeId Then Return -1
        Dim As LongInt NextId = ContractSymbols(CurrentId).BaseTypeId
        If NextId = CurrentId Then Valid = 0: Return 0
        CurrentId = NextId
    Loop
    Return 0
End Function

Function SlicingOverrideSummary(ByVal DerivedTypeId As LongInt, _
    ByVal BaseTypeId As LongInt, ByRef NameText As String, _
    ByRef WorkLeft As LongInt, ByRef Valid As Integer) As LongInt

    NameText = ""
    Valid = -1
    Dim As LongInt Count
    For ProcedureId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Valid = 0: Return 0
        With ContractSymbols(ProcedureId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
               .OverrideId < 1 Then Continue For
            Dim As Integer PathValid
            If SlicingTypeOnDiscardedPath(.OwnerId, DerivedTypeId, BaseTypeId, _
               WorkLeft, PathValid) = 0 Then
                If PathValid = 0 Then Valid = 0: Return 0
                Continue For
            End If
            If .OverrideId > UBound(ContractSymbols) Then Valid = 0: Return 0
            Dim As LongInt OverriddenOwner = ContractSymbols(.OverrideId).OwnerId
            Dim As Integer BaseValid
            If SlicingIsSameOrDerived(BaseTypeId, OverriddenOwner, WorkLeft, _
               BaseValid) = 0 Then
                If BaseValid = 0 Then Valid = 0: Return 0
                Continue For
            End If
            Count += 1
            If Count <= SLICING_OVERRIDE_NAME_LIMIT Then
                If Len(NameText) > 0 Then NameText += ", "
                NameText += .NameText
            End If
        End With
    Next ProcedureId
    Return Count
End Function

' -------------------------------------------------------------------------
' Finding staging
' -------------------------------------------------------------------------

Function SlicingStage(ByRef Fact As SemanticExpressionFact, _
    ByVal BaseTypeId As LongInt, Pending() As SlicingFinding, _
    ByRef PendingCount As LongInt, SeenKeys() As String, _
    ByRef SeenCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    If SemanticExpressionLive(Fact) = 0 OrElse Fact.PointerDepth <> 0 OrElse _
       Fact.Primitive <> "type" OrElse Fact.SubtypeId < 1 OrElse _
       BaseTypeId < 1 OrElse Fact.SubtypeId = BaseTypeId Then Return -1

    Dim As Integer AncestryValid
    If SlicingIsSameOrDerived(Fact.SubtypeId, BaseTypeId, WorkLeft, _
       AncestryValid) = 0 Then
        If AncestryValid = 0 Then FailureText = "UDT ancestry is incomplete": Return 0
        Return -1
    End If

    Dim As LongInt ExtraBytes = ContractSymbols(Fact.SubtypeId).ElementBytes - _
        ContractSymbols(BaseTypeId).ElementBytes
    If ExtraBytes < 0 Then FailureText = "derived UDT layout is inconsistent": Return 0
    Dim As String OverrideNames
    Dim As Integer OverrideValid
    Dim As LongInt OverrideCount = SlicingOverrideSummary(Fact.SubtypeId, _
        BaseTypeId, OverrideNames, WorkLeft, OverrideValid)
    If OverrideValid = 0 Then FailureText = "override ancestry is incomplete": Return 0
    If ExtraBytes = 0 AndAlso OverrideCount = 0 Then Return -1

    Dim As String KeyText = LTrim(Str(Fact.Identity)) + ":" + _
        LTrim(Str(BaseTypeId))
    For Slot As LongInt = 0 To SeenCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "slicing deduplication budget exceeded": Return 0
        If SeenKeys(Slot) = KeyText Then Return -1
    Next Slot
    If SeenCount > UBound(SeenKeys) Then
        Dim As LongInt NewSize = (UBound(SeenKeys) + 1) * 2
        If NewSize > SLICING_FINDING_LIMIT Then NewSize = SLICING_FINDING_LIMIT
        If SeenCount >= NewSize Then FailureText = "slicing finding limit exceeded": Return 0
        ReDim Preserve SeenKeys(0 To NewSize - 1)
    End If

    Dim As SemanticExpressionOrigin Origin
    If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 OrElse _
       Origin.LineNumber < 1 OrElse _
       Origin.LineNumber > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       Origin.ColumnNumber < 1 OrElse _
       Origin.ColumnNumber > CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "slicing source location is incomplete"
        Return 0
    End If
    If PendingCount > UBound(Pending) Then
        Dim As LongInt NewSize = (UBound(Pending) + 1) * 2
        If NewSize > SLICING_FINDING_LIMIT Then NewSize = SLICING_FINDING_LIMIT
        If PendingCount >= NewSize Then FailureText = "slicing finding limit exceeded": Return 0
        ReDim Preserve Pending(0 To NewSize - 1)
    End If
    SeenKeys(SeenCount) = KeyText
    SeenCount += 1
    With Pending(PendingCount)
        .Origin = Origin
        .DerivedTypeId = Fact.SubtypeId
        .BaseTypeId = BaseTypeId
        .ExtraBytes = ExtraBytes
        .OverrideCount = OverrideCount
        .OverrideNames = OverrideNames
    End With
    PendingCount += 1
    Return -1
End Function

' -------------------------------------------------------------------------
' Compiler-selected copy boundaries
' -------------------------------------------------------------------------

Function SlicingIndexFormals(FormalModes() As UByte, _
    FormalOwners() As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    ReDim FormalModes(0 To UBound(ContractSymbols))
    ReDim FormalOwners(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("G")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "formal indexing budget exceeded": Return 0
        Dim As LongInt ProcedureId = Schema27Number(RowIndex, 1)
        Dim As LongInt FormalId = Schema27Number(RowIndex, 2)
        If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) OrElse _
           FormalId < 1 OrElse FormalId > UBound(ContractSymbols) Then _
            FailureText = "formal ownership is inconsistent": Return 0
        Dim As String ModeText = Schema27Value(RowIndex, 4)
        Dim As UByte ModeCode
        Select Case ModeText
        Case "byval": ModeCode = 1
        Case "byref": ModeCode = 2
        Case "vararg": ModeCode = 3
        Case "bydesc": ModeCode = 4
        Case Else: FailureText = "formal mode is unsupported": Return 0
        End Select
        If FormalOwners(FormalId) = 0 Then
            FormalOwners(FormalId) = ProcedureId
            FormalModes(FormalId) = ModeCode
        ElseIf FormalOwners(FormalId) <> ProcedureId OrElse _
               FormalModes(FormalId) <> ModeCode Then
            FailureText = "formal ownership is inconsistent": Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function SlicingAnalyzeAssignments(Pending() As SlicingFinding, _
    ByRef PendingCount As LongInt, SeenKeys() As String, _
    ByRef SeenCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As AssignmentInput AssignmentInputs()
    Dim As LongInt AssignmentCount
    If IndexAssignmentInputs(AssignmentInputs(), AssignmentCount, _
       WorkLeft) = 0 Then FailureText = "assignment inputs are incomplete": Return 0

    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "assignment scan budget exceeded": Return 0
        Dim As String IdentityText = Schema27Value(RowIndex, 1)
        If Schema27Find("K", "expression", IdentityText, _
           "source-assignment-symbol") > 0 Then
            Dim As SemanticExpressionFact Fact
            Dim As SemanticSourceAssignment Assignment
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 OrElse _
               SemanticExpressionSourceAssignment(Fact, Assignment) = 0 Then _
                FailureText = "source assignment is incomplete": Return 0
            If Assignment.Kind = "assignment" OrElse Assignment.Kind = "initializer" Then
                Dim As LongInt TargetId = Assignment.NamedSymbolId
                If TargetId < 1 OrElse TargetId > UBound(ContractSymbols) Then _
                    FailureText = "assignment target identity is invalid": Return 0
                If SlicingStage(Fact, ContractSymbols(TargetId).SubTypeId, _
                   Pending(), PendingCount, SeenKeys(), SeenCount, WorkLeft, _
                   FailureText) = 0 Then Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function SlicingAnalyzeArguments(FormalModes() As UByte, _
    FormalOwners() As LongInt, Pending() As SlicingFinding, _
    ByRef PendingCount As LongInt, SeenKeys() As String, _
    ByRef SeenCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "argument scan budget exceeded": Return 0
        If ContractNodes(NodeId).ClassId <> 22 Then Continue For
        Dim As LongInt FormalId = ContractNodes(NodeId).SymbolId
        If FormalId < 1 OrElse FormalId > UBound(FormalModes) OrElse _
           FormalModes(FormalId) <> 1 Then Continue For
        Dim As LongInt ProcedureId = FormalOwners(FormalId)
        Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
        If ProcedureId < 1 OrElse ParentId < 1 OrElse _
           ParentId > UBound(ContractNodes) OrElse _
           ContractNodes(ParentId).ClassId <> 9 OrElse _
           ContractNodes(ParentId).CallKind <> "direct" OrElse _
           ContractNodes(ParentId).SymbolId <> ProcedureId Then Continue For
        If ContractSymbols(ProcedureId).OriginText <> "source" OrElse _
           ContractSymbols(ProcedureId).ProcedureKind = "constructor" Then Continue For
        Dim As LongInt BaseTypeId = ContractSymbols(FormalId).SubTypeId
        If BaseTypeId < 1 Then Continue For
        Dim As SemanticExpressionFact Fact
        If SemanticCallArgumentInput(NodeId, Fact) = 0 Then _
            FailureText = "selected call argument is incomplete": Return 0
        If SlicingStage(Fact, BaseTypeId, Pending(), PendingCount, _
           SeenKeys(), SeenCount, WorkLeft, FailureText) = 0 Then Return 0
    Next NodeId
    Return -1
End Function

Function SlicingAnalyzeReturns(Pending() As SlicingFinding, _
    ByRef PendingCount As LongInt, SeenKeys() As String, _
    ByRef SeenCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As FunctionResultInput Inputs()
    If IndexFunctionResultInputs(Inputs()) = 0 Then _
        FailureText = "function result inputs are incomplete": Return 0
    For RowIndex As LongInt = 1 To UBound(Inputs)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "result scan budget exceeded": Return 0
        With Inputs(RowIndex)
            If .PropertyRow = 0 OrElse .ReferenceForm <> "value" OrElse _
               .ExpressionId < 1 Then Continue For
            If .ProcedureId < 1 OrElse .ProcedureId > UBound(ContractSymbols) Then _
                FailureText = "result procedure identity is invalid": Return 0
            Dim As SemanticExpressionFact Fact
            If SemanticExpressionRead(.ExpressionId, Fact) = 0 Then _
                FailureText = "result expression is incomplete": Return 0
            If SlicingStage(Fact, ContractSymbols(.ProcedureId).SubTypeId, _
               Pending(), PendingCount, SeenKeys(), SeenCount, WorkLeft, _
               FailureText) = 0 Then Return 0
        End With
    Next RowIndex
    Return -1
End Function

' -------------------------------------------------------------------------
' Atomic entry point
' -------------------------------------------------------------------------

Sub RunSlicingChecks(ByRef RootPath As String)
    If SelectedRuleCount = 0 OrElse Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled(SLICING_RULE_ID, SLICING_RULE_CATEGORY) = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub

    Dim As LongInt WorkLeft = FormalSpanWorkBudget()
    Dim As String FailureText
    Dim As UByte FormalModes()
    Dim As LongInt FormalOwners()
    Dim As SlicingFinding Pending(0 To 15)
    Dim As String SeenKeys(0 To 15)
    Dim As LongInt PendingCount, SeenCount
    If SlicingIndexFormals(FormalModes(), FormalOwners(), WorkLeft, _
       FailureText) = 0 OrElse _
       SlicingAnalyzeAssignments(Pending(), PendingCount, SeenKeys(), _
           SeenCount, WorkLeft, FailureText) = 0 OrElse _
       SlicingAnalyzeArguments(FormalModes(), FormalOwners(), Pending(), _
           PendingCount, SeenKeys(), SeenCount, WorkLeft, FailureText) = 0 OrElse _
       SlicingAnalyzeReturns(Pending(), PendingCount, SeenKeys(), SeenCount, _
           WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "analysis budget exceeded"
        RecordAnalysisFailure "fb-linter: slicing " + FailureText + _
            " for " + RootPath
        Exit Sub
    End If

    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            Dim As String MessageText = "copying derived UDT " + _
                ContractSymbols(.DerivedTypeId).NameText + " into base UDT " + _
                ContractSymbols(.BaseTypeId).NameText + " slices"
            If .ExtraBytes > 0 Then
                MessageText += " " + LTrim(Str(.ExtraBytes)) + _
                    " byte"
                If .ExtraBytes <> 1 Then MessageText += "s"
                MessageText += " of derived state"
            End If
            If .OverrideCount > 0 Then
                If .ExtraBytes > 0 Then MessageText += " and"
                MessageText += " override"
                If .OverrideCount <> 1 Then MessageText += "s"
                MessageText += " " + .OverrideNames
                If .OverrideCount > SLICING_OVERRIDE_NAME_LIMIT Then _
                    MessageText += " and " + _
                        LTrim(Str(.OverrideCount - SLICING_OVERRIDE_NAME_LIMIT)) + _
                        " more"
            End If
            MessageText += ". Pass or store a pointer/ByRef value when polymorphic or derived state must survive."
            ConstantReportAt .Origin.Path, CInt(.Origin.LineNumber), _
                CInt(.Origin.ColumnNumber), SLICING_RULE_ID, MessageText, _
                SLICING_RULE_CATEGORY
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_slicing_rules.bi
