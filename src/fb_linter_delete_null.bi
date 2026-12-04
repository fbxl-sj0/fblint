' Project: fb-linter compiler-owned deletion policies
' File: fb_linter_delete_null.bi
' Purpose: Review a null test whose sole selected statement deletes that pointer.
' Responsibilities: IF-arm coverage, original pointer identity and physical sites.
' This file intentionally does NOT parse IF text or make deletion unconditional.
#Ifndef FB_LINTER_DELETE_NULL_BI
#Define FB_LINTER_DELETE_NULL_BI
#Include Once "fb_linter_semantic_if_arms.bi"
#Include Once "fb_linter_semantic_if_conditions.bi"
#Include Once "fb_linter_semantic_keywords.bi"

Type DeleteNullFinding
    Site As FormalSpanFinding
    OnlyNull As Integer
End Type

' Bound pending sites independently of the model's expression count.
Const DELETE_NULL_FINDING_LIMIT As LongInt = 100000

Private Function DeleteNullMessage(ByVal OnlyNull As Integer) As String
    If OnlyNull Then Return "This sole Delete runs only when its pointer is null and therefore has no deletion effect. Review the condition; making deletion unconditional would change behavior."
    Return "Delete already ignores a null pointer, including before destructor and selected deallocator calls. Review this explicit non-null guard; preserve Else arms and pointer evaluation. No automatic rewrite."
End Function

Private Function DeleteNullValue(ByVal ExpressionRow As LongInt, ByRef Graph As PointerGuardGraph, _
    ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        Dim As LongInt WrittenRow = ExpressionRow
        ExpressionRow = PointerGuardResolve(ExpressionRow, Graph, WorkLeft)
        If ExpressionRow = 0 Then Return 0
        Dim As LongInt OperandRow = Graph.Entries(Schema27Number(ExpressionRow, 1)).OperandRow
        If Schema27Value(OperandRow, 2) <> "group" Then
            ' A nested member selection mutates its native FIELD tree in place.
            ' Its predecessor can retain the intermediate aggregate dtype while
            ' both native snapshots describe the final pointer member. Use the
            ' completed source expression for type classification, and let the
            ' common native storage key prove its actual identity separately.
            If (Schema27Number(WrittenRow, 12) And &H1E0) <> 0 Then Return WrittenRow
            Return ExpressionRow
        End If
        ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        If Depth = MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    Next Depth
    Return 0
End Function

Private Function DeleteNullCondition(ByVal ExpressionRow As LongInt, ByRef Graph As PointerGuardGraph, _
    ByRef KeyText As String, ByRef OnlyNull As Integer, ByRef WorkLeft As LongInt) As Integer
    ExpressionRow = DeleteNullValue(ExpressionRow, Graph, WorkLeft)
    If ExpressionRow = 0 Then Return 0
    If (Schema27Number(ExpressionRow, 12) And &H1E0) <> 0 Then
        KeyText = PointerGuardKey(ExpressionRow, Graph, WorkLeft)
        OnlyNull = 0
        Return Len(KeyText) > 0
    End If
    If PointerGuardBuiltin(ExpressionRow) = 0 Then Return 0
    Dim As LongInt OperandRow = Graph.Entries(Schema27Number(ExpressionRow, 1)).OperandRow
    Dim As String OperationText = Schema27Value(OperandRow, 3)
    If Schema27Value(OperandRow, 2) <> "binary" OrElse _
       Schema20Choice(OperationText, "|equal|not-equal|") = 0 Then Return 0
    Dim As LongInt LeftRow = DeleteNullValue(Schema27Find("E", Schema27Value(OperandRow, 4)), Graph, WorkLeft)
    Dim As LongInt RightRow = DeleteNullValue(Schema27Find("E", Schema27Value(OperandRow, 5)), Graph, WorkLeft)
    Dim As LongInt PointerRow, ValueRow
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    ' A typed null such as CPtr(T Ptr, 0) is itself pointer-typed. Prove the
    ' opposite value is zero before choosing the tested storage, in either
    ' operand order; taking the first pointer would mistake null for storage.
    If (Schema27Number(LeftRow, 12) And &H1E0) <> 0 Then
        If NumericSemanticInteger(RightRow, Magnitude, NegativeValue) AndAlso Magnitude = 0 Then
            PointerRow = LeftRow: ValueRow = RightRow
        End If
    End If
    If PointerRow = 0 AndAlso (Schema27Number(RightRow, 12) And &H1E0) <> 0 Then
        If NumericSemanticInteger(LeftRow, Magnitude, NegativeValue) AndAlso Magnitude = 0 Then
            PointerRow = RightRow: ValueRow = LeftRow
        End If
    End If
    If PointerRow = 0 Then Return 0
    KeyText = PointerGuardKey(PointerRow, Graph, WorkLeft)
    OnlyNull = (OperationText = "equal")
    Return Len(KeyText) > 0
End Function

Private Function DeleteNullIndex(Releases() As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ReDim Releases(0 To Schema27RowCount)
    Dim As UByte Accepted()
    ReDim Accepted(0 To Schema27RowCount)
    Dim As String Keywords()
    If EmptyBodyKeywordNames(Keywords()) = 0 Then
        FailureText = "null deletion keyword identities are incomplete": Return 0
    End If
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "memory-release-kind" Then
            Dim As String Identity = Schema27Value(RowIndex, 2)
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "expression", Identity), 3))
            If StatementRow = 0 OrElse EmptyBodyKeyword(StatementRow, Keywords()) <> "DELETE" OrElse Releases(StatementRow) <> 0 Then
                FailureText = "null deletion operand ownership is incomplete": Return 0
            End If
            Releases(StatementRow) = Schema27Find("E", Identity)
            If Releases(StatementRow) = 0 Then FailureText = "null deletion operand is missing": Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String NodeText = Schema27Value(RowIndex, 1)
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", NodeText), 3))
        If StatementRow > 0 AndAlso Releases(StatementRow) > 0 Then
            Dim As LongInt PhaseRow = MemorySemanticPhase(Schema27Number(RowIndex, 1))
            If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then
                FailureText = "null deletion native phase is not accepted": Return 0
            End If
            Accepted(StatementRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String Identity = Schema27Value(RowIndex, 1)
        If EmptyBodyKeyword(RowIndex, Keywords()) = "DELETE" AndAlso _
           Schema27Value(Schema27Find("STE", Identity), 3) = "parsed" Then
            If Releases(RowIndex) = 0 OrElse Accepted(RowIndex) = 0 Then
                FailureText = "null deletion source/native coverage is incomplete": Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "null deletion index budget exceeded": Return 0
    Return -1
End Function

Sub RunDeleteNullChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-PTR-047"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "ptr") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: null deletion requires a complete native model for " + RootPath: Exit Sub
    End If
    Dim As String Capabilities(0 To 5) = {"if-arm-inputs", "if-condition-inputs", "parsed-storage-families", _
        "parsed-expression-origins", "pointer-access-origins", "lowered-ast"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Capabilities)
            If ExpressionReceiptCapability(ModuleOrdinal, Capabilities(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: null deletion requires " + Capabilities(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As String FailureText
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ArmCount, InputCount
    Dim As IfArmInput Arms()
    Dim As IfConditionInput Inputs()
    If IndexIfArmInputs(Arms(), ArmCount) = 0 OrElse IndexIfConditionInputs(Inputs(), InputCount) = 0 Then
        RecordAnalysisFailure "fb-linter: null deletion IF coverage is incomplete for " + RootPath: Exit Sub
    End If
    ' An empty arm inventory needs no pointer projection. The independent IF
    ' closure validators above still prevent missing constructs becoming quiet.
    If ArmCount = 0 Then Exit Sub
    Dim As LongInt InputSlots(), Releases(), MaxExpressionId, OriginHeads(), NextOrigins()
    ReDim InputSlots(0 To Schema27RowCount)
    For Slot As LongInt = 1 To InputCount
        InputSlots(Inputs(Slot).StatementRow) = Slot
    Next Slot
    If DeleteNullIndex(Releases(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As UByte Unevaluated()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    Erase OriginHeads: Erase NextOrigins
    Dim As PointerGuardGraph Graph
    If PointerGuardIndex(Graph, Unevaluated(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As DeleteNullFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To ArmCount
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "null deletion arm budget exceeded": Exit For
        If FblintTsvField(Schema27Value(Arms(Slot).PropertyRow, 4), 0) = "else" OrElse _
           Arms(Slot).ItemCount <> 1 OrElse Arms(Slot).FirstStatementRow = 0 Then Continue For
        Dim As LongInt ReleaseRow = Releases(Arms(Slot).FirstStatementRow)
        If ReleaseRow = 0 Then Continue For
        Dim As LongInt InputSlot = InputSlots(Arms(Slot).HeaderRow)
        If InputSlot = 0 Then FailureText = "null deletion condition owner is unavailable": Exit For
        Dim As String ConditionKey, ReleaseKey
        Dim As Integer OnlyNull
        If DeleteNullCondition(Inputs(InputSlot).ExpressionRow, Graph, ConditionKey, OnlyNull, WorkLeft) = 0 Then Continue For
        ReleaseKey = PointerGuardKey(ReleaseRow, Graph, WorkLeft)
        If Len(ReleaseKey) = 0 OrElse ConditionKey <> ReleaseKey Then Continue For
        If WorkLeft < 0 Then FailureText = "null deletion storage budget exceeded": Exit For
        If PendingCount >= DELETE_NULL_FINDING_LIMIT Then FailureText = "null deletion finding limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        Dim As LongInt LocationRow = Arms(Slot).LocationRow
        If Schema27Value(LocationRow, 11) <> "mapped" AndAlso Arms(Slot).MacroOriginRow > 0 Then
            Dim As String NameText
            If DeniedApiMacroSite(Schema27Number(Arms(Slot).MacroOriginRow, 3), LocationRow, NameText, WorkLeft, FailureText, -1) = 0 Then Exit For
        End If
        Dim As String Coordinates
        For FieldIndex As Integer = 4 To 11
            If FieldIndex > 4 Then Coordinates += Chr(9)
            Coordinates += Schema27Value(LocationRow, FieldIndex)
        Next FieldIndex
        If DeniedApiConstructionSite(Coordinates, Pending(PendingCount).Site, Files(), SourceBytes(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
        Pending(PendingCount).OnlyNull = OnlyNull
        PendingCount += 1
    Next Slot
    If WorkLeft < 0 Then FailureText = "null deletion work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        Dim As String MessageText = DeleteNullMessage(Pending(Slot).OnlyNull)
        With Pending(Slot).Site
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: null deletion publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        Dim As String MessageText = DeleteNullMessage(Pending(Slot).OnlyNull)
        With Pending(Slot).Site
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "ptr", SEVERITY_INFO
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_delete_null.bi
