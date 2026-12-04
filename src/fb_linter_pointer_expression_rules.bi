' Project: fb-linter
' File: fb_linter_pointer_expression_rules.bi
' Purpose: Review compiler-selected pointer operations and representations.
' Responsibilities: Original cast operands, target widths and address inputs.
' This file intentionally does NOT guess pointer types from source spelling.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_POINTER_EXPRESSION_RULES_BI
#Define FB_LINTER_POINTER_EXPRESSION_RULES_BI

Function PointerExpressionRulesEnabled() As Integer
    Return (RuleIsEnabled("FBL-PTR-013", "ptr") OrElse RuleIsEnabled("FBL-PTR-014", "ptr") OrElse _
        RuleIsEnabled("FBL-PTR-015", "ptr") OrElse RuleIsEnabled("FBL-PTR-016", "ptr") OrElse _
        RuleIsEnabled("FBL-PTR-018", "ptr") OrElse RuleIsEnabled("FBL-PTR-025", "ptr") OrElse _
        RuleIsEnabled("FBL-PTR-026", "ptr") OrElse RuleIsEnabled("FBL-PTR-029", "ptr") OrElse _
        RuleIsEnabled("FBL-PTR-030", "ptr") OrElse RuleIsEnabled("FBL752", "portability"))
End Function

' -------------------------------------------------------------------------
' Parsed operand identities and unevaluated size inputs
' -------------------------------------------------------------------------

Function PointerExpressionAllocation(ByVal ExpressionRow As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If ExpressionRow = 0 OrElse Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    Dim As String KindText = Schema27Value(OperandRow, 2)
    If KindText = "cast" OrElse KindText = "group" Then
        Dim As LongInt InputRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        ' A built-in pointer cast preserves the direct allocation origin.
        ' Integer round trips and application conversion operators do not.
        If (Schema27Number(ExpressionRow, 12) And &H1E0) = &H20 AndAlso _
           (Schema27Number(InputRow, 12) And &H1E0) = &H20 Then _
            Return PointerExpressionAllocation(InputRow, WorkLeft, Depth + 1)
        Return 0
    End If
    If Schema27Number(ExpressionRow, 8) <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Return 0
    Dim As LongInt SymbolId = Schema27Number(ExpressionRow, 13)
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .OriginText <> "runtime" Then Return 0
        Return ((.NameText = "ALLOCATE" AndAlso .AliasText = "malloc") OrElse _
            (.NameText = "CALLOCATE" AndAlso .AliasText = "calloc") OrElse _
            (.NameText = "REALLOCATE" AndAlso .AliasText = "realloc"))
    End With
End Function

Function PointerExpressionExplicitCast(ByVal ExpressionRow As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As Integer Depth
    Do While ExpressionRow > 0
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        If Schema27Value(OperandRow, 2) = "cast" Then Return -1
        If Schema27Value(OperandRow, 2) <> "group" Then Return 0
        ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Loop
    Return 0
End Function

' -------------------------------------------------------------------------
' Selected casts and pointer arithmetic
' -------------------------------------------------------------------------

' Integer conversion chains can narrow a previously accepted native pointer
' representation. Only casts/grouping preserve this origin; arithmetic does
' not establish an unchanged address representation.
Function PointerExpressionPointerInput(ByVal ExpressionRow As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer Depth
    Do While ExpressionRow > 0
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
        If (Schema27Number(ExpressionRow, 12) And &H1E0) <> 0 Then Return ExpressionRow
        Dim As ConversionNumericType NumericType
        If NumericSemanticExpressionType(ExpressionRow, NumericType) = 0 OrElse NumericType.IsFloating Then Return 0
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        If Schema27Value(OperandRow, 2) <> "cast" AndAlso Schema27Value(OperandRow, 2) <> "group" Then Return 0
        ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Loop
    Return 0
End Function

Function PointerExpressionOperation(ByVal OperandRow As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 1))
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
    If ExpressionRow = 0 OrElse LeftRow = 0 Then Return 0
    Dim As LongInt ResultType = Schema27Number(ExpressionRow, 12)
    Dim As LongInt LeftType = Schema27Number(LeftRow, 12)
    Dim As LongInt RightType = Schema27Number(RightRow, 12)
    Dim As Integer Findings
    Select Case Schema27Value(OperandRow, 2)
    Case "binary"
        If Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
        Dim As String OperatorText = Schema27Value(OperandRow, 3)
        If OperatorText <> "add" AndAlso OperatorText <> "subtract" Then Return 0
        If (ResultType And &H1E0) = 0 Then Return 0
        If (LeftType And &H1FF) = &H20 OrElse (RightType And &H1FF) = &H20 Then Findings Or= 1
        If PointerExpressionAllocation(LeftRow, WorkLeft) OrElse PointerExpressionAllocation(RightRow, WorkLeft) Then Findings Or= 32
    Case "cast"
        Dim As ConversionNumericType NumericType
        If (ResultType And &H1E0) <> 0 AndAlso NumericSemanticExpressionType(LeftRow, NumericType) Then
            Dim As ULongInt Magnitude
            Dim As Integer NegativeValue
            If NumericType.IsFloating = 0 AndAlso NumericSemanticInteger(LeftRow, Magnitude, NegativeValue) Then
                If Magnitude <> 0 Then Findings Or= 2
            End If
        ElseIf NumericSemanticExpressionType(ExpressionRow, NumericType) Then
            If NumericType.IsFloating Then Return 0
            Dim As LongInt PointerRow = PointerExpressionPointerInput(LeftRow, WorkLeft)
            If PointerRow = 0 Then Return 0
            Dim As LongInt PointerBytes = Schema27Number(Schema27Find("Y", _
                LTrim(Str(Schema27Rows(ExpressionRow).ModuleOrdinal)), "9"), 4)
            If PointerBytes > 0 AndAlso NumericType.BitWidth < PointerBytes * 8 Then Findings Or= 4
            If (LeftType And &H1FF) = 22 + &H20 Then ' FBC's FUNCTION primitive, with one pointer level.
                If SelectedRuleCount > 0 Then Findings Or= 128
                If (ResultType And &H1FF) <> 9 Then Findings Or= 256
            End If
        End If
    End Select
    Return Findings
End Function

' -------------------------------------------------------------------------
' Complete the bounded analysis before publishing diagnostics
' -------------------------------------------------------------------------

Sub PointerExpressionIndex(ByRef MaxExpressionId As LongInt, Unevaluated() As UByte, _
    Findings() As Integer, OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt)
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim Findings(0 To MaxExpressionId)
End Sub

Sub PointerExpressionAddresses(Unevaluated() As UByte, Findings() As Integer, ByRef WorkLeft As LongInt)
    Dim As LongInt RowIndex
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "pointer-address-kind" Then
            Dim As String IdentityText = Schema27Value(RowIndex, 2)
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 2)
            Dim As LongInt InputType = Schema27Number(Schema27Find("K", "expression", IdentityText, "pointer-address-dtype"), 4)
            If Unevaluated(ExpressionId) = 0 Then
                If Schema27Value(RowIndex, 4) = "varptr" AndAlso (InputType And &H1E0) = 0 AndAlso _
                   ((InputType And 31) = 17 OrElse (InputType And 31) = 26) Then Findings(ExpressionId) Or= 8
                If Schema27Value(RowIndex, 4) = "strptr" AndAlso _
                   Schema27Value(Schema27Find("K", "expression", IdentityText, "pointer-address-temporary"), 4) = "1" Then _
                    Findings(ExpressionId) Or= 16
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

Sub PointerExpressionAssignments(AssignmentFindings() As UByte, ByRef WorkLeft As LongInt)
    Dim As LongInt Expressions(), Queries()
    ReDim AssignmentFindings(0 To UBound(ContractNodes))
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PTR-026", "ptr") Then
        MemorySizeExpressionIndex Expressions(), Queries(), WorkLeft
        For NodeId As LongInt = 1 To UBound(ContractNodes)
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit For
            If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then Continue For
            Dim As LongInt TargetId = ContractNodes(NodeId).LeftId
            Dim As LongInt ValueId = ContractNodes(NodeId).RightId
            If TargetId < 1 OrElse ValueId < 1 Then Continue For
            If PointerExpressionExplicitCast(Expressions(ValueId), WorkLeft) Then Continue For
            ValueId = MemorySemanticUnwrap(ValueId, WorkLeft)
            If ValueId < 1 Then Continue For
            Dim As LongInt TargetType = ContractNodes(TargetId).DataTypeId
            Dim As LongInt SourceType = ContractNodes(ValueId).DataTypeId
            If (TargetType And &H1E0) = 0 OrElse (SourceType And &H1E0) = 0 Then Continue For
            If (TargetType And 31) <> 0 AndAlso (SourceType And 31) <> 0 Then Continue For
            If (TargetType And &H1E0) <> (SourceType And &H1E0) Then AssignmentFindings(NodeId) = 1
        Next NodeId
    End If
End Sub

Sub RunPointerExpressionChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse PointerExpressionRulesEnabled() = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-expression-origins"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: parsed expression origins are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    Dim As Integer AddressFactsAvailable = -1
    If RuleIsEnabled("FBL-PTR-016", "ptr") OrElse RuleIsEnabled("FBL-PTR-018", "ptr") Then
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-pointer-addresses"), 3) <> "available" Then
                AddressFactsAvailable = 0
                If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                    RecordAnalysisFailure "fb-linter: parsed pointer address inputs are unavailable for " + RootPath
                Exit For
            End If
        Next ModuleOrdinal
    End If
    Dim As LongInt MaxExpressionId
    Dim As LongInt RowIndex
    Dim As UByte Unevaluated()
    Dim As Integer Findings()
    Dim As LongInt OriginHeads(), NextOrigins()
    PointerExpressionIndex MaxExpressionId, Unevaluated(), Findings(), OriginHeads(), NextOrigins(), WorkLeft
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt ExpressionId = Schema27Number(RowIndex, 1)
        If Unevaluated(ExpressionId) = 0 Then Findings(ExpressionId) Or= PointerExpressionOperation(RowIndex, WorkLeft)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If AddressFactsAvailable Then PointerExpressionAddresses Unevaluated(), Findings(), WorkLeft
    Dim As UByte AssignmentFindings()
    PointerExpressionAssignments AssignmentFindings(), WorkLeft
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: pointer expression work budget exceeded for " + RootPath
        Exit Sub
    End If
    For ExpressionId As LongInt = 1 To MaxExpressionId
        If Findings(ExpressionId) = 0 Then Continue For
        Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(ExpressionId)))
        If Findings(ExpressionId) And 1 Then NumericSemanticReport RootPath, ExpressionRow, -1, "FBL-PTR-013", "compiler-selected arithmetic operates on an Any Ptr; verify its byte-based offset.", "ptr"
        If Findings(ExpressionId) And 2 Then NumericSemanticReport RootPath, ExpressionRow, -1, "FBL-PTR-014", "compiler-valued nonzero integer is cast to a pointer; document any intended absolute address.", "ptr"
        If Findings(ExpressionId) And 4 Then NumericSemanticReport RootPath, ExpressionRow, -1, "FBL-PTR-015", "pointer cast selects an integer representation narrower than this target's address width.", "ptr"
        If Findings(ExpressionId) And 4 Then NumericSemanticReport RootPath, ExpressionRow, -1, "FBL752", "pointer cast selects integer storage narrower than the compiler's target address width.", "portability"
        If Findings(ExpressionId) And 8 Then NumericSemanticReport RootPath, ExpressionRow, 0, "FBL-PTR-016", "VarPtr selects a dynamic string descriptor address; verify that its character buffer was not intended.", "ptr"
        If Findings(ExpressionId) And 16 Then NumericSemanticReport RootPath, ExpressionRow, 0, "FBL-PTR-018", "StrPtr selects compiler temporary storage; its buffer does not have an independent lifetime.", "ptr"
        If Findings(ExpressionId) And 32 Then NumericSemanticReport RootPath, ExpressionRow, -1, "FBL-PTR-025", "compiler-selected pointer arithmetic directly offsets an allocation result; verify whether the offset belongs in its byte count.", "ptr"
    Next ExpressionId
    For NodeId As LongInt = 1 To UBound(AssignmentFindings)
        If AssignmentFindings(NodeId) Then MemorySemanticReport RootPath, NodeId, "FBL-PTR-026", _
            "accepted implicit Any-based pointer assignment changes indirection depth.", "ptr"
    Next NodeId
End Sub

#EndIf
' end of fb_linter_pointer_expression_rules.bi
