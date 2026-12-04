' Project: fb-linter external comparison contracts
' File: fb_linter_suspicious_string_compare.bi
' Purpose: Review uses that assume more than a comparison result's sign.
' Responsibilities: Bound API/ABI contracts, typed uses and atomic publication.
' This file intentionally does NOT infer contracts from BASIC method spelling,
' normalize a library result, or automatically change the intended ordering.
#Ifndef FB_LINTER_SUSPICIOUS_STRING_COMPARE_BI
#Define FB_LINTER_SUSPICIOUS_STRING_COMPARE_BI

Const SIGN_COMPARE_WORK As LongInt = 32000000
Const SIGN_COMPARE_SITE_LIMIT As Integer = 4096
Const SIGN_COMPARE_CONSTANT As UByte = 1
Const SIGN_COMPARE_ARITHMETIC As UByte = 2
Const SIGN_COMPARE_CONVERSION As UByte = 4
Const SIGN_COMPARE_IMPLICIT As UByte = 8
Const SIGN_COMPARE_LOGICAL_NOT As UByte = 16
Const SIGN_COMPARE_BITWISE_NOT As UByte = 32
Const SIGN_COMPARE_UNSIGNED As UByte = 64
Const SIGN_COMPARE_ERROR_TEST As UByte = 128

' -------------------------------------------------------------------------
' Exact external contracts and selected call ownership
' -------------------------------------------------------------------------

Private Function SignCompareProfile(ByRef AliasText As String) As String
    Select Case AliasText
    Case "__builtin_strcasecmp", "__builtin_strcmp", "strcasecmp", "strcmp", "strcmpi", "stricmp", "_strcmpi", "_stricmp", "_mbscmp", "_mbsicmp": Return "cc"
    Case "__builtin_strncasecmp", "__builtin_strncmp", "strncasecmp", "strncmp", "strnicmp", "_strnicmp", "_mbsnbcmp", "_mbsnbicmp", "_mbsncmp", "_mbsnicmp": Return "ccs"
    Case "_stricmp_l", "_mbscmp_l", "_mbsicmp_l": Return "ccp"
    Case "_strnicmp_l", "_mbsnbcmp_l", "_mbsnbicmp_l", "_mbsncmp_l", "_mbsnicmp_l": Return "ccsp"
    Case "__builtin_memcmp", "memcmp", "memicmp", "_memicmp": Return "pps"
    Case "_memicmp_l": Return "ppsp"
    Case "wcscasecmp", "wcscmp", "wcsicmp", "_wcsicmp": Return "ww"
    Case "wcsncmp", "wcsnicmp", "_wcsnicmp", "wmemcmp": Return "wws"
    Case "_wcsicmp_l": Return "wwp"
    Case "_wcsnicmp_l": Return "wwsp"
    Case "lstrcmpA", "lstrcmpiA": Return "cc"
    Case "lstrcmpW", "lstrcmpiW": Return "ww"
    Case "lstrcmp", "lstrcmpi": Return "aa"
    End Select
    Return ""
End Function

Private Function SignCompareWindowsApi(ByRef AliasText As String) As Integer
    Return Schema20Choice(AliasText, "|lstrcmp|lstrcmpi|lstrcmpA|lstrcmpW|lstrcmpiA|lstrcmpiW|")
End Function

Private Function SignCompareErrorResult(ByRef AliasText As String) As Integer
    ' Microsoft CRT parameter/encoding failures may return _NLSCMPERROR
    ' (INT_MAX). Equality and the equivalent bounded integer tests are valid
    ' error handling, rather than assumptions about successful ordering.
    Return Schema20Choice(AliasText, "|_strcmpi|strcmpi|_stricmp|stricmp|_stricmp_l|_strnicmp|strnicmp|_strnicmp_l|" + _
        "_wcsicmp|wcsicmp|_wcsicmp_l|_wcsnicmp|wcsnicmp|_wcsnicmp_l|_memicmp|memicmp|_memicmp_l|" + _
        "_mbscmp|_mbsicmp|_mbscmp_l|_mbsicmp_l|_mbsncmp|_mbsnicmp|_mbsncmp_l|_mbsnicmp_l|" + _
        "_mbsnbcmp|_mbsnbicmp|_mbsnbcmp_l|_mbsnbicmp_l|")
End Function

Private Function SignCompareAlias(ByRef Calls As SemanticCallIndex, ByVal Slot As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    Dim As String AliasText = SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText)
    If Len(AliasText) OrElse Len(FailureText) Then Return AliasText
    ' On Win32 these APIs use STDCALL, unlike the CRT. The common C helper
    ' deliberately refuses that ABI, so validate this narrow exception here.
    Dim As LongInt RowIndex = Calls.Nodes(Slot).RowIndex
    Dim As String ProcedureText = Schema27Value(RowIndex, 9)
    Dim As LongInt Signature = Schema27Find("F", ProcedureText), Declaration = Schema27Find("T", ProcedureText)
    AliasText = Schema27Value(Declaration, 15)
    If SignCompareWindowsApi(AliasText) = 0 OrElse Schema27Value(Signature, 3) <> "stdcall" OrElse _
       Schema27Value(Signature, 2) <> "function" OrElse Schema27Number(Signature, 6) OrElse _
       Schema27Find("G", ProcedureText, "-1") OrElse Calls.Nodes(Slot).LeftSlot OrElse _
       Schema27Property(Schema27Value(RowIndex, 1), "call-kind") <> "direct" Then Return ""
    Dim As String Linkage = Schema27Value(Schema27Find("K", "symbol", ProcedureText, "procedure-linkage"), 4)
    If Linkage <> "c" AndAlso Linkage <> "basic" Then Return ""
    Dim As LongInt BodyRow = Schema27First("P")
    Do While BodyRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return ""
        If Schema27Value(BodyRow, 1) = ProcedureText Then Return ""
        BodyRow = Schema27Rows(BodyRow).NextTag
    Loop
    Return AliasText
End Function

Private Function SignCompareContract(ByRef Fact As SemanticExpressionFact, ByRef Calls As SemanticCallIndex, _
    ByVal Slot As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Slot < 1 OrElse Fact.ClassId <> 9 OrElse Fact.PointerDepth OrElse Fact.SubtypeId OrElse Fact.OperatorRow Then Return 0
    Dim As ConversionNumericType ResultType
    If ConversionExpressionType(Fact.RowIndex, ResultType) = 0 OrElse ResultType.IsFloating OrElse _
       ResultType.IsBoolean OrElse ResultType.IsSigned = 0 Then Return 0
    If Fact.SymbolId < 1 OrElse Fact.SymbolId > UBound(ContractSymbols) Then Return 0
    Dim As String QualifiedName
    If Len(Options.SignOnlyCompareFunctions) Then
        If DeniedApiQualifiedName(Fact.SymbolId, QualifiedName, WorkLeft) Then
            QualifiedName = UCase(QualifiedName)
            If InStr(";" + Options.SignOnlyCompareFunctions + ";", ";" + QualifiedName + ";") Then Return -1
        End If
    End If
    If ResultType.BitWidth <> 32 Then Return 0
    Dim As String AliasText = SignCompareAlias(Calls, Slot, WorkLeft, FailureText), ProfileText = SignCompareProfile(AliasText)
    If Len(ProfileText) = 0 Then Return 0
    Dim As String ProcedureText = LTrim(Str(Fact.SymbolId))
    Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex, Signature = Schema27Find("F", ProcedureText)
    If Schema27Number(CallRow, 9) <> Fact.SymbolId OrElse Schema27Number(Signature, 4) <> Len(ProfileText) Then Return 0
    Dim As LongInt Target = Schema27Find("Q", LTrim(Str(Fact.ModuleOrdinal)))
    If SignCompareWindowsApi(AliasText) Then
        If Schema20Choice(Schema27Value(Target, 2), "|win32|win64|") = 0 Then Return 0
        If Schema27Value(Target, 2) = "win32" AndAlso Schema27Value(Signature, 3) <> "stdcall" Then Return 0
    End If
    For Ordinal As Integer = 0 To Len(ProfileText) - 1
        Dim As Integer Compatible
        Select Case Mid(ProfileText, Ordinal + 1, 1)
        Case "c": Compatible = SemanticCallFormal(Fact.SymbolId, Ordinal, "char")
        Case "w": Compatible = StringCompareWideFormal(Fact.SymbolId, Ordinal, Fact.ModuleOrdinal)
        Case "s": Compatible = SemanticCallFormal(Fact.SymbolId, Ordinal, "size")
        Case "p": Compatible = SemanticCallFormal(Fact.SymbolId, Ordinal, "ptr")
        Case "a": Compatible = SemanticCallFormal(Fact.SymbolId, Ordinal, "char") Or _
            StringCompareWideFormal(Fact.SymbolId, Ordinal, Fact.ModuleOrdinal)
        End Select
        If Compatible = 0 Then Return 0
    Next Ordinal
    Return -1
End Function

' -------------------------------------------------------------------------
' Source result flow, with explicit normalization and value domains retained
' -------------------------------------------------------------------------

Private Function SignCompareNonInteger(ByVal Dtype As LongInt) As Integer
    If Dtype <= 0 OrElse Dtype = 2147483648 Then Return 0
    If (Dtype And &H1E0) Then Return -1
    Select Case (Dtype And 31)
    Case 1 To 3, 5, 6, 8 To 14, 27, 28: Return 0
    End Select
    Return -1
End Function

Private Sub SignCompareMark(ByVal ExpressionRow As LongInt, ByVal Flags As UByte, Slots() As LongInt, _
    Pending() As UByte, ByRef Calls As SemanticCallIndex, ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal Depth As Integer = 0)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > SEMANTIC_EXPRESSION_MACRO_DEPTH Then WorkLeft = -1: Exit Sub
    If ExpressionRow = 0 OrElse Flags = 0 Then Exit Sub
    Dim As SemanticExpressionFact InputFact, Fact
    If SemanticExpressionRead(Schema27Number(ExpressionRow, 1), InputFact) = 0 OrElse _
       StringCompareOriginal(InputFact, Fact, WorkLeft) = 0 Then Exit Sub
    If Slots(Fact.RowIndex) > 0 Then
        If SignCompareContract(Fact, Calls, Slots(Fact.RowIndex), WorkLeft, FailureText) Then
            If Calls.Nodes(Slots(Fact.RowIndex)).SourceAmbiguous Then
                FailureText = "comparison call source ownership is ambiguous": Exit Sub
            End If
            If Flags And SIGN_COMPARE_ERROR_TEST Then
                Dim As String AliasText = SignCompareAlias(Calls, Slots(Fact.RowIndex), WorkLeft, FailureText)
                If SignCompareErrorResult(AliasText) Then Flags And= Not SIGN_COMPARE_CONSTANT
                Flags And= Not SIGN_COMPARE_ERROR_TEST
            End If
            Pending(Fact.RowIndex) Or= Flags
        End If
        Exit Sub
    End If
    Dim As LongInt IifRow = Schema27Find("K", "expression", LTrim(Str(Fact.Identity)), "original-iif-inputs")
    If IifRow > 0 Then
        For Arm As Integer = 1 To 2
            Dim As LongInt ChildRow = Schema27Find("E", FblintTsvField(Schema27Value(IifRow, 4), Arm))
            SignCompareMark ChildRow, Flags, Slots(), Pending(), Calls, WorkLeft, FailureText, Depth + 1
        Next Arm
        Exit Sub
    End If
    Dim As String Family = Schema27Value(Fact.OperatorRow, 2), Operation = Schema27Value(Fact.OperatorRow, 3)
    If Family = "cast" OrElse (Family = "unary" AndAlso Operation = "unary-plus") Then
        Dim As LongInt ChildRow = Schema27Find("E", Schema27Value(Fact.OperatorRow, 4))
        Dim As ConversionNumericType SourceType, TargetType
        If ConversionExpressionType(ChildRow, SourceType) AndAlso ConversionExpressionType(Fact.RowIndex, TargetType) Then
            If SourceType.IsFloating = 0 AndAlso SourceType.IsBoolean = 0 AndAlso TargetType.IsFloating = 0 AndAlso _
               TargetType.IsBoolean = 0 AndAlso SourceType.IsSigned AndAlso TargetType.IsSigned AndAlso _
               TargetType.BitWidth >= SourceType.BitWidth Then _
                SignCompareMark ChildRow, Flags, Slots(), Pending(), Calls, WorkLeft, FailureText, Depth + 1
        End If
    ElseIf Fact.ClassId = 5 AndAlso Fact.OperatorRow = 0 Then
        ' Implicit target conversions have provenance but no written EX cast.
        Dim As SemanticExpressionFact Previous
        If SemanticExpressionPredecessor(Fact, Previous) AndAlso Previous.Identity < Fact.Identity Then _
            SignCompareMark Previous.RowIndex, Flags, Slots(), Pending(), Calls, WorkLeft, FailureText, Depth + 1
    End If
End Sub

Private Function SignCompareMessage(ByVal Flags As UByte) As String
    If Flags And SIGN_COMPARE_BITWISE_NOT Then Return "Bitwise Not does not test a sign-only comparison result for equality. Review '= 0' or normalize to Boolean before logical inversion. No automatic rewrite."
    If Flags And SIGN_COMPARE_CONSTANT Then Return "This comparison API guarantees negative, zero or positive, not an exact nonzero magnitude. Compare with zero to express the intended ordering or equality. No automatic rewrite."
    If Flags And SIGN_COMPARE_UNSIGNED Then Return "The selected unsigned conversion changes negative comparison results before this ordering test. Retain a signed result and compare with zero. No automatic rewrite."
    If Flags And SIGN_COMPARE_ARITHMETIC Then Return "Arithmetic or bitwise use assumes a useful magnitude for a sign-only comparison result. Review the intended sign/equality test and overflow behavior. No automatic rewrite."
    If Flags And SIGN_COMPARE_CONVERSION Then Return "A sign-only comparison result is implicitly used in a non-integer context. Review the intended sign/equality test and preserve explicit conversions when required. No automatic rewrite."
    If Flags And SIGN_COMPARE_LOGICAL_NOT Then Return "Review an explicit '= 0' test instead of logically negating a normalized comparison result. No automatic rewrite."
    Return "This sign-only comparison result is used as implicit truth. Write the intended '= 0', '<> 0', '< 0' or '> 0' test explicitly. No automatic rewrite."
End Function

' -------------------------------------------------------------------------
' One accepted model, bounded scratch and source-verified publication
' -------------------------------------------------------------------------

Sub RunSuspiciousStringCompareChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-STR-039", "string") = 0 Then Exit Sub
    Dim As String FailureText, Required(0 To 10) = {"typed-source-expressions", "parsed-expression-origins", "selected-numeric-operands", _
        "procedure-linkage", "if-condition-inputs", "loop-condition-inputs", "original-iif-inputs", "explicit-cast-inputs", _
        "numeric-assignment-targets", "selected-call-argument-inputs", "lowered-ast"}
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: suspicious comparison requires complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Position As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Position)) = 0 Then
                RecordAnalysisFailure "fb-linter: suspicious comparison needs " + Required(Position) + " for " + RootPath: Exit Sub
            End If
        Next Position
    Next ModuleOrdinal
    If CLngInt(Schema27RowCount) * 16 > 268435456 Then
        RecordAnalysisFailure "fb-linter: suspicious comparison scratch budget exceeded for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = SIGN_COMPARE_WORK, Slots(), Bindings()
    Dim As UByte Pending()
    ReDim Slots(0 To Schema27RowCount): ReDim Pending(0 To Schema27RowCount): ReDim Bindings(0 To UBound(ContractNodes))
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then RecordAnalysisFailure "fb-linter: " + FailureText: Exit Sub
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "binding" AndAlso Schema27Value(RowIndex, 5) = "source-binding" Then
            Bindings(Schema27Number(RowIndex, 2)) = Schema27Number(Schema27Find("B", Schema27Value(RowIndex, 4)), 1)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2), NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4)), Slot = Calls.RowToNode(NodeRow)
            If Schema27Number(NodeRow, 4) = 9 AndAlso Schema27Number(ExpressionRow, 8) = 9 AndAlso _
               Bindings(NodeId) = Schema27Number(ExpressionRow, 13) AndAlso Bindings(NodeId) > 0 Then
                If Slots(ExpressionRow) = 0 OrElse Slots(ExpressionRow) = Slot Then
                    Slots(ExpressionRow) = Slot
                Else
                    Slots(ExpressionRow) = -1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As IfConditionInput Conditions()
    Dim As IifExpressionInput Iifs()
    Dim As LongInt ConditionCount, IifCount
    If IndexIfConditionInputs(Conditions(), ConditionCount) = 0 OrElse IndexIifExpressionInputs(Iifs(), IifCount) = 0 OrElse _
       Schema27ValidateLoopConditionCoverage() = 0 Then FailureText = "comparison conditional coverage is incomplete"
    If Options.SuspiciousCompareImplicit Then
        For Position As LongInt = 1 To ConditionCount
            SignCompareMark Conditions(Position).ExpressionRow, SIGN_COMPARE_IMPLICIT, Slots(), Pending(), Calls, WorkLeft, FailureText
        Next Position
        For Position As LongInt = 1 To IifCount
            SignCompareMark Iifs(Position).ConditionRow, SIGN_COMPARE_IMPLICIT, Slots(), Pending(), Calls, WorkLeft, FailureText
        Next Position
    End If
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String PropertyName = Schema27Value(RowIndex, 3)
        If Options.SuspiciousCompareImplicit AndAlso Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(PropertyName, 26) = "loop-condition-expression:" Then
            SignCompareMark Schema27Find("E", Schema27Value(RowIndex, 4)), SIGN_COMPARE_IMPLICIT, Slots(), Pending(), Calls, WorkLeft, FailureText
        ElseIf Schema27Value(RowIndex, 1) = "expression" AndAlso PropertyName = "assignment-target-dtype" Then
            Dim As LongInt TargetDtype = Schema27Number(RowIndex, 4)
            If SignCompareNonInteger(TargetDtype) Then
                SignCompareMark Schema27Find("E", Schema27Value(RowIndex, 2)), SIGN_COMPARE_CONVERSION, Slots(), Pending(), Calls, WorkLeft, FailureText
            ElseIf Options.SuspiciousCompareImplicit AndAlso (TargetDtype And &H1FF) = 1 Then
                SignCompareMark Schema27Find("E", Schema27Value(RowIndex, 2)), SIGN_COMPARE_IMPLICIT, Slots(), Pending(), Calls, WorkLeft, FailureText
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        Dim As SemanticExpressionFact Fact
        Dim As SemanticExpressionOperation Operation
        If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 OrElse SemanticExpressionGetOperation(Fact, Operation) = 0 Then
            FailureText = "comparison operator facts are incomplete": Exit Do
        End If
        If Schema27Value(Fact.RowIndex, 11) <> "builtin" Then
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        End If
        If Operation.Family = "unary" AndAlso Operation.OperatorText = "not" Then
            If Fact.Primitive <> "boolean" Then
                SignCompareMark Operation.OriginalLeft.RowIndex, SIGN_COMPARE_BITWISE_NOT, Slots(), Pending(), Calls, WorkLeft, FailureText
            ElseIf Options.SuspiciousCompareLogicalNot Then
                Dim As SemanticExpressionFact Normalized
                If StringCompareOriginal(Operation.OriginalLeft, Normalized, WorkLeft) Then
                    Dim As LongInt Inner = Normalized.OperatorRow
                    If Schema27Value(Inner, 2) = "cast" AndAlso Normalized.Primitive = "boolean" Then _
                        SignCompareMark Schema27Find("E", Schema27Value(Inner, 4)), SIGN_COMPARE_LOGICAL_NOT, Slots(), Pending(), Calls, WorkLeft, FailureText
                End If
            End If
        ElseIf Operation.Family = "binary" Then
            Dim As Integer Comparison = Schema20Choice(Operation.OperatorText, "|equal|not-equal|less-than|less-or-equal|greater-than|greater-or-equal|")
            For Side As Integer = 0 To 1
                Dim As SemanticExpressionFact Operand = Operation.OriginalLeft, Other = Operation.OriginalRight, Selected = Operation.SelectedLeft
                If Side Then Operand = Operation.OriginalRight: Other = Operation.OriginalLeft: Selected = Operation.SelectedRight
                Dim As UByte Flags
                If Comparison Then
                    Dim As ULongInt Magnitude
                    Dim As Integer NegativeValue
                    Dim As LongInt ConstantRow = Other.RowIndex
                    If Operation.HasSelectedOperands Then ConstantRow = IIf(Side, Operation.SelectedLeft.RowIndex, Operation.SelectedRight.RowIndex)
                    If NumericSemanticInteger(ConstantRow, Magnitude, NegativeValue) AndAlso Magnitude <> 0 Then
                        Dim As String Direction = Operation.OperatorText
                        If Side Then Direction = NumericReverseComparison(Direction)
                        Dim As Integer ZeroBoundary = (Magnitude = 1 AndAlso ((NegativeValue = 0 AndAlso _
                            Schema20Choice(Direction, "|less-than|greater-or-equal|")) OrElse (NegativeValue AndAlso _
                            Schema20Choice(Direction, "|less-or-equal|greater-than|"))))
                        If ZeroBoundary = 0 AndAlso Selected.Primitive <> "boolean" Then Flags Or= SIGN_COMPARE_CONSTANT
                        If Magnitude = 2147483647 AndAlso NegativeValue = 0 AndAlso _
                           Schema20Choice(Direction, "|equal|not-equal|less-than|greater-or-equal|") Then Flags Or= SIGN_COMPARE_ERROR_TEST
                    End If
                    If Operation.HasSelectedOperands Then
                        If SignCompareNonInteger(Selected.Dtype) Then Flags Or= SIGN_COMPARE_CONVERSION
                        Dim As ConversionNumericType SelectedType
                        If Operation.OperatorText <> "equal" AndAlso Operation.OperatorText <> "not-equal" AndAlso _
                           ConversionExpressionType(Selected.RowIndex, SelectedType) AndAlso SelectedType.IsFloating = 0 AndAlso _
                           SelectedType.IsBoolean = 0 AndAlso SelectedType.IsSigned = 0 Then Flags Or= SIGN_COMPARE_UNSIGNED
                    End If
                ElseIf Schema20Choice(Operation.OperatorText, "|logical-and|logical-or|") Then
                    If Options.SuspiciousCompareImplicit Then Flags = SIGN_COMPARE_IMPLICIT
                Else
                    Flags = SIGN_COMPARE_ARITHMETIC
                End If
                SignCompareMark Operand.RowIndex, Flags, Slots(), Pending(), Calls, WorkLeft, FailureText
            Next Side
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Number(RowIndex, 4) = 22 Then
            Dim As LongInt Formal = Schema27Find("T", Schema27Value(RowIndex, 9)), InputRow
            InputRow = Schema27Find("K", "node", Schema27Value(RowIndex, 1), "call-argument-expression")
            Dim As LongInt TargetDtype = Schema27Number(Formal, 6)
            If InputRow > 0 AndAlso SignCompareNonInteger(TargetDtype) Then
                SignCompareMark Schema27Find("E", Schema27Value(InputRow, 4)), SIGN_COMPARE_CONVERSION, Slots(), Pending(), Calls, WorkLeft, FailureText
            ElseIf InputRow > 0 AndAlso Options.SuspiciousCompareImplicit AndAlso (TargetDtype And &H1FF) = 1 Then
                SignCompareMark Schema27Find("E", Schema27Value(InputRow, 4)), SIGN_COMPARE_IMPLICIT, Slots(), Pending(), Calls, WorkLeft, FailureText
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As SemanticExpressionPolicyIndex Context
    If Len(FailureText) = 0 Then SemanticExpressionPolicyBuild Context, WorkLeft, FailureText
    Dim As String Bytes(0 To FORMAL_SPAN_FILE_LIMIT), Messages(0 To SIGN_COMPARE_SITE_LIMIT - 1)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount, SiteCount
    Dim As Integer FileCount
    Dim As FormalSpanFinding Sites(0 To SIGN_COMPARE_SITE_LIMIT - 1)
    If Len(FailureText) = 0 Then DeniedVerifySources Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    RowIndex = Schema27First("E")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If Pending(RowIndex) Then
            Dim As SemanticExpressionFact InputFact, Fact
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), InputFact) = 0 OrElse StringCompareOriginal(InputFact, Fact, WorkLeft) = 0 Then Exit Do
            If Fact.RowIndex = RowIndex Then
                Dim As Integer ConstantDeclaration, HasUse
                If SemanticExpressionPolicyContext(Context, Fact, ConstantDeclaration, HasUse, WorkLeft, FailureText) AndAlso ConstantDeclaration = 0 AndAlso HasUse Then
                    If SiteCount >= SIGN_COMPARE_SITE_LIMIT Then FailureText = "comparison site budget exceeded": Exit Do
                    Dim As SemanticExpressionOrigin Origin
                    Dim As String AnchorText
                    If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 Then FailureText = "comparison physical origin is unavailable": Exit Do
                    If UnusedRoundingLocation(Origin.LocationRow, Sites(SiteCount), AnchorText, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    Messages(SiteCount) = SignCompareMessage(Pending(RowIndex)): SiteCount += 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    SemanticExpressionPolicyReset Context
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "comparison work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Position As LongInt = 0 To SiteCount - 1
        If PlanFindingPublication(Sites(Position).Path, Sites(Position).LineNumber, Sites(Position).ColumnNumber, "FBL-STR-039", Messages(Position)) = 0 Then Exit For
    Next Position
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: comparison publication failed for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Position As LongInt = 0 To SiteCount - 1
        ConstantReportAt Sites(Position).Path, Sites(Position).LineNumber, Sites(Position).ColumnNumber, "FBL-STR-039", Messages(Position), "string", SEVERITY_WARNING
    Next Position
End Sub

#EndIf
' end of fb_linter_suspicious_string_compare.bi
