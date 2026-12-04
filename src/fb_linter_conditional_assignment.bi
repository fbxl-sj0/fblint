' Project: fb-linter conditional assignment policy
' File: fb_linter_conditional_assignment.bi
' Purpose: Review complete IF/ELSE scalar assignments as conditional values.
' Responsibilities: Native arms, destination identity, common types and cleanup.
' This file intentionally does NOT infer branch structure, purity or rewrite source.
#Ifndef FB_LINTER_CONDITIONAL_ASSIGNMENT_BI
#Define FB_LINTER_CONDITIONAL_ASSIGNMENT_BI

Const CONDITIONAL_ASSIGNMENT_WORK_LIMIT As LongInt = 64000000
Const CONDITIONAL_ASSIGNMENT_MEMORY_LIMIT As LongInt = 128ll * 1024 * 1024
Const CONDITIONAL_ASSIGNMENT_SITE_LIMIT As LongInt = 100000
Const CONDITIONAL_ASSIGNMENT_TEXT_LIMIT As Integer = 32768

' -------------------------------------------------------------------------
' Native storage, value types and mapped expression text
' -------------------------------------------------------------------------

Private Function ConditionalAssignmentScalar(ByRef ValueType As CompleteIifNativeType) As Integer
    Return ValueType.PointerDepth > 0 OrElse CompleteIifNumericKind(ValueType.KindText) OrElse ValueType.KindText = "enum"
End Function

Private Function ConditionalAssignmentLocal(ByVal SymbolId As LongInt, ByVal ProcedureId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse ProcedureId < 1 Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .StorageText <> "local" OrElse _
           .OriginText <> "source" OrElse .ArrayRank <> 0 OrElse Len(.AliasText) Then Return 0
        Dim As LongInt Forbidden = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If (.Attributes And Forbidden) OrElse (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 Then Return 0
    End With
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_DEPTH_LIMIT + 1
    Return LateInitProcedureOwner(SymbolId, WorkLeft) = ProcedureId
End Function

Private Function ConditionalAssignmentInput(ByRef Assignment As AssignmentInput, ByRef Destination As SemanticExpressionFact, _
    ByRef ValueType As CompleteIifNativeType, ByRef LeftType As CompleteIifNativeType, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If Schema27Value(Assignment.CountRow, 4) <> "1" OrElse Assignment.TargetRow OrElse Assignment.MacroOriginRow Then Return 0
    Dim As String Payload = Schema27Value(Assignment.PropertyRow, 4)
    If FblintTsvField(Payload, 2) <> "copy" OrElse FblintTsvField(Payload, 4) <> "builtin" Then Return 0
    If SemanticExpressionRead(Schema27Number(Assignment.LeftRow, 1), Destination) = 0 Then
        FailureText = "conditional assignment destination type is unavailable": Return 0
    End If
    If Destination.ClassId <> 17 Then Return 0
    If CompleteIifReadType(Assignment.RightRow, ValueType, WorkLeft, FailureText) = 0 OrElse _
       CompleteIifReadType(Assignment.LeftRow, LeftType, WorkLeft, FailureText) = 0 Then Return 0
    Return ConditionalAssignmentScalar(ValueType) AndAlso ConditionalAssignmentScalar(LeftType)
End Function

Private Function ConditionalAssignmentText(ByVal ExpressionRow As LongInt, ByRef Text As String, _
    SourceBytes() As String, Files() As LongInt, ByVal FileCount As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt LocationRow = Schema27Find("LOC", "expression", Schema27Value(ExpressionRow, 1), "range")
    If Schema27Value(LocationRow, 11) <> "mapped" Then Return 0
    Dim As FormalSpanFinding Site
    If UnusedRoundingLocation(LocationRow, Site, Text, SourceBytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
    ' Ruff suppresses an overlong single-line replacement. Preserve that policy
    ' without manufacturing a formatter or flattening multiline BASIC syntax.
    If Len(Text) > CONDITIONAL_ASSIGNMENT_TEXT_LIMIT OrElse InStr(Text, Chr(10)) OrElse InStr(Text, Chr(13)) Then Return 0
    Return -1
End Function

' -------------------------------------------------------------------------
' Compiler-owned statement effects and complete IF arms
' -------------------------------------------------------------------------

Sub RunConditionalAssignmentChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-ASSIGN-015"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "assignment") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: conditional assignment requires complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Features(0 To 12) = {"if-condition-inputs", "if-arm-inputs", "source-assignment-inputs", _
            "statement-opening-tokens", "macro-reference-origins", "symbol-identities", "lowered-ast", _
            "source-call-bindings", "statement-control-operations", "iif-keyword-state-inputs", _
            "parsed-expression-origins", "parsed-macro-expressions", "bound-expression-symbols"}
        For Slot As Integer = 0 To UBound(Features)
            If ExpressionReceiptCapability(ModuleOrdinal, Features(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: conditional assignment requires " + Features(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = CONDITIONAL_ASSIGNMENT_WORK_LIMIT, ByteCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    WorkLeft += ByteCount * 8
    ' Each indexed input is bounded by the row count. Include the IF indexer's
    ' transient row tables as well as the retained inputs and local row maps.
    ' This deliberately overestimates sparse models before allocating tables.
    Dim As LongInt RowBytes = SizeOf(AssignmentInput) + SizeOf(IfArmInput) + SizeOf(IfConditionInput) + _
        8 * SizeOf(Long) + 8 * SizeOf(UByte)
    Dim As LongInt BaseBytes = ByteCount + (CLngInt(Schema27RowCount) + 1) * RowBytes + _
        (CLngInt(UBound(ContractSymbols)) + 1) * SizeOf(UByte) + _
        (CLngInt(FORMAL_SPAN_FILE_LIMIT) + 1) * (SizeOf(String) + SizeOf(LongInt)) + _
        (Schema27Count("M") + 1) * COMPLETE_IIF_PRIMITIVE_COUNT * SizeOf(CompleteIifPrimitivePolicy)
    If BaseBytes > CONDITIONAL_ASSIGNMENT_MEMORY_LIMIT Then
        RecordAnalysisFailure "fb-linter: conditional assignment scratch limit exceeded": Exit Sub
    End If
    Dim As AssignmentInput Assignments()
    Dim As IfArmInput Arms()
    Dim As IfConditionInput Conditions()
    Dim As LongInt AssignmentCount, ArmCount, ConditionCount
    If IndexAssignmentInputs(Assignments(), AssignmentCount) = 0 OrElse IndexIfArmInputs(Arms(), ArmCount) = 0 OrElse _
       IndexIfConditionInputs(Conditions(), ConditionCount) = 0 OrElse CompleteIifPrepare(WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: conditional assignment source inventories are incomplete for " + RootPath: Exit Sub
    End If
    Dim As Long AssignmentSlots(), FirstArms(), SecondArms()
    Dim As UByte ArmCounts(), UnsafeStatements(), UnsafeProcedures(), MacroExpressions()
    ReDim AssignmentSlots(0 To Schema27RowCount), FirstArms(0 To Schema27RowCount), SecondArms(0 To Schema27RowCount)
    ReDim ArmCounts(0 To Schema27RowCount), UnsafeStatements(0 To Schema27RowCount), UnsafeProcedures(0 To UBound(ContractSymbols))
    ReDim MacroExpressions(0 To Schema27RowCount)
    For Slot As LongInt = 1 To AssignmentCount
        AssignmentSlots(Assignments(Slot).StatementRow) = CLng(Slot)
    Next Slot
    For Slot As LongInt = 1 To ArmCount
        Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(Arms(Slot).ConstructRow, 3))
        If ArmCounts(HeaderRow) < 3 Then ArmCounts(HeaderRow) += 1
        If Arms(Slot).Ordinal = 1 Then FirstArms(HeaderRow) = CLng(Slot)
        If Arms(Slot).Ordinal = 2 Then SecondArms(HeaderRow) = CLng(Slot)
    Next Slot
    Dim As Integer HasErrorControl
    Dim As LongInt RowIndex = Schema27First("CTX")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt KeywordRow = Schema27Find("OPT", Schema27Value(RowIndex, 1), "language-policy", "conditional-expression-keyword")
        Dim As LongInt KeywordMode = Schema27Number(KeywordRow, 4)
        If KeywordRow = 0 OrElse KeywordMode < 0 OrElse KeywordMode > 2 OrElse _
           Schema27Value(KeywordRow, 4) <> LTrim(Str(KeywordMode)) OrElse _
           Schema27Rows(KeywordRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then
            RecordAnalysisFailure "fb-linter: conditional expression keyword snapshot is missing or invalid for " + RootPath: Exit Sub
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Native token origins propagate through the complete parsed expression,
    ' including an interior macro in a binary operand or call argument. Use
    ' those receipts; physical endpoints alone do not prove literal spelling.
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "expression" Then
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 2))
            MacroExpressions(ExpressionRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("SOP")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As String KindText = Schema27Value(RowIndex, 2)
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 1)), ProcedureId = EnumCanonicalSymbolId(Schema27Number(StatementRow, 4))
        If KindText = "on-error-set" OrElse KindText = "on-error-clear" Then HasErrorControl = -1
        If Schema20Choice(KindText, "|goto|gosub|gosub-return|gosub-return-label|on-goto|on-gosub|") AndAlso ProcedureId > 0 Then UnsafeProcedures(ProcedureId) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ASM")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt ProcedureId = EnumCanonicalSymbolId(ContractNodes(Schema27Number(RowIndex, 1)).OwnerId)
        If ProcedureId > 0 Then UnsafeProcedures(ProcedureId) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt NodeId = Schema27Number(RowIndex, 1)
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
            Dim As LongInt TargetId = EnumCanonicalSymbolId(ContractNodes(NodeId).SymbolId)
            If TargetId = 0 Then TargetId = EnumCanonicalSymbolId(ContractNodes(NodeId).StaticTargetId)
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
            Dim As Integer UnsafeCall = (TargetId = 0)
            If TargetId > 0 Then
                With ContractSymbols(TargetId)
                    If .OriginText = "source" AndAlso Schema27Find("F", LTrim(Str(TargetId))) = 0 Then
                        FailureText = "conditional assignment source call contract is missing": Exit Do
                    End If
                    If .ProcedureKind = "destructor" Then UnsafeCall = -1
                    If .OwnerId > 0 AndAlso ContractSymbols(.OwnerId).DestructorId = TargetId Then UnsafeCall = -1
                    If .OriginText = "runtime" AndAlso Schema20Choice(UCase(.NameText), "|FB_STRDELETE|FB_WSTRDELETE|") Then UnsafeCall = -1
                End With
            End If
            If UnsafeCall Then
                If StatementRow > 0 Then
                    UnsafeStatements(StatementRow) = 1
                Else
                    Dim As LongInt ProcedureId = EnumCanonicalSymbolId(ContractNodes(NodeId).OwnerId)
                    If ProcedureId > 0 Then UnsafeProcedures(ProcedureId) = 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    Dim As FormalSpanFinding Pending()
    Dim As String Messages()
    ReDim Pending(0 To 31), Messages(0 To 31)
    Dim As LongInt PendingCount, PendingBytes
    For Slot As LongInt = 1 To ConditionCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt HeaderRow = Conditions(Slot).StatementRow, FirstSlot = FirstArms(HeaderRow), SecondSlot = SecondArms(HeaderRow)
        If HasErrorControl OrElse ArmCounts(HeaderRow) <> 2 OrElse FirstSlot = 0 OrElse SecondSlot = 0 Then Continue For
        Dim As LongInt ProcedureId = EnumCanonicalSymbolId(Schema27Number(HeaderRow, 4))
        If ProcedureId < 1 OrElse UnsafeProcedures(ProcedureId) OrElse UnsafeStatements(HeaderRow) Then Continue For
        If ContractSymbols(ProcedureId).OriginText <> "source" Then Continue For
        If FblintTsvField(Schema27Value(Arms(FirstSlot).PropertyRow, 4), 0) <> "then" OrElse _
           FblintTsvField(Schema27Value(Arms(SecondSlot).PropertyRow, 4), 0) <> "else" OrElse _
           Arms(FirstSlot).ItemCount <> 1 OrElse Arms(SecondSlot).ItemCount <> 1 OrElse _
           Arms(FirstSlot).MacroOriginRow OrElse Arms(SecondSlot).MacroOriginRow Then Continue For
        Dim As LongInt FirstStatement = Arms(FirstSlot).FirstStatementRow, SecondStatement = Arms(SecondSlot).FirstStatementRow
        If FirstStatement = 0 OrElse SecondStatement = 0 OrElse UnsafeStatements(FirstStatement) OrElse UnsafeStatements(SecondStatement) Then Continue For
        Dim As LongInt FirstAssignment = AssignmentSlots(FirstStatement), SecondAssignment = AssignmentSlots(SecondStatement)
        If FirstAssignment = 0 OrElse SecondAssignment = 0 Then Continue For
        If MacroExpressions(Conditions(Slot).ExpressionRow) OrElse MacroExpressions(Assignments(FirstAssignment).LeftRow) OrElse _
           MacroExpressions(Assignments(SecondAssignment).LeftRow) OrElse MacroExpressions(Assignments(FirstAssignment).RightRow) OrElse _
           MacroExpressions(Assignments(SecondAssignment).RightRow) Then Continue For
        Dim As SemanticExpressionFact FirstDestination, SecondDestination
        Dim As CompleteIifNativeType FirstType, SecondType, FirstLeft, SecondLeft, ResultType, ConditionType
        If ConditionalAssignmentInput(Assignments(FirstAssignment), FirstDestination, FirstType, FirstLeft, WorkLeft, FailureText) = 0 OrElse _
           ConditionalAssignmentInput(Assignments(SecondAssignment), SecondDestination, SecondType, SecondLeft, WorkLeft, FailureText) = 0 Then Continue For
        Dim As LongInt SymbolId = EnumCanonicalSymbolId(FirstDestination.SymbolId)
        If SymbolId <> EnumCanonicalSymbolId(SecondDestination.SymbolId) OrElse ConditionalAssignmentLocal(SymbolId, ProcedureId) = 0 Then Continue For
        If CompleteIifEqual(FirstLeft, SecondLeft) = 0 Then Continue For
        If CompleteIifReadType(Conditions(Slot).ExpressionRow, ConditionType, WorkLeft, FailureText) = 0 Then Continue For
        If ConditionalAssignmentScalar(ConditionType) = 0 Then Continue For
        Dim As LongInt ModuleOrdinal = Schema27Rows(HeaderRow).ModuleOrdinal
        If CompleteIifCommonType(ModuleOrdinal, FirstType, SecondType, ResultType, WorkLeft, FailureText) = 0 OrElse _
           CompleteIifEqual(FirstLeft, ResultType) = 0 Then Continue For
        Dim As LongInt KeywordRow = Schema27Find("OPT", Schema27Value(HeaderRow, 6), "language-policy", "conditional-expression-keyword")
        If KeywordRow = 0 Then FailureText = "conditional expression keyword snapshot is missing": Exit For
        Dim As LongInt KeywordMode = Schema27Number(KeywordRow, 4)
        If KeywordMode < 0 OrElse KeywordMode > 2 Then FailureText = "conditional expression keyword snapshot is invalid": Exit For
        If KeywordMode = 0 Then Continue For
        Dim As String KeywordText = IIf(KeywordMode = 2, "__IIF", "IIF")
        Dim As String ConditionText, FirstText, SecondText
        If ConditionalAssignmentText(Conditions(Slot).ExpressionRow, ConditionText, SourceBytes(), Files(), FileCount, WorkLeft, FailureText) = 0 OrElse _
           ConditionalAssignmentText(Assignments(FirstAssignment).RightRow, FirstText, SourceBytes(), Files(), FileCount, WorkLeft, FailureText) = 0 OrElse _
           ConditionalAssignmentText(Assignments(SecondAssignment).RightRow, SecondText, SourceBytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Continue For
        Dim As LongInt LocationRow = Schema27Find("LOC", "statement", Schema27Value(HeaderRow, 1), "opening-token")
        If Schema27Value(LocationRow, 11) <> "mapped" Then Continue For
        Dim As FormalSpanFinding Site
        Dim As String OpeningText
        If UnusedRoundingLocation(LocationRow, Site, OpeningText, SourceBytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
        If UCase(OpeningText) <> "IF" Then FailureText = "conditional assignment IF anchor contradicts the native keyword": Exit For
        Dim As LongInt SuggestedLength = Site.ColumnNumber - 1 + Len(ContractSymbols(SymbolId).NameText) + _
            Len(KeywordText) + Len(ConditionText) + Len(FirstText) + Len(SecondText) + 9
        If Options.MaxLineLength > 0 AndAlso SuggestedLength > Options.MaxLineLength Then Continue For
        If PendingCount >= CONDITIONAL_ASSIGNMENT_SITE_LIMIT Then FailureText = "conditional assignment site limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then
            Dim As LongInt Capacity = (CLngInt(UBound(Pending)) + 1) * 2
            If Capacity > CONDITIONAL_ASSIGNMENT_SITE_LIMIT Then Capacity = CONDITIONAL_ASSIGNMENT_SITE_LIMIT
            If BaseBytes + PendingBytes + Capacity * (SizeOf(FormalSpanFinding) + SizeOf(String)) > CONDITIONAL_ASSIGNMENT_MEMORY_LIMIT Then
                FailureText = "conditional assignment finding storage exceeds its limit": Exit For
            End If
            ReDim Preserve Pending(0 To Capacity - 1): ReDim Preserve Messages(0 To UBound(Pending))
        End If
        Pending(PendingCount) = Site
        Messages(PendingCount) = "Both IF arms assign one scalar value to local '" + ContractSymbols(SymbolId).NameText + _
            "'. Review an " + KeywordText + " expression preserving the native destination type and selected-arm evaluation. No automatic rewrite."
        PendingBytes += Len(Site.Path) + Len(Messages(PendingCount))
        If BaseBytes + PendingBytes + (CLngInt(UBound(Pending)) + 1) * (SizeOf(FormalSpanFinding) + SizeOf(String)) > CONDITIONAL_ASSIGNMENT_MEMORY_LIMIT Then
            FailureText = "conditional assignment finding storage exceeds its limit": Exit For
        End If
        PendingCount += 1
    Next Slot
    If WorkLeft < 0 Then FailureText = "conditional assignment work budget exceeded"
    FileCount = 0: ByteCount = 0
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, Messages(Slot)) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: conditional assignment publication limit exceeded": Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, Messages(Slot), "assignment"
    Next Slot
End Sub

#EndIf
' end of fb_linter_conditional_assignment.bi
