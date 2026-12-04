' Project: fb-linter implicit Boolean conversion policy
' File: fb_linter_implicit_bool_conversion.bi
' Purpose: Review built-in conversions between Boolean and scalar types.
' Responsibilities: Selected contexts, exact types, options and atomic sites.
' This file intentionally does NOT infer conversions from source text or rewrite code.
#Ifndef FB_LINTER_IMPLICIT_BOOL_CONVERSION_BI
#Define FB_LINTER_IMPLICIT_BOOL_CONVERSION_BI

Const IMPLICIT_BOOL_RULE_ID As String = "FBL-BOOL-042"
Const IMPLICIT_BOOL_WORK_LIMIT As LongInt = 64000000
Const IMPLICIT_BOOL_SCRATCH_LIMIT As LongInt = 128 * 1024 * 1024

Enum ImplicitBoolTypeClass
    IMPLICIT_BOOL_TYPE_OTHER = 0
    IMPLICIT_BOOL_TYPE_BOOLEAN
    IMPLICIT_BOOL_TYPE_INTEGER
    IMPLICIT_BOOL_TYPE_FLOATING
    IMPLICIT_BOOL_TYPE_POINTER
End Enum

Enum ImplicitBoolDirection
    IMPLICIT_BOOL_NONE = 0
    IMPLICIT_BOOL_TO_BOOLEAN
    IMPLICIT_BOOL_FROM_BOOLEAN
End Enum

' -------------------------------------------------------------------------
' Option parsing and exact compiler types
' -------------------------------------------------------------------------

Function ConfigureImplicitBoolOption(ByRef ValueText As String, _
    ByRef OptionValue As Integer) As Integer
    Select Case LCase(Trim(ValueText))
    Case "true": OptionValue = -1: Return -1
    Case "false": OptionValue = 0: Return -1
    End Select
    Return 0
End Function

Private Function ImplicitBoolClass(ByVal Dtype As LongInt, _
    ByVal SubtypeId As LongInt, ByVal ModuleOrdinal As LongInt) _
    As ImplicitBoolTypeClass
    If SubtypeId <> 0 Then Return IMPLICIT_BOOL_TYPE_OTHER
    If (Dtype And &H1E0) <> 0 Then Return IMPLICIT_BOOL_TYPE_POINTER
    ' Primitive slots differ between compiler ABIs. Resolve the selected
    ' module's datatype before applying the Boolean and floating policies.
    Dim As String Primitive = Schema27PrimitiveName(Dtype And 31, ModuleOrdinal)
    Select Case LCase(Primitive)
    Case "boolean"
        Return IMPLICIT_BOOL_TYPE_BOOLEAN
    Case "single", "double"
        Return IMPLICIT_BOOL_TYPE_FLOATING
    End Select
    If ExpressionReceiptNumericType(Dtype, ModuleOrdinal) Then _
        Return IMPLICIT_BOOL_TYPE_INTEGER
    Return IMPLICIT_BOOL_TYPE_OTHER
End Function

Private Function ImplicitBoolTypeName(ByVal Dtype As LongInt, _
    ByVal SubtypeId As LongInt, ByVal ModuleOrdinal As LongInt) As String
    Dim As String ResultText = Schema27PrimitiveName(Dtype And 31, ModuleOrdinal)
    If Len(ResultText) = 0 Then ResultText = "compiler type " + LTrim(Str(Dtype And 31))
    Dim As Integer PointerDepth = CInt((Dtype And &H1E0) Shr 5)
    For Depth As Integer = 1 To PointerDepth
        ResultText += " Ptr"
    Next Depth
    If SubtypeId <> 0 Then ResultText += " subtype " + LTrim(Str(SubtypeId))
    Return ResultText
End Function

Private Function ImplicitBoolLogicalResult(ByRef Fact As SemanticExpressionFact) As Integer
    If Fact.OperatorRow = 0 OrElse Schema27Value(Fact.OperatorRow, 2) <> "binary" Then Return 0
    Return Schema20Choice(Schema27Value(Fact.OperatorRow, 3), _
        "|logical-and|logical-or|")
End Function

' -------------------------------------------------------------------------
' Conversion staging
' -------------------------------------------------------------------------

Private Function ImplicitBoolStage(ByVal ExpressionRow As LongInt, _
    ByVal TargetDtype As LongInt, ByVal TargetSubtype As LongInt, _
    ByVal IsCondition As Integer, Directions() As UByte, _
    OtherDtypes() As LongInt, OtherSubtypes() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 Then FailureText = "implicit Boolean conversion staging budget exceeded": Return 0
    If ExpressionRow = 0 Then Return -1
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionRead(Schema27Number(ExpressionRow, 1), Fact) = 0 Then
        FailureText = "implicit Boolean conversion source type is unavailable": Return 0
    End If
    ' Parentheses do not perform a conversion. Anchor the diagnostic at the
    ' written operand while preserving the compiler-proved selected type.
    Dim As SemanticExpressionFact WrittenFact
    If SemanticExpressionUngroup(Fact, WrittenFact, WorkLeft) = 0 Then
        FailureText = "implicit Boolean conversion grouped source is unavailable": Return 0
    End If
    Fact = WrittenFact
    If Fact.Identity < 1 OrElse Fact.Identity > UBound(Directions) Then
        FailureText = "implicit Boolean conversion identity is outside bounded scratch": Return 0
    End If
    Dim As ImplicitBoolTypeClass SourceClass = ImplicitBoolClass( _
        Fact.Dtype, Fact.SubtypeId, Fact.ModuleOrdinal)
    Dim As ImplicitBoolTypeClass TargetClass = ImplicitBoolClass( _
        TargetDtype, TargetSubtype, Fact.ModuleOrdinal)
    Dim As ImplicitBoolDirection Direction
    Dim As LongInt OtherDtype, OtherSubtype
    If TargetClass = IMPLICIT_BOOL_TYPE_BOOLEAN AndAlso _
       (SourceClass = IMPLICIT_BOOL_TYPE_INTEGER OrElse _
        SourceClass = IMPLICIT_BOOL_TYPE_FLOATING OrElse _
        (IsCondition AndAlso SourceClass = IMPLICIT_BOOL_TYPE_POINTER)) Then
        If IsCondition AndAlso _
           ((SourceClass = IMPLICIT_BOOL_TYPE_INTEGER AndAlso _
             Options.ImplicitBoolAllowIntegerConditions) OrElse _
            (SourceClass = IMPLICIT_BOOL_TYPE_POINTER AndAlso _
             Options.ImplicitBoolAllowPointerConditions)) Then Return -1
        If Options.ImplicitBoolAllowLogicalResults AndAlso _
           ImplicitBoolLogicalResult(Fact) Then Return -1
        Direction = IMPLICIT_BOOL_TO_BOOLEAN
        OtherDtype = Fact.Dtype: OtherSubtype = Fact.SubtypeId
    ElseIf SourceClass = IMPLICIT_BOOL_TYPE_BOOLEAN AndAlso _
           (TargetClass = IMPLICIT_BOOL_TYPE_INTEGER OrElse _
            TargetClass = IMPLICIT_BOOL_TYPE_FLOATING) Then
        Direction = IMPLICIT_BOOL_FROM_BOOLEAN
        OtherDtype = TargetDtype: OtherSubtype = TargetSubtype
    Else
        Return -1
    End If
    If Directions(Fact.Identity) <> IMPLICIT_BOOL_NONE AndAlso _
       (Directions(Fact.Identity) <> Direction OrElse _
        OtherDtypes(Fact.Identity) <> OtherDtype OrElse _
        OtherSubtypes(Fact.Identity) <> OtherSubtype) Then
        FailureText = "implicit Boolean conversion contexts disagree": Return 0
    End If
    Directions(Fact.Identity) = CUByte(Direction)
    OtherDtypes(Fact.Identity) = OtherDtype
    OtherSubtypes(Fact.Identity) = OtherSubtype
    Return -1
End Function

Private Function ImplicitBoolCollectAssignments(Directions() As UByte, _
    OtherDtypes() As LongInt, OtherSubtypes() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As AssignmentInput Inputs()
    Dim As LongInt InputCount
    If IndexAssignmentInputs(Inputs(), InputCount) = 0 Then
        FailureText = "implicit Boolean assignment inputs are incomplete": Return 0
    End If
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "implicit Boolean assignment scan budget exceeded": Return 0
        With Inputs(Slot)
            Dim As String Payload = Schema27Value(.PropertyRow, 4)
            If Schema20Choice(FblintTsvField(Payload, 2), _
               "|copy|initializer|") = 0 OrElse FblintTsvField(Payload, 4) <> "builtin" Then Continue For
            Dim As SemanticExpressionFact TargetFact
            If SemanticExpressionRead(Schema27Number(.LeftRow, 1), TargetFact) = 0 Then
                FailureText = "implicit Boolean assignment target type is unavailable": Return 0
            End If
            If ImplicitBoolStage(.RightRow, TargetFact.Dtype, TargetFact.SubtypeId, _
                0, Directions(), OtherDtypes(), OtherSubtypes(), _
                WorkLeft, FailureText) = 0 Then Return 0
        End With
    Next Slot
    Return -1
End Function

Private Function ImplicitBoolCollectArguments(Directions() As UByte, _
    OtherDtypes() As LongInt, OtherSubtypes() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "implicit Boolean argument scan budget exceeded": Return 0
        If Schema27Number(RowIndex, 4) = 22 Then
            Dim As LongInt FormalRow = Schema27Find("T", Schema27Value(RowIndex, 9))
            Dim As LongInt InputRow = Schema27Find( _
                "K", "node", Schema27Value(RowIndex, 1), "call-argument-expression")
            If FormalRow > 0 AndAlso InputRow > 0 Then
                If ImplicitBoolStage(Schema27Find("E", Schema27Value(InputRow, 4)), _
                    Schema27Number(FormalRow, 6), Schema27Number(FormalRow, 7), _
                    0, Directions(), OtherDtypes(), OtherSubtypes(), _
                    WorkLeft, FailureText) = 0 Then Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function ImplicitBoolCollectResults(Directions() As UByte, _
    OtherDtypes() As LongInt, OtherSubtypes() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As FunctionResultInput Inputs()
    If IndexFunctionResultInputs(Inputs()) = 0 Then
        FailureText = "implicit Boolean function-result inputs are incomplete": Return 0
    End If
    For RowIndex As LongInt = 1 To UBound(Inputs)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "implicit Boolean result scan budget exceeded": Return 0
        With Inputs(RowIndex)
            If .PropertyRow = 0 OrElse .ExpressionId = 0 OrElse _
               .ReferenceForm <> "value" Then Continue For
            Dim As LongInt ProcedureRow = Schema27Find("F", LTrim(Str(.ProcedureId)))
            If ProcedureRow = 0 Then FailureText = "implicit Boolean result type is unavailable": Return 0
            If ImplicitBoolStage(Schema27Find("E", LTrim(Str(.ExpressionId))), _
                Schema27Number(ProcedureRow, 7), Schema27Number(ProcedureRow, 8), _
                0, Directions(), OtherDtypes(), OtherSubtypes(), _
                WorkLeft, FailureText) = 0 Then Return 0
        End With
    Next RowIndex
    Return -1
End Function

Private Function ImplicitBoolCollectConditions(Directions() As UByte, _
    OtherDtypes() As LongInt, OtherSubtypes() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As IfConditionInput Conditions()
    Dim As LongInt ConditionCount
    If IndexIfConditionInputs(Conditions(), ConditionCount) = 0 Then
        FailureText = "implicit Boolean IF inputs are incomplete": Return 0
    End If
    For Slot As LongInt = 1 To ConditionCount
        If ImplicitBoolStage(Conditions(Slot).ExpressionRow, 1, 0, -1, _
            Directions(), OtherDtypes(), OtherSubtypes(), WorkLeft, FailureText) = 0 Then Return 0
    Next Slot
    Dim As IifExpressionInput Iifs()
    Dim As LongInt IifCount
    If IndexIifExpressionInputs(Iifs(), IifCount) = 0 Then
        FailureText = "implicit Boolean IIf inputs are incomplete": Return 0
    End If
    For Slot As LongInt = 1 To IifCount
        If ImplicitBoolStage(Iifs(Slot).ConditionRow, 1, 0, -1, _
            Directions(), OtherDtypes(), OtherSubtypes(), WorkLeft, FailureText) = 0 Then Return 0
    Next Slot
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "implicit Boolean loop scan budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso _
           Left(Schema27Value(RowIndex, 3), 26) = "loop-condition-expression:" AndAlso _
           Schema27Value(RowIndex, 4) <> "0" Then
            If ImplicitBoolStage(Schema27Find("E", Schema27Value(RowIndex, 4)), _
                1, 0, -1, Directions(), OtherDtypes(), OtherSubtypes(), _
                WorkLeft, FailureText) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "implicit Boolean logical scan budget exceeded": Return 0
        If Schema27Value(RowIndex, 2) = "binary" AndAlso _
           Schema20Choice(Schema27Value(RowIndex, 3), "|logical-and|logical-or|") Then
            For Side As Integer = 4 To 5
                If ImplicitBoolStage(Schema27Find("E", Schema27Value(RowIndex, Side)), _
                    1, 0, -1, Directions(), OtherDtypes(), OtherSubtypes(), _
                    WorkLeft, FailureText) = 0 Then Return 0
            Next Side
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Atomic publication
' -------------------------------------------------------------------------

Sub RunImplicitBoolConversionChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(IMPLICIT_BOOL_RULE_ID, "type-safety") = 0 Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then _
        FailureText = "implicit Boolean conversions require complete compiler facts"
    Dim As String Capabilities(0 To 9) = {"typed-source-expressions", _
        "source-assignment-inputs", "assignment-initializers", _
        "selected-call-argument-inputs", _
        "function-result-inputs", "if-condition-inputs", _
        "loop-condition-inputs", "original-iif-inputs", _
        "parsed-expression-origins", "macro-reference-origins"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Capabilities)
            If ExpressionReceiptCapability(ModuleOrdinal, Capabilities(Slot)) = 0 Then _
                FailureText = "implicit Boolean conversion capability is unavailable: " + Capabilities(Slot)
        Next Slot
    Next ModuleOrdinal
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If (CLngInt(Schema27RowCount) + 1) * 48 > IMPLICIT_BOOL_SCRATCH_LIMIT Then
        RecordAnalysisFailure "fb-linter: implicit Boolean conversion scratch limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As UByte Directions(Any)
    Dim As LongInt OtherDtypes(Any), OtherSubtypes(Any)
    ReDim Directions(0 To Schema27RowCount)
    ReDim OtherDtypes(0 To Schema27RowCount): ReDim OtherSubtypes(0 To Schema27RowCount)
    Dim As LongInt WorkLeft = IMPLICIT_BOOL_WORK_LIMIT
    If ImplicitBoolCollectAssignments(Directions(), OtherDtypes(), OtherSubtypes(), WorkLeft, FailureText) = 0 OrElse _
       ImplicitBoolCollectArguments(Directions(), OtherDtypes(), OtherSubtypes(), WorkLeft, FailureText) = 0 OrElse _
       ImplicitBoolCollectResults(Directions(), OtherDtypes(), OtherSubtypes(), WorkLeft, FailureText) = 0 OrElse _
       ImplicitBoolCollectConditions(Directions(), OtherDtypes(), OtherSubtypes(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, _
        WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Sites(Any)
    ReDim Sites(0 To Schema27RowCount)
    For Identity As LongInt = 1 To UBound(Directions)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "implicit Boolean publication staging budget exceeded": Exit For
        If Directions(Identity) = IMPLICIT_BOOL_NONE Then Continue For
        Dim As SemanticExpressionFact Fact
        Dim As SemanticExpressionOrigin Origin
        If SemanticExpressionRead(Identity, Fact) = 0 OrElse _
           SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 Then
            FailureText = "implicit Boolean conversion origin is unavailable": Exit For
        End If
        ' clang-tidy deliberately ignores macro expansions because neither the
        ' expansion bytes nor an invocation-level repair identifies one cast.
        If Origin.Generated Then Directions(Identity) = IMPLICIT_BOOL_NONE: Continue For
        Dim As String SourceText
        If UnusedRoundingLocation(Origin.LocationRow, Sites(Identity), SourceText, _
            SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
    Next Identity
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Identity As LongInt = 1 To UBound(Directions)
        If Directions(Identity) = IMPLICIT_BOOL_NONE Then Continue For
        Dim As String MessageText, OtherName = ImplicitBoolTypeName( _
            OtherDtypes(Identity), OtherSubtypes(Identity), _
            Schema27Number(Schema27Find("E", LTrim(Str(Identity))), 2))
        If Directions(Identity) = IMPLICIT_BOOL_TO_BOOLEAN Then
            MessageText = "Implicit conversion " + OtherName + _
                " -> Boolean; use an explicit comparison or CBool at this compiler-selected context. " + _
                "No automatic rewrite preserves every selected type and evaluation."
        Else
            MessageText = "Implicit conversion Boolean -> " + OtherName + _
                "; make the conversion explicit. No automatic rewrite is offered because FreeBASIC True is -1, not 1."
        End If
        With Sites(Identity)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, _
                IMPLICIT_BOOL_RULE_ID, MessageText) = 0 Then Exit For
        End With
    Next Identity
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: implicit Boolean finding budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Identity As LongInt = 1 To UBound(Directions)
        If Directions(Identity) = IMPLICIT_BOOL_NONE Then Continue For
        Dim As String MessageText, OtherName = ImplicitBoolTypeName( _
            OtherDtypes(Identity), OtherSubtypes(Identity), _
            Schema27Number(Schema27Find("E", LTrim(Str(Identity))), 2))
        If Directions(Identity) = IMPLICIT_BOOL_TO_BOOLEAN Then
            MessageText = "Implicit conversion " + OtherName + _
                " -> Boolean; use an explicit comparison or CBool at this compiler-selected context. " + _
                "No automatic rewrite preserves every selected type and evaluation."
        Else
            MessageText = "Implicit conversion Boolean -> " + OtherName + _
                "; make the conversion explicit. No automatic rewrite is offered because FreeBASIC True is -1, not 1."
        End If
        With Sites(Identity)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, _
                IMPLICIT_BOOL_RULE_ID, MessageText, "type-safety"
        End With
    Next Identity
End Sub

#EndIf
' end of fb_linter_implicit_bool_conversion.bi
