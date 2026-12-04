' Project: fb-linter module storage scope policy
' File: fb_linter_global_scope.bi
' Purpose: Review module-private variables referenced by one procedure scope.
' Responsibilities: Linkage, original reference owners and declaration sites.
' This file intentionally does NOT change storage duration or prove alias safety.
#Ifndef FB_LINTER_GLOBAL_SCOPE_BI
#Define FB_LINTER_GLOBAL_SCOPE_BI

Const GLOBAL_SCOPE_WORK_LIMIT As LongInt = 64000000
Const GLOBAL_SCOPE_MEMORY_LIMIT As LongInt = 256 * 1024 * 1024
Const GLOBAL_SCOPE_SITE_LIMIT As LongInt = 100000
' FBC namespace ownership, module procedure status and storage attributes.
Const GLOBAL_SCOPE_NAMESPACE_CLASS As LongInt = 8
Const GLOBAL_SCOPE_MODULE_PROCEDURE As LongInt = &H3000
Const GLOBAL_SCOPE_STATIC_ATTRIBUTE As LongInt = &H2
Const GLOBAL_SCOPE_COMMON_ATTRIBUTE As LongInt = &H8
Const GLOBAL_SCOPE_PUBLIC_ATTRIBUTE As LongInt = &H20
Const GLOBAL_SCOPE_REFERENCE_ATTRIBUTE As LongInt = &H40000
Const GLOBAL_SCOPE_USE_BUCKETS As LongInt = 65536

Type GlobalScopeUse
    SymbolId As Long
    ProcedureId As Long
    Following As Long
End Type

Private Function GlobalScopeUseBucket(ByVal SymbolId As LongInt, ByVal ProcedureId As LongInt) As LongInt
    ' The odd multiplier mixes neighboring dense symbol/procedure IDs. A fixed
    ' power-of-two bucket table bounds overhead for empty/small models.
    Return ((SymbolId * 65599) Xor ProcedureId) Mod GLOBAL_SCOPE_USE_BUCKETS
End Function

Private Function GlobalScopeHasUse(ByVal SymbolId As LongInt, ByVal ProcedureId As LongInt, _
    Uses() As GlobalScopeUse, Heads() As Long, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt Slot = Heads(GlobalScopeUseBucket(SymbolId, ProcedureId))
    Do While Slot > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Uses(Slot).SymbolId = SymbolId AndAlso Uses(Slot).ProcedureId = ProcedureId Then Return -1
        Slot = Uses(Slot).Following
    Loop
    Return 0
End Function

Private Function GlobalScopeVariable(ByVal SymbolId As LongInt) As Integer
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .OriginText <> "source" OrElse _
           (.Attributes And GLOBAL_SCOPE_STATIC_ATTRIBUTE) = 0 OrElse _
           (.Attributes And (GLOBAL_SCOPE_PUBLIC_ATTRIBUTE Or GLOBAL_SCOPE_COMMON_ATTRIBUTE Or _
            GLOBAL_SCOPE_REFERENCE_ATTRIBUTE Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXPORT)) OrElse _
           Len(.AliasText) Then Return 0
        If .OwnerId < 1 OrElse .OwnerId > UBound(ContractSymbols) Then Return 0
        ' T visibility describes member access, not external linkage. Default
        ' Dim Shared variables have no PRIVATE bit, yet are module-local. The
        ' explicit PUBLIC/EXTERN/COMMON flags define the separate-unit boundary.
        Return ContractSymbols(.OwnerId).ClassId = GLOBAL_SCOPE_NAMESPACE_CLASS
    End With
End Function

Private Function GlobalScopeProcedure(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        Return .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso .OriginText = "source" AndAlso _
            Schema20Choice(.ProcedureKind, "|sub|function|") AndAlso .BodyStartLine > 0 AndAlso _
            (.StatusFlags And GLOBAL_SCOPE_MODULE_PROCEDURE) = 0 AndAlso _
            (.ProcedureAttributes And (FBLINT_SEMANTIC_PROC_ATTRIB_OPERATOR Or FBLINT_SEMANTIC_PROC_ATTRIB_PROPERTY)) = 0
    End With
End Function

Private Sub GlobalScopeObserve(ByVal SymbolId As LongInt, ByVal StatementRow As LongInt, _
    Owners() As Long, Uses() As GlobalScopeUse, Heads() As Long, ByRef UseCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String)
    If StatementRow = 0 Then FailureText = "module scope reference lacks its original statement": Exit Sub
    Dim As LongInt ProcedureId = EnumCanonicalSymbolId(Schema27Number(StatementRow, 4))
    If GlobalScopeHasUse(SymbolId, ProcedureId, Uses(), Heads(), WorkLeft) = 0 Then
        If UseCount >= UBound(Uses) Then FailureText = "module scope source-use identity bound exceeded": Exit Sub
        Dim As LongInt Bucket = GlobalScopeUseBucket(SymbolId, ProcedureId)
        UseCount += 1
        Uses(UseCount).SymbolId = CLng(SymbolId): Uses(UseCount).ProcedureId = CLng(ProcedureId)
        Uses(UseCount).Following = Heads(Bucket): Heads(Bucket) = CLng(UseCount)
    End If
    If GlobalScopeProcedure(ProcedureId) = 0 Then
        Owners(SymbolId) = -1
    ElseIf Owners(SymbolId) = 0 Then
        Owners(SymbolId) = CLng(ProcedureId)
    ElseIf Owners(SymbolId) <> ProcedureId Then
        Owners(SymbolId) = -1
    End If
End Sub

Sub RunGlobalScopeChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-DATA-013"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "data-flow") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: module scope policy requires complete compiler facts for " + RootPath: Exit Sub
    End If
    Dim As String Capabilities(0 To 5) = {"macro-reference-origins", "declaration-typing-inputs", "lowered-ast", _
        "typed-source-expressions", "bound-expression-symbols", "source-assignment-inputs"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Capabilities)
            If ExpressionReceiptCapability(ModuleOrdinal, Capabilities(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: module scope reference/declaration inputs are unavailable for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt Bound = UBound(ContractSymbols), WorkLeft = GLOBAL_SCOPE_WORK_LIMIT
    Dim As LongInt MemoryLeft = GLOBAL_SCOPE_MEMORY_LIMIT - CLngInt(Schema27RowCount) * 256 - Bound * 64 - GLOBAL_SCOPE_USE_BUCKETS * 4
    If MemoryLeft < 0 Then
        RecordAnalysisFailure "fb-linter: module scope scratch memory limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As Long Owners(), DeclarationSlots()
    Dim As UByte Eligible()
    Dim As GlobalScopeUse Uses()
    Dim As Long UseHeads()
    Dim As LongInt UseCount
    ReDim Owners(0 To Bound): ReDim DeclarationSlots(0 To Bound): ReDim Eligible(0 To Bound)
    ReDim Uses(0 To Schema27Count("B") + Schema27Count("MR"))
    ReDim UseHeads(0 To GLOBAL_SCOPE_USE_BUCKETS - 1)
    For SymbolId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        ' An opaque body may refer to module storage without a source binding.
        ' That translation unit cannot establish a closed reference inventory.
        If ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
           ContractSymbols(SymbolId).BodyHasOpaqueCode Then Exit Sub
        If ContractSymbols(SymbolId).CanonicalId = SymbolId AndAlso GlobalScopeVariable(SymbolId) Then Eligible(SymbolId) = 1
    Next SymbolId
    Dim As String FailureText
    Dim As DeclarationInputGroup Groups()
    Dim As DeclarationTypeInput Inputs()
    Dim As LongInt GroupCount, InputCount
    If IndexDeclarationTypes(Groups(), GroupCount, Inputs(), InputCount) = 0 Then
        RecordAnalysisFailure "fb-linter: module scope declaration coverage is incomplete for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(Inputs(Slot).SymbolRow, 1))
        If SymbolId < 1 OrElse Eligible(SymbolId) = 0 Then Continue For
        If DeclarationSlots(SymbolId) > 0 Then FailureText = "module scope variable has repeated original declarations": Exit For
        DeclarationSlots(SymbolId) = CLng(Slot)
    Next Slot
    Dim As LongInt RowIndex = Schema27First("B"), BindingOrdinal
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: BindingOrdinal += 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 1))
        If SymbolId > 0 AndAlso Eligible(SymbolId) AndAlso Schema27Value(RowIndex, 2) = "reference" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "binding", LTrim(Str(BindingOrdinal))), 3))
            GlobalScopeObserve SymbolId, StatementRow, Owners(), Uses(), UseHeads(), UseCount, WorkLeft, FailureText
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MR")
    Dim As LongInt NextStatement = Schema27First("ST"), CurrentStatement
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 10) = "reference-" Then
            Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 2))
            If SymbolId > 0 AndAlso Eligible(SymbolId) Then
                ' MR observations are events in the parser stream. Expansion
                ' lines can coincide across nested or repeated macro calls;
                ' the enclosing unclosed ST/STE interval owns the reference.
                Do While NextStatement > 0 AndAlso NextStatement < RowIndex
                    WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
                    CurrentStatement = NextStatement: NextStatement = Schema27Rows(NextStatement).NextTag
                Loop
                Dim As LongInt StatementRow = CurrentStatement
                Do While StatementRow > 0 AndAlso WorkLeft >= 0
                    WorkLeft -= 1
                    Dim As LongInt EndRow = Schema27Find("STE", Schema27Value(StatementRow, 1))
                    If EndRow = 0 Then FailureText = "module scope macro statement closure is missing": Exit Do
                    If EndRow > RowIndex Then Exit Do
                    StatementRow = Schema27Find("ST", Schema27Value(StatementRow, 2))
                Loop
                If Len(FailureText) = 0 Then GlobalScopeObserve SymbolId, StatementRow, Owners(), Uses(), UseHeads(), UseCount, WorkLeft, FailureText
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' A declaration initializer retains a generated typed destination VAR.
    ' That exact assignment-input LHS declares storage; it is not a second
    ' source use from module execution. RHS self-references remain ordinary
    ' references, with independent source/native binding observations.
    Dim As AssignmentInput Assignments()
    Dim As LongInt AssignmentCount
    Dim As UByte InitializerDestinations()
    ReDim InitializerDestinations(0 To Schema27RowCount)
    If Len(FailureText) = 0 AndAlso IndexAssignmentInputs(Assignments(), AssignmentCount, WorkLeft) = 0 Then
        FailureText = "module scope initializer destination coverage is incomplete"
    End If
    For Slot As LongInt = 1 To AssignmentCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        If FblintTsvField(Schema27Value(Assignments(Slot).PropertyRow, 4), 2) <> "initializer" Then Continue For
        Dim As LongInt LeftRow = Assignments(Slot).LeftRow
        Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(LeftRow, 13))
        If SymbolId < 1 OrElse Eligible(SymbolId) = 0 Then Continue For
        Dim As LongInt DeclarationSlot = DeclarationSlots(SymbolId)
        If DeclarationSlot < 1 Then FailureText = "module scope initializer lacks its declaration": Exit For
        If Schema27Number(LeftRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
           Inputs(DeclarationSlot).InitializerKind = 2 AndAlso _
           Groups(Inputs(DeclarationSlot).GroupSlot).StatementRow = Assignments(Slot).StatementRow Then InitializerDestinations(LeftRow) = 1
    Next Slot
    ' Macro reference MR records have no native B ordinal. Independently
    ' retained typed expressions still own the selected storage and original
    ' statement. Every such source scope must occur in the B/MR inventory;
    ' deleting one macro observation must not turn two scopes into one.
    RowIndex = Schema27First("E")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If InitializerDestinations(RowIndex) Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(Schema27Find("K", "expression", _
            Schema27Value(RowIndex, 1), "bound-value-symbol"), 4))
        If SymbolId < 1 Then SymbolId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 13))
        If SymbolId > 0 AndAlso Eligible(SymbolId) Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "expression", Schema27Value(RowIndex, 1)), 3))
            If StatementRow = 0 Then FailureText = "module scope typed reference lacks its statement": Exit Do
            Dim As LongInt ProcedureId = EnumCanonicalSymbolId(Schema27Number(StatementRow, 4))
            If GlobalScopeHasUse(SymbolId, ProcedureId, Uses(), UseHeads(), WorkLeft) = 0 Then
                FailureText = "module scope typed reference is absent from its source-use scope": Exit Do
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Every independent native source-binding observation must still name the
    ' selected variable. This also catches repaired-count deletion/reordering
    ' of a source reference without relying on identifier spelling.
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "binding" AndAlso _
           Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(NodeRow, 9))
            If SymbolId > 0 AndAlso Eligible(SymbolId) Then
                Dim As LongInt BindingRow = Schema27Find("B", Schema27Value(RowIndex, 4))
                If EnumCanonicalSymbolId(Schema27Number(BindingRow, 1)) <> SymbolId OrElse Schema27Value(BindingRow, 2) <> "reference" Then
                    FailureText = "module scope native reference disagrees with its binding": Exit Do
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "module scope reference budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), Messages()
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    Dim As LongInt Count
    ReDim Pending(0 To 31): ReDim Messages(0 To 31)
    For SymbolId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        If Eligible(SymbolId) = 0 OrElse Owners(SymbolId) < 1 Then Continue For
        Dim As LongInt Slot = DeclarationSlots(SymbolId)
        If Slot < 1 Then FailureText = "module scope variable lacks its original declaration": Exit For
        If Count >= GLOBAL_SCOPE_SITE_LIMIT Then FailureText = "module scope finding limit exceeded": Exit For
        If Count > UBound(Pending) Then
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1): ReDim Preserve Messages(0 To UBound(Pending))
        End If
        Dim As AssignmentStorage Origin
        Origin.LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(Inputs(Slot).SourceId)), Schema27Value(Inputs(Slot).PropertyRow, 3))
        Origin.MacroOriginRow = Schema27Find("MR", "symbol", Schema27Value(Inputs(Slot).PropertyRow, 2), Schema27Value(Inputs(Slot).PropertyRow, 3))
        If SelfAssignmentSite(Origin, Pending(Count), WorkLeft, FailureText) = 0 Then Exit For
        ' Reserve publication strings and vector growth before copying names
        ' or repeated source paths into per-finding storage.
        Dim As LongInt PublicationBytes = Len(ContractSymbols(SymbolId).NameText) + _
            Len(ContractSymbols(Owners(SymbolId)).NameText) + Len(Pending(Count).Path) + 512 + _
            2 * (SizeOf(FormalSpanFinding) + SizeOf(String))
        If PublicationBytes > MemoryLeft Then FailureText = "module scope publication memory limit exceeded": Exit For
        MemoryLeft -= PublicationBytes: WorkLeft -= PublicationBytes
        Messages(Count) = "Module-private variable " + ContractSymbols(SymbolId).NameText + " has source references in only " + _
            ContractSymbols(Owners(SymbolId)).NameText + ". Consider a smaller declaration scope. Preserve persistent state with Static when needed; " + _
            "review initialization, lifetime, aliases and thread behavior. No automatic move."
        Count += 1
    Next SymbolId
    If WorkLeft < 0 Then FailureText = "module scope publication budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To Count - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, Messages(Slot)) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: module scope publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To Count - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, Messages(Slot), "data-flow", SEVERITY_INFO
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_global_scope.bi
