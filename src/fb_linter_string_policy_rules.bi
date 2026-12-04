' Project: fb-linter
' File: fb_linter_string_policy_rules.bi
' Purpose: Review selected slicing counts and two-sided ANY trimming.
' Responsibilities: Runtime identities, signed values and reachable operations.
' This file intentionally does NOT guess built-ins from call spelling.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_STRING_POLICY_RULES_BI
#Define FB_LINTER_STRING_POLICY_RULES_BI

' Negative MID length means the remaining text in FBC's narrow, wide and
' Unicode contracts. Only a negative start is reviewed there. LEFT/RIGHT
' select a count whose negative value produces an empty slice.
Private Function StringPolicySliceOrdinal(ByRef RuntimeText As String) As Integer
    Select Case RuntimeText
    Case "fb_LEFT", "fb_WstrLeft", "fb_UStrLeft", "fb_RIGHT", "fb_WstrRight", "fb_UStrRight": Return 1
    Case "fb_StrMid", "fb_WstrMid", "fb_UStrMid", "fb_StrAssignMid", "fb_UStrAssignMid": Return 1
    Case "fb_WstrAssignMid": Return 2
    End Select
    Return -1
End Function

' MID's narrow argument is a counted descriptor, even for a literal with
' embedded zeros. Wide replacement scans a terminated sequence. Converting
' between these inputs can scan or change units; non-ASCII conversions stay
' unknown. UString counts decoded scalars and needs its own conversion proof.
' A mismatch reviews the requested count, without assuming destination space.
Private Function StringPolicyMidMismatch(ByVal NodeId As LongInt, ByRef RuntimeText As String, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As Integer CountOrdinal, SourceOrdinal, WideTarget
    Select Case RuntimeText
    Case "fb_StrAssignMid": CountOrdinal = 2: SourceOrdinal = 3
    Case "fb_WstrAssignMid": CountOrdinal = 3: SourceOrdinal = 4: WideTarget = -1
    Case Else: Return 0
    End Select
    Dim As ULongInt CountValue, StartValue
    Dim As Integer NegativeValue
    Dim As LongInt InputId = MemorySizeArgument(NodeId, CountOrdinal, WorkLeft)
    If MemorySizeInteger(InputId, CountValue, NegativeValue) = 0 OrElse NegativeValue OrElse CountValue = 0 Then Return 0
    InputId = MemorySizeArgument(NodeId, CountOrdinal - 1, WorkLeft)
    If MemorySizeInteger(InputId, StartValue, NegativeValue) AndAlso (NegativeValue OrElse StartValue = 0) Then Return 0
    Dim As LongInt ExpressionRow = MemorySemanticArgumentExpression(NodeId, SourceOrdinal, WorkLeft)
    Dim As LongInt LengthValue
    Dim As Integer StopAtZero = WideTarget Or (Schema27Value(NumericSemanticValue(ExpressionRow), 3) = "wide-units")
    If FixedStringNarrowLength(ExpressionRow, LengthValue, WorkLeft, StopAtZero, WideTarget) = 0 OrElse LengthValue = 0 Then Return 0
    Return CountValue <> CULngInt(LengthValue)
End Function

Sub RunStringPolicyChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse _
       (RuleIsEnabled("FBL513", "strings") = 0 AndAlso RuleIsEnabled("FBL514", "strings") = 0 AndAlso RuleIsEnabled("FBL516", "strings") = 0) Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-call-argument-inputs"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: selected string policy inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As CompilerControlBlock Blocks()
    Dim As LongInt BlockCount, FlowWork
    Dim As String FailureText
    If IndexCompilerControlFlow(Blocks(), BlockCount, FlowWork, FailureText) = 0 Then _
        RecordAnalysisFailure "fb-linter: string policy " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    Dim As LongInt Reachable()
    Dim As UByte UnknownPhases(), NoReturnProcedures(), Pending()
    If ApplyCompilerNoReturnCalls(Blocks(), BlockCount, Reachable(), UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then _
        RecordAnalysisFailure "fb-linter: string policy reachability is incomplete for " + RootPath: Exit Sub
    ReDim Pending(0 To UBound(ContractNodes))
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As String RuntimeText = FileCallRuntime(NodeId)
        If Len(RuntimeText) = 0 Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
        If Schema27Number(PhaseRow, 4) <> 1 OrElse Slot < 1 OrElse UnknownPhases(PhaseRow) OrElse Reachable(Slot) = 0 Then Continue For
        Select Case RuntimeText
        Case "fb_TrimAny", "fb_WstrTrimAny", "fb_UStrTrimAny": Pending(NodeId) Or= 1
        End Select
        If StringPolicyMidMismatch(NodeId, RuntimeText, WorkLeft) Then Pending(NodeId) Or= 4
        Dim As Integer Ordinal = StringPolicySliceOrdinal(RuntimeText)
        If Ordinal < 0 Then Continue For
        Dim As LongInt InputId = MemorySizeArgument(NodeId, Ordinal, WorkLeft)
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        ' Read the selected value directly. Peeling a conversion could replace
        ' its signed result with an earlier unsigned or floating operand.
        If MemorySizeInteger(InputId, Magnitude, NegativeValue) AndAlso NegativeValue AndAlso Magnitude > 0 Then Pending(NodeId) Or= 2
    Next NodeId
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: string policy work budget exhausted for " + RootPath: Exit Sub
    For NodeId As LongInt = 1 To UBound(Pending)
        If Pending(NodeId) And 1 Then MemorySemanticReport RootPath, NodeId, "FBL516", _
            "selected ANY trim removes its character set from both ends; review whether one-sided trimming expresses the intended format.", "strings"
        If Pending(NodeId) And 4 Then MemorySemanticReport RootPath, NodeId, "FBL514", _
            "selected MID replacement count differs from its known literal length; review prefix truncation or a partial replacement.", "strings"
        If Pending(NodeId) And 2 Then MemorySemanticReport RootPath, NodeId, "FBL513", _
            "compiler-selected slice count or starting position is negative and produces no text; review the intended range.", "strings"
    Next NodeId
End Sub

#EndIf
' end of fb_linter_string_policy_rules.bi
