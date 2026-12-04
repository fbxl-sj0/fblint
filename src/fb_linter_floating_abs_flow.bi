' Project: fb-linter floating absolute-value statements
' File: fb_linter_floating_abs_flow.bi
' Purpose: Prove signed choices in accepted IF assignments and function results.
' Responsibilities: Complete arm membership, matching actions and staged advice.
' This file intentionally does NOT parse branch spelling or rewrite control flow.
#Ifndef FB_LINTER_FLOATING_ABS_FLOW_BI
#Define FB_LINTER_FLOATING_ABS_FLOW_BI

Enum FloatingAbsActionKind
    FLOAT_ABS_ACTION_NONE
    FLOAT_ABS_ACTION_COPY
    FLOAT_ABS_ACTION_RETURN
    FLOAT_ABS_ACTION_RESULT
End Enum

Type FloatingAbsAction
    Kind As Integer
    TargetKey As String
    Value As SemanticExpressionFact
    Destination As SemanticExpressionFact
End Type

Private Function FloatingAbsDestinationKey(ByRef Storage As AssignmentStorage, NodeRows() As Long, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    Dim As String StorageKeys()
    If SelfAssignmentKeys(Storage, NodeRows(), StorageKeys(), WorkLeft, FailureText) = 0 Then Return ""
    Dim As UByte Pure()
    ReDim Pure(0 To Storage.NodeCount)
    Pure(0) = 1
    For Identity As LongInt = Storage.NodeCount To 1 Step -1
        If SemanticValueSpendWork(WorkLeft, "floating absolute-value destination budget exceeded", FailureText) = 0 Then Return ""
        Dim As String Payload = Schema27Value(NodeRows(Storage.NodeBase + Identity), 4)
        If FblintTsvField(Payload, 15) <> "complete" Then Continue For
        Dim As LongInt LeftId = ValLng(FblintTsvField(Payload, 13)), RightId = ValLng(FblintTsvField(Payload, 14))
        If Pure(LeftId) = 0 OrElse Pure(RightId) = 0 Then Continue For
        Dim As LongInt ClassId = ValLng(FblintTsvField(Payload, 0))
        Dim As String Code = FblintTsvField(Payload, 4)
        Select Case ClassId
        Case 3
            If Schema20Choice(Code, "|add|subtract|multiply|integer-divide|modulo|and|or|logical-and|logical-or|xor|equivalence|implication|shift-left|shift-right|") = 0 Then Continue For
        Case 4
            If Schema20Choice(Code, "|negate|unary-plus|not|logical-not|") = 0 Then Continue For
        Case 5, 6, 16, 17, 18, 19, 20, 23
            ' Address identity permits ordinary global and reference storage.
            ' It does not assume the stored value is stable or read it early.
        Case Else: Continue For
        End Select
        Pure(Identity) = 1
    Next Identity
    If Pure(Storage.LeftRoot) = 0 Then Return ""
    Return StorageKeys(Storage.LeftRoot)
End Function

Private Function FloatingAbsActionRead(ByRef Arm As IfArmInput, Assignments() As AssignmentStorage, AssignmentSlots() As Long, NodeRows() As Long, _
    Results() As FunctionResultInput, ByRef Keys As FloatingAccuracyContext, ByRef Action As FloatingAbsAction, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Arm.ItemCount <> 1 OrElse Arm.FirstStatementRow = 0 Then Return 0
    Dim As LongInt StatementRow = Arm.FirstStatementRow, AssignmentSlot = AssignmentSlots(StatementRow)
    If AssignmentSlot > 0 Then
        Dim As AssignmentInput InputFact = Assignments(AssignmentSlot).Input
        Dim As String Payload = Schema27Value(InputFact.PropertyRow, 4)
        If FblintTsvField(Payload, 2) <> "copy" OrElse FblintTsvField(Payload, 3) <> "assign" OrElse _
           FblintTsvField(Payload, 4) <> "builtin" OrElse InputFact.TargetRow <> 0 Then Return 0
        If SemanticExpressionRead(Schema27Number(InputFact.LeftRow, 1), Action.Destination) = 0 OrElse _
           SemanticExpressionRead(Schema27Number(InputFact.RightRow, 1), Action.Value) = 0 Then
            FailureText = "floating absolute-value assignment input is unavailable": Return 0
        End If
        If SemanticExpressionIsNumeric(Action.Destination) = 0 Then Return 0
        Action.TargetKey = FloatingAbsDestinationKey(Assignments(AssignmentSlot), NodeRows(), WorkLeft, FailureText)
        If Len(Action.TargetKey) = 0 Then Return 0
        Action.Kind = FLOAT_ABS_ACTION_COPY
        Return -1
    End If
    If Results(StatementRow).PropertyRow = 0 OrElse Results(StatementRow).ReferenceForm <> "value" OrElse _
       Results(StatementRow).ExpressionId = 0 Then Return 0
    Dim As String ProcedureText = LTrim(Str(Results(StatementRow).ProcedureId))
    Dim As LongInt SignatureRow = Schema27Find("F", ProcedureText)
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", ProcedureText, "value")
    If SignatureRow = 0 OrElse TypeRow = 0 Then FailureText = "floating absolute-value result signature is unavailable": Return 0
    Dim As ConversionNumericType ResultType
    ' This classifies storage only; it never evaluates a wide integer value.
    ' Boolean and wide destinations keep their existing post-choice conversion.
    If Schema27Number(SignatureRow, 6) <> 0 OrElse Schema27Number(TypeRow, 5) <> 0 OrElse _
       Schema27Number(TypeRow, 6) <> 0 OrElse NumericSemanticType(Schema27Number(SignatureRow, 7), _
       Schema27Number(SignatureRow, 8), ResultType, Schema27Rows(SignatureRow).ModuleOrdinal, -1, -1) = 0 Then Return 0
    If Schema27Number(TypeRow, 9) * 8 <> ResultType.BitWidth Then
        FailureText = "floating absolute-value result storage disagrees with its type": Return 0
    End If
    If SemanticExpressionRead(Results(StatementRow).ExpressionId, Action.Value) = 0 Then
        FailureText = "floating absolute-value result expression is unavailable": Return 0
    End If
    If Action.Value.StatementRow <> StatementRow Then FailureText = "floating absolute-value result owner differs": Return 0
    Action.TargetKey = "result:" + ProcedureText
    Action.Kind = IIf(Results(StatementRow).StyleText = "return", FLOAT_ABS_ACTION_RETURN, FLOAT_ABS_ACTION_RESULT)
    Return -1
End Function

Private Function FloatingAbsHeaderSite(ByRef Arm As IfArmInput, ByRef Site As FormalSpanFinding, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String HeaderText = Schema27Value(Arm.HeaderRow, 1), AnchorText
    Dim As LongInt LocationRow = Schema27Find("LOC", "statement", HeaderText, "opening-token")
    If Schema27Value(LocationRow, 11) <> "mapped" Then
        Dim As LongInt MacroRow = Schema27Find("MR", "statement", HeaderText, "start")
        If MacroRow = 0 Then MacroRow = Arm.MacroOriginRow
        If MacroRow > 0 Then
            If DeniedApiMacroSite(Schema27Number(MacroRow, 3), LocationRow, AnchorText, WorkLeft, FailureText, -1) = 0 Then Return 0
        End If
    End If
    If LocationRow = 0 Then FailureText = "floating absolute-value IF has no physical opening": Return 0
    Return UnusedRoundingLocation(LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText)
End Function

Private Function FloatingAbsCollectStatements(ByRef Keys As FloatingAccuracyContext, Blocked() As UByte, _
    Sites() As FormalSpanFinding, Messages() As String, Rules() As String, ByRef SiteCount As LongInt, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String Required(0 To 5) = {"if-arm-inputs", "if-condition-inputs", "source-assignment-inputs", _
        "function-result-inputs", "assignment-storage-trees", "assignment-initializers"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Position As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Position)) = 0 Then
                FailureText = "floating absolute-value statements need " + Required(Position): Return 0
            End If
        Next Position
    Next ModuleOrdinal
    Dim As LongInt RowIndex = Schema27First("BLK")
    Dim As Integer HasIf
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "floating absolute-value construct budget exceeded", FailureText) = 0 Then Return 0
        If Schema27Value(RowIndex, 5) = "if" Then HasIf = -1: Exit Do
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If HasIf = 0 Then Return -1
    Dim As IfArmInput Arms()
    Dim As IfConditionInput Conditions()
    Dim As AssignmentStorage Assignments()
    Dim As Long NodeRows()
    Dim As FunctionResultInput Results()
    Dim As LongInt ArmCount, ConditionCount, AssignmentCount, NodeCount
    If IndexIfArmInputs(Arms(), ArmCount, WorkLeft) = 0 OrElse _
       IndexIfConditionInputs(Conditions(), ConditionCount) = 0 OrElse _
       IndexAssignmentStorage(Assignments(), AssignmentCount, NodeRows(), NodeCount) = 0 OrElse _
       IndexFunctionResultInputs(Results()) = 0 Then
        FailureText = "floating absolute-value statement receipts are incomplete": Return 0
    End If
    ' Each index owns its scratch. Lookup rows avoid source-range scans and
    ' preserve arm ownership when nested constructs interleave their records.
    Dim As Long ElseArms(), AssignmentSlots(), ConditionRows()
    ReDim ElseArms(0 To Schema27RowCount), AssignmentSlots(0 To Schema27RowCount), ConditionRows(0 To Schema27RowCount)
    For Slot As LongInt = 1 To ArmCount
        If SemanticValueSpendWork(WorkLeft, "floating absolute-value arm index budget exceeded", FailureText) = 0 Then Return 0
        If Arms(Slot).Ordinal = 2 Then ElseArms(Arms(Slot).ConstructRow) = CLng(Slot)
    Next Slot
    For Slot As LongInt = 1 To ConditionCount
        If SemanticValueSpendWork(WorkLeft, "floating absolute-value condition index budget exceeded", FailureText) = 0 Then Return 0
        ConditionRows(Conditions(Slot).StatementRow) = CLng(Conditions(Slot).ExpressionRow)
    Next Slot
    For Slot As LongInt = 1 To AssignmentCount
        If SemanticValueSpendWork(WorkLeft, "floating absolute-value assignment index budget exceeded", FailureText) = 0 Then Return 0
        Dim As LongInt StatementRow = Assignments(Slot).Input.StatementRow
        If AssignmentSlots(StatementRow) = 0 Then
            AssignmentSlots(StatementRow) = CLng(Slot)
        Else
            ' One statement with several assignments is not a single choice.
            AssignmentSlots(StatementRow) = -1
        End If
    Next Slot
    For Slot As LongInt = 1 To ArmCount
        If SemanticValueSpendWork(WorkLeft, "floating absolute-value branch budget exceeded", FailureText) = 0 Then Return 0
        If Arms(Slot).Ordinal <> 1 Then Continue For
        Dim As LongInt ConstructRow = Arms(Slot).ConstructRow
        Dim As String ConstructText = Schema27Value(ConstructRow, 1), OwnerText = Schema27Value(ConstructRow, 4)
        Dim As LongInt EndRow = Schema27Find("K", "symbol", OwnerText, "if-end:" + ConstructText)
        Dim As String EndText = Schema27Value(EndRow, 4)
        Dim As Integer ArmTotal = CInt(ValLng(FblintTsvField(EndText, 0)))
        Dim As Integer HasElse = CInt(ValLng(FblintTsvField(EndText, 1)))
        If (ArmTotal <> 1 OrElse HasElse) AndAlso (ArmTotal <> 2 OrElse HasElse = 0) Then Continue For
        Dim As LongInt ConditionRow = ConditionRows(Arms(Slot).HeaderRow)
        Dim As SemanticExpressionFact Condition, Subject
        If ConditionRow = 0 OrElse SemanticExpressionRead(Schema27Number(ConditionRow, 1), Condition) = 0 Then
            FailureText = "floating absolute-value IF condition is unavailable": Return 0
        End If
        Dim As Integer NegativeOnTrue
        If FloatingAccuracySignTest(Condition, Keys, Subject, NegativeOnTrue, WorkLeft, FailureText) = 0 Then
            If Len(FailureText) Then Return 0
            Continue For
        End If
        Dim As FloatingAbsAction TrueAction, FalseAction
        If FloatingAbsActionRead(Arms(Slot), Assignments(), AssignmentSlots(), NodeRows(), Results(), Keys, TrueAction, WorkLeft, FailureText) = 0 Then
            If Len(FailureText) Then Return 0
            Continue For
        End If
        If HasElse Then
            Dim As LongInt ElseSlot = ElseArms(ConstructRow)
            If ElseSlot = 0 Then FailureText = "floating absolute-value ELSE is unavailable": Return 0
            If FloatingAbsActionRead(Arms(ElseSlot), Assignments(), AssignmentSlots(), NodeRows(), Results(), Keys, FalseAction, WorkLeft, FailureText) = 0 Then
                If Len(FailureText) Then Return 0
                Continue For
            End If
            If TrueAction.Kind <> FalseAction.Kind OrElse TrueAction.TargetKey <> FalseAction.TargetKey Then Continue For
        Else
            ' A missing ELSE preserves the current destination. It represents
            ' the other choice only when that destination is the tested value.
            If TrueAction.Kind <> FLOAT_ABS_ACTION_COPY OrElse _
               FloatingAccuracyEqual(TrueAction.Destination, Subject, Keys, WorkLeft) = 0 Then Continue For
            FalseAction.Value = TrueAction.Destination
        End If
        Dim As Integer Pattern = FloatingAccuracySignedChoice(Condition, TrueAction.Value, FalseAction.Value, Subject, Keys, WorkLeft, FailureText, -1)
        If Len(FailureText) Then Return 0
        If Pattern = 0 OrElse Blocked(Pattern) Then Continue For
        If SiteCount > UBound(Sites) Then FailureText = "floating absolute-value finding limit exceeded": Return 0
        If FloatingAbsHeaderSite(Arms(Slot), Sites(SiteCount), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
        Rules(SiteCount) = FloatingAccuracyRule(Pattern)
        Messages(SiteCount) = "Compiler-owned IF arms: " + FloatingAccuracyMessage(Pattern, Subject)
        SiteCount += 1
    Next Slot
    Return -1
End Function

#EndIf
' end of fb_linter_floating_abs_flow.bi
