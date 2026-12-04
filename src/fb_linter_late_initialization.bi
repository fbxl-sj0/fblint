' Project: fb-linter late initialization policy
' File: fb_linter_late_initialization.bi
' Purpose: Review locals whose first use can supply a declaration value.
' Responsibilities: Original declarations, full branch writes and atomic advice.
' This file intentionally does NOT move declarations or invent block expressions.
#Ifndef FB_LINTER_LATE_INITIALIZATION_BI
#Define FB_LINTER_LATE_INITIALIZATION_BI
#Include Once "fb_linter_late_init_inputs.bi"
#Include Once "fb_linter_conditional_initialization.bi"

Type LateInitPendingFinding
    Site As FormalSpanFinding
    ConditionalDefault As UByte
End Type

Private Function LateInitIfWrites(ByVal HeaderRow As LongInt, ByVal SymbolId As LongInt, Arms() As IfArmInput, _
    Assignments() As AssignmentInput, ByRef Context As LateInitContext, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Slot = Context.ArmHeads(HeaderRow), Count
    Dim As String LastRole
    If Slot = 0 Then Return 0
    Do While Slot > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With Arms(Slot)
            Count += 1
            ' IF flushes condition temporaries before branching; IIF can
            ' retain them through its selected expression. Do not move that
            ' cleanup across user work in a proposed value initializer.
            If .HeaderRow > 0 AndAlso Context.ConditionCleanup(.HeaderRow) Then Return 0
            Dim As String RoleText = FblintTsvField(Schema27Value(.PropertyRow, 4), 0)
            If Count <> .Ordinal OrElse LastRole = "else" OrElse .ItemCount <> 1 Then Return 0
            Dim As LongInt StatementRow = LateInitSingleStatement(.FirstStatementRow, Context, WorkLeft)
            If StatementRow < 1 OrElse LateInitAssignment(StatementRow, SymbolId, Assignments(), Context, WorkLeft, FailureText) = 0 Then Return 0
            LastRole = RoleText
        End With
        Slot = Context.ArmNext(Slot)
    Loop
    ' FreeBASIC has a value-selecting IIF, but no value-valued SELECT CASE or
    ' multi-statement arm expression. Those native late declarations stay.
    Return Count >= 2 AndAlso LastRole = "else"
End Function

Private Function LateInitFirstWrite(ByVal SymbolId As LongInt, Arms() As IfArmInput, Assignments() As AssignmentInput, _
    ByRef Context As LateInitContext, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt BindingId = Context.FirstUses(SymbolId)
    If BindingId < 1 OrElse Context.BindingRoles(BindingId) <> 2 Then Return 0
    Dim As LongInt DeclarationRow = Context.Declarations(SymbolId), UseRow = Context.BindingStatements(BindingId)
    Dim As LongInt BlockId = Schema27Number(DeclarationRow, 3), TopRow = LateInitTopStatement(UseRow, BlockId, WorkLeft)
    If TopRow = 0 OrElse Schema27Number(TopRow, 1) <= Schema27Number(DeclarationRow, 1) Then Return 0
    If LateInitManagedStringType(ContractSymbols(SymbolId).DataTypeId) Then
        If Context.LifetimeRanks(TopRow) <> Context.LifetimeRanks(DeclarationRow) Then Return 0
    End If
    If TopRow = UseRow AndAlso LateInitAssignment(TopRow, SymbolId, Assignments(), Context, WorkLeft, FailureText) Then
    ElseIf LateInitIfWrites(TopRow, SymbolId, Arms(), Assignments(), Context, WorkLeft, FailureText) = 0 Then
        Return 0
    End If
    BindingId = Context.ReferenceHeads(SymbolId)
    Do While BindingId > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        UseRow = Context.BindingStatements(BindingId)
        If LateInitTopStatement(UseRow, BlockId, WorkLeft) = TopRow Then
            ' Every reference in the selected construct must be one of its
            ' direct destinations. This excludes reads in RHSs and ELSEIF
            ' conditions, including reads after the first lexical arm write.
            If Context.BindingRoles(BindingId) <> 2 OrElse Context.Claims(UseRow) <> SymbolId Then Return 0
            If Schema27Find("MR", "binding", LTrim(Str(BindingId)), "start") > 0 OrElse _
               Schema27Find("MR", "binding", LTrim(Str(BindingId)), "end") > 0 Then Return 0
        End If
        BindingId = Context.ReferenceNext(BindingId)
    Loop
    Return -1
End Function

Private Function LateInitDeclarationSite(ByVal SymbolId As LongInt, ByRef Context As LateInitContext, _
    ByRef Finding As FormalSpanFinding, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt BindingId = Context.DeclarationBindings(SymbolId)
    ' Generated or macro-expanded declarations have no physical name to point at.
    If BindingId < 1 OrElse Schema27Find("MR", "binding", LTrim(Str(BindingId)), "start") > 0 Then Return 0
    Dim As LongInt LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingId)), "range")
    If LocationRow = 0 Then
        FailureText = "late initialization declaration origin is missing"
        Return 0
    End If
    Dim As AssignmentStorage Origin
    Origin.LocationRow = LocationRow
    Return SelfAssignmentSite(Origin, Finding, WorkLeft, FailureText)
End Function

Sub RunLateInitializationChecks(ByRef RootPath As String)
    Dim As Integer CheckUninitialized = RuleIsEnabled("FBL-DECL-034", "decl")
    Dim As Integer CheckConditionalDefault = RuleIsEnabled("FBL-DECL-039", "decl")
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       (CheckUninitialized = 0 AndAlso CheckConditionalDefault = 0) Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: late initialization requires complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 12) = {"declaration-typing-inputs", "source-assignment-inputs", "if-condition-inputs", "if-arm-inputs", _
            "statement-opening-tokens", "macro-reference-origins", "symbol-identities", "lowered-ast", _
            "bound-expression-symbols", "parsed-expression-origins", "parsed-macro-expressions", "statement-control-operations", "source-call-bindings"}
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: late initialization requires " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
        Dim As String AccessText = Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "source-access-roles"), 3)
        If Schema20Choice(AccessText, "|available|partial|") = 0 Then
            RecordAnalysisFailure "fb-linter: late initialization access roles are unavailable for " + RootPath: Exit Sub
        End If
        If CheckConditionalDefault AndAlso _
           ExpressionReceiptCapability(ModuleOrdinal, "inferred-initializer-targets") = 0 Then
            RecordAnalysisFailure "fb-linter: conditional initialization requires inferred-initializer-targets for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt Bound = UBound(ContractSymbols), WorkLeft = LATE_INIT_WORK_LIMIT
    Dim As String FailureText
    Dim As LongInt RowBytes = 128, SymbolBytes = 64
    Dim As LongInt PendingModeBytes = LATE_INIT_FINDING_LIMIT * _
        (Sizeof(LateInitPendingFinding) - Sizeof(FormalSpanFinding))
    If CheckUninitialized Then SymbolBytes += Sizeof(UByte)
    If CheckConditionalDefault Then
        RowBytes += 16: SymbolBytes += 12
    End If
    If CLngInt(Schema27RowCount) * RowBytes + Bound * SymbolBytes + PendingModeBytes > LATE_INIT_MEMORY_LIMIT Then
        RecordAnalysisFailure "fb-linter: late initialization scratch limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As DeclarationInputGroup Groups()
    Dim As DeclarationTypeInput Inputs()
    Dim As AssignmentInput Assignments()
    Dim As IfArmInput Arms()
    Dim As IfConditionInput Conditions()
    Dim As LongInt GroupCount, InputCount, AssignmentCount, ArmCount, ConditionCount
    If IndexDeclarationTypes(Groups(), GroupCount, Inputs(), InputCount) = 0 OrElse _
       IndexAssignmentInputs(Assignments(), AssignmentCount) = 0 OrElse IndexIfArmInputs(Arms(), ArmCount) = 0 OrElse _
       IndexIfConditionInputs(Conditions(), ConditionCount) = 0 Then
        RecordAnalysisFailure "fb-linter: late initialization source inventories are incomplete for " + RootPath: Exit Sub
    End If
    Dim As LateInitContext Context
    Dim As UByte LateCandidates(), ConditionalCandidates()
    If CheckUninitialized Then ReDim LateCandidates(0 To Bound)
    If CheckConditionalDefault Then ReDim ConditionalCandidates(0 To Bound)
    ReDim Context.TypeStates(0 To Bound): ReDim Context.TypeHooks(0 To Bound)
    ReDim Context.OpaqueProcedures(0 To Bound): ReDim Context.Candidates(0 To Bound): ReDim Context.UnsafeSymbols(0 To Bound)
    ReDim Context.ProcedureOwners(0 To Bound)
    ReDim Context.Declarations(0 To Bound): ReDim Context.DeclarationBindings(0 To Bound)
    ReDim Context.FirstUses(0 To Bound): ReDim Context.ReferenceHeads(0 To Bound)
    ReDim Context.AssignmentSlots(0 To Schema27RowCount): ReDim Context.ArmHeads(0 To Schema27RowCount)
    ReDim Context.ArmNext(0 To ArmCount): ReDim Context.Claims(0 To Schema27RowCount)
    ReDim Context.LifetimeRanks(0 To Schema27RowCount): ReDim Context.ScopeBlocks(0 To Schema27RowCount)
    ReDim Context.ConditionCleanup(0 To Schema27RowCount)
    Dim As UByte LifetimeStatements()
    Dim As Long BlockRanks(), ControlRows()
    Dim As UByte OpeningNames()
    ReDim LifetimeStatements(0 To Schema27RowCount): ReDim BlockRanks(0 To Schema27RowCount)
    ReDim ControlRows(0 To Schema27RowCount): ReDim OpeningNames(0 To Schema27RowCount)
    For ProcedureId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With ContractSymbols(ProcedureId)
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso .OwnerId > 0 Then
                If .ProcedureKind = "constructor" OrElse .ProcedureKind = "destructor" OrElse _
                   (.ProcedureKind = "operator" AndAlso .OperatorText = "assign") OrElse .VirtualSlot > 0 Then Context.TypeHooks(.OwnerId) = 1
            End If
        End With
    Next ProcedureId
    Dim As LongInt RowIndex = Schema27First("ASM")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt NodeId = Schema27Number(RowIndex, 1), ProcedureId = ContractNodes(NodeId).OwnerId
        If ProcedureId > 0 Then Context.OpaqueProcedures(ProcedureId) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt NodeId = Schema27Number(RowIndex, 1)
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
            Dim As LongInt TargetId = EnumCanonicalSymbolId(ContractNodes(NodeId).SymbolId)
            If TargetId < 1 Then TargetId = EnumCanonicalSymbolId(ContractNodes(NodeId).StaticTargetId)
            If TargetId > 0 Then
                With ContractSymbols(TargetId)
                    If .OriginText = "source" AndAlso .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
                       Schema27Find("F", LTrim(Str(TargetId))) = 0 Then
                        FailureText = "late initialization call contract is missing": Exit Do
                    End If
                    Dim As Integer Cleanup = (.ProcedureKind = "destructor")
                    If .OwnerId > 0 Then
                        If ContractSymbols(.OwnerId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT AndAlso _
                           ContractSymbols(.OwnerId).DestructorId = TargetId Then Cleanup = -1
                    End If
                    If .OriginText = "runtime" AndAlso (Schema20Choice(UCase(.NameText), "|FB_STRDELETE|FB_WSTRDELETE|") <> 0) Then Cleanup = -1
                    If Cleanup Then
                        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
                        If StatementRow > 0 Then
                            Context.ConditionCleanup(StatementRow) = 1
                        ElseIf ContractNodes(NodeId).OwnerId > 0 Then
                            If ContractSymbols(ContractNodes(NodeId).OwnerId).OriginText = "source" Then
                                FailureText = "late initialization cleanup owner is missing": Exit Do
                            End If
                        End If
                    End If
                End With
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("SOP")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As String OperationText = Schema27Value(RowIndex, 2)
        ' A value RETURN has a result-write observation and a separate transfer
        ' observation. Only the latter occupies the control-operation slot.
        If Schema20Choice(OperationText, "|goto|gosub|gosub-return|gosub-return-label|on-goto|on-gosub|on-error-set|on-error-clear|procedure-return|") Then
            Dim As LongInt ControlStatement = Schema27Find("ST", Schema27Value(RowIndex, 1))
            If ControlStatement = 0 OrElse ControlRows(ControlStatement) Then FailureText = "late initialization control operation ownership is inconsistent": Exit Do
            ControlRows(ControlStatement) = CLng(RowIndex)
        End If
        If OperationText = "on-error-set" OrElse OperationText = "on-error-clear" Then Context.HasErrorControl = -1
        If Schema20Choice(OperationText, "|goto|gosub|gosub-return|gosub-return-label|on-goto|on-gosub|") Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 1))
            Dim As LongInt ProcedureId = EnumCanonicalSymbolId(Schema27Number(StatementRow, 4))
            If ProcedureId > 0 Then Context.OpaqueProcedures(ProcedureId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt BindingOrdinal, BindingRow = Schema27First("B")
    Do While BindingRow > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        BindingOrdinal += 1
        Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(BindingRow, 1))
        If SymbolId > 0 AndAlso Schema27Value(BindingRow, 2) = "reference" Then
            If ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
               ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR Then
                Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "binding", LTrim(Str(BindingOrdinal))), 3))
                If StatementRow > 0 AndAlso Schema27Number(StatementRow, 9) = LATE_INIT_ON_TOKEN Then
                    Dim As LongInt NameLocation = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
                    Dim As LongInt OpeningLocation = Schema27Find("LOC", "statement", Schema27Value(StatementRow, 1), "opening-token")
                    If Schema27Value(NameLocation, 11) = "mapped" AndAlso Schema27Value(OpeningLocation, 11) = "mapped" AndAlso _
                       Schema27Value(NameLocation, 4) = Schema27Value(OpeningLocation, 4) AndAlso _
                       Schema27Number(NameLocation, 9) = Schema27Number(OpeningLocation, 9) Then OpeningNames(StatementRow) = 1
                End If
            End If
        End If
        BindingRow = Schema27Rows(BindingRow).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt EndRow = Schema27Find("STE", Schema27Value(RowIndex, 1))
        If Schema27Value(EndRow, 3) = "parsed" Then
            Dim As String RequiredKinds
            Select Case Schema27Number(RowIndex, 9)
            Case LATE_INIT_GOTO_TOKEN
                If Schema27Value(EndRow, 2) = "intrinsic" Then RequiredKinds = "|goto|"
            Case LATE_INIT_GOSUB_TOKEN
                If Schema27Value(EndRow, 2) = "intrinsic" Then RequiredKinds = "|gosub|"
            Case LATE_INIT_RETURN_TOKEN
                If Schema27Value(EndRow, 2) = "intrinsic" Then RequiredKinds = "|gosub-return|gosub-return-label|procedure-return|"
            Case LATE_INIT_ON_TOKEN
                If Schema27Value(EndRow, 2) = "intrinsic" OrElse Schema27Value(EndRow, 2) = "call-or-assignment" Then
                    ' ON ERROR follows the call/assignment dispatcher. A real
                    ' keyword-shaped source method can follow it too. Its
                    ' compiler binding must occupy the exact opening token;
                    ' selector calls later in ON ... GOTO are not that binding.
                    If ControlRows(RowIndex) > 0 OrElse OpeningNames(RowIndex) = 0 Then
                        If ControlRows(RowIndex) = 0 AndAlso Schema27Find("MR", "statement", Schema27Value(RowIndex, 1), "start") > 0 Then
                            Context.HasErrorControl = -1
                        Else
                            RequiredKinds = "|on-goto|on-gosub|on-error-set|on-error-clear|"
                        End If
                    End If
                End If
            Case LATE_INIT_RESUME_TOKEN
                If Schema27Value(EndRow, 2) = "intrinsic" OrElse Schema27Value(EndRow, 2) = "call-or-assignment" Then Context.HasErrorControl = -1
            End Select
            If Len(RequiredKinds) AndAlso Schema20Choice(Schema27Value(ControlRows(RowIndex), 2), RequiredKinds) = 0 Then
                FailureText = "late initialization source transfer operation is missing": Exit Do
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 5) = "scope" Then
            Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
            If HeaderRow = 0 OrElse Context.ScopeBlocks(HeaderRow) Then FailureText = "late initialization scope ownership is inconsistent": Exit Do
            Context.ScopeBlocks(HeaderRow) = CLng(RowIndex)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With Inputs(Slot)
            Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(.SymbolRow, 1)), GroupSlot = .GroupSlot
            If SymbolId < 1 Then Continue For
            With ContractSymbols(SymbolId)
                ' Managed cleanup order is part of a declaration's meaning.
                ' Only declarations in the same block contribute to its rank;
                ' nested temporaries finish before a later outer assignment.
                If .StorageText = "local" AndAlso (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC) = 0 Then
                    If LateInitManagedStringType(.DataTypeId) OrElse .ArrayIsRuntime OrElse _
                       LateInitValueType(.DataTypeId, .SubTypeId, LateInitSymbolModule(SymbolId), 0, Context, WorkLeft) = 0 Then _
                        LifetimeStatements(Groups(GroupSlot).StatementRow) = 1
                End If
            End With
            Dim As Integer LateCandidateMode = CheckUninitialized AndAlso _
                Groups(GroupSlot).KindText = "dim" AndAlso .InitializerKind <= 1
            Dim As Integer ConditionalCandidateMode = CheckConditionalDefault AndAlso _
                (Groups(GroupSlot).KindText = "dim" OrElse Groups(GroupSlot).KindText = "var") AndAlso _
                .InitializerKind >= 2 AndAlso Slot = Groups(GroupSlot).Offset + Groups(GroupSlot).Count
            If LateCandidateMode = 0 AndAlso ConditionalCandidateMode = 0 Then Continue For
            If Context.Declarations(SymbolId) Then Context.UnsafeSymbols(SymbolId) = 1
            Context.Declarations(SymbolId) = CLng(Groups(GroupSlot).StatementRow)
            If LateCandidateMode AndAlso LateInitManagedStringType(ContractSymbols(SymbolId).DataTypeId) AndAlso _
               Groups(GroupSlot).Count > 1 Then Context.UnsafeSymbols(SymbolId) = 1
            If LateInitCandidate(SymbolId, Context, WorkLeft) Then
                Context.Candidates(SymbolId) = 1
                If LateCandidateMode Then LateCandidates(SymbolId) = 1
                If ConditionalCandidateMode Then ConditionalCandidates(SymbolId) = 1
            End If
        End With
    Next Slot
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(RowIndex, 3))
        If BlockRow > 0 Then
            If LifetimeStatements(RowIndex) Then BlockRanks(BlockRow) += 1
            Context.LifetimeRanks(RowIndex) = BlockRanks(BlockRow)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To AssignmentCount
        Context.AssignmentSlots(Assignments(Slot).StatementRow) = CLng(Slot)
    Next Slot
    ' Prepend in reverse source order to retain the accepted arm ordinals.
    For Slot As LongInt = ArmCount To 1 Step -1
        Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(Arms(Slot).ConstructRow, 3))
        Context.ArmNext(Slot) = Context.ArmHeads(HeaderRow): Context.ArmHeads(HeaderRow) = CLng(Slot)
    Next Slot
    If LateInitIndexBindings(Context, WorkLeft, FailureText) = 0 AndAlso Len(FailureText) = 0 Then FailureText = "late initialization binding budget exceeded"
    Dim As LateInitPendingFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    If CheckUninitialized Then
        For SymbolId As LongInt = 1 To Bound
            WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
            If LateCandidates(SymbolId) = 0 OrElse Context.UnsafeSymbols(SymbolId) Then Continue For
            If LateInitFirstWrite(SymbolId, Arms(), Assignments(), Context, WorkLeft, FailureText) = 0 Then Continue For
            Dim As FormalSpanFinding Site
            If LateInitDeclarationSite(SymbolId, Context, Site, WorkLeft, FailureText) = 0 Then
                If Len(FailureText) Then Exit For
                Continue For
            End If
            If PendingCount >= LATE_INIT_FINDING_LIMIT Then FailureText = "late initialization finding limit exceeded": Exit For
            If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
            Pending(PendingCount).Site = Site
            Pending(PendingCount).ConditionalDefault = 0
            PendingCount += 1
        Next SymbolId
    End If
    If CheckConditionalDefault AndAlso Len(FailureText) = 0 Then
        For SymbolId As LongInt = 1 To Bound
            WorkLeft -= 1: If WorkLeft < 0 Then Exit For
            Context.Candidates(SymbolId) = ConditionalCandidates(SymbolId)
        Next SymbolId
        Dim As ConditionalInitContext ConditionalContext
        If WorkLeft >= 0 Then ConditionalInitIndex ConditionalContext, Context, Groups(), Inputs(), InputCount, WorkLeft, FailureText
        For SymbolId As LongInt = 1 To Bound
            WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
            If ConditionalCandidates(SymbolId) = 0 OrElse Context.UnsafeSymbols(SymbolId) Then Continue For
            If ConditionalInitFirstWrite(SymbolId, Arms(), Assignments(), Context, _
               ConditionalContext, WorkLeft, FailureText) = 0 Then Continue For
            Dim As FormalSpanFinding Site
            If LateInitDeclarationSite(SymbolId, Context, Site, WorkLeft, FailureText) = 0 Then
                If Len(FailureText) Then Exit For
                Continue For
            End If
            If PendingCount >= LATE_INIT_FINDING_LIMIT Then FailureText = "late initialization finding limit exceeded": Exit For
            If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
            Pending(PendingCount).Site = Site
            Pending(PendingCount).ConditionalDefault = 1
            PendingCount += 1
        Next SymbolId
    End If
    If WorkLeft < 0 Then FailureText = "late initialization work budget exceeded"
    Dim As String Bytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String LateMessageText = "This local's first use supplies its value directly or on every IF path. Review joining its declaration with that value, preserving the declared type, destination conversions, scope and lifetime. FreeBASIC locals may already be zero-initialized. No automatic rewrite."
    Dim As String ConditionalMessageText = "This explicit local default is overwritten by complete IF branch assignments. Review selecting the branch value in the declaration while preserving destination type, conversions, evaluation order, scope and cleanup. No automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If .ConditionalDefault Then
                If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, _
                   "FBL-DECL-039", ConditionalMessageText) = 0 Then Exit For
            Else
                If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, _
                   "FBL-DECL-034", LateMessageText) = 0 Then Exit For
            End If
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: late initialization publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If .ConditionalDefault Then
                ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, _
                    "FBL-DECL-039", ConditionalMessageText, "decl"
            Else
                ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, _
                    "FBL-DECL-034", LateMessageText, "decl"
            End If
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_late_initialization.bi
