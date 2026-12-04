' Project: fb-linter string readability
' File: fb_linter_string_compare.bi
' Purpose: Review bound StrComp and C string equality/truth comparisons.
' Responsibilities: Bound API/signature, original byte-string inputs, pure
' selected mode, terminated pointer views and atomic source-verified publication.
' This file intentionally does NOT equate StrComp's Err effect with native
' equality, infer a user Compare method's contract or rewrite source.
#Ifndef FB_LINTER_STRING_COMPARE_BI
#Define FB_LINTER_STRING_COMPARE_BI

Const STRING_COMPARE_WORK As LongInt = 32000000
Const STRING_COMPARE_SITE_LIMIT As LongInt = 4096

Private Function StringCompareOriginal(ByRef InputFact As SemanticExpressionFact, ByRef Result As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt) As Integer
    If SemanticExpressionUngroup(InputFact, Result, WorkLeft) = 0 Then Return 0
    For Depth As Integer = 0 To SEMANTIC_EXPRESSION_MACRO_DEPTH
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Result.OperatorRow > 0 Then Return -1
        Dim As SemanticExpressionFact Previous
        If SemanticExpressionPredecessor(Result, Previous) = 0 Then Return -1
        If Previous.Identity >= Result.Identity OrElse SemanticExpressionSameType(Result, Previous) = 0 OrElse _
           Result.ClassId <> Previous.ClassId OrElse Result.SymbolId <> Previous.SymbolId Then Return -1
        Result = Previous
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function StringCompareByteDomain(ByRef Fact As SemanticExpressionFact, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Original
    If StringCompareOriginal(Fact, Original, WorkLeft) = 0 Then Return 0
    If Original.PointerDepth OrElse Schema20Choice(Original.Primitive, "|string|fixed-string|zstring|") = 0 Then Return 0
    If Original.Primitive = "zstring" Then
        Dim As ULong Units()
        Dim As Integer UnitCount, Known
        If SemanticStringConstantUnits(Original, 0, Units(), UnitCount, Known, WorkLeft, FailureText) = 0 Then Return 0
        If Known Then
            ' A zero-containing literal can be truncated by descriptor argument
            ' conversion while a native constant comparison retains its units.
            ' Runtime ZString storage and managed/fixed byte strings have their
            ' own domains; do not transfer this literal exception to all strings.
            For Position As Integer = 0 To UnitCount - 1
                WorkLeft -= 1
                If WorkLeft < 0 OrElse Units(Position) = 0 Then Return 0
            Next Position
        End If
    End If
    Return -1
End Function

Private Function StringCompareApi(ByRef InputFact As SemanticExpressionFact, ByRef Calls As SemanticCallIndex, _
    CallSlots() As LongInt, ByRef Values As RepeatedValueContext, ByRef CallFact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If StringCompareOriginal(InputFact, CallFact, WorkLeft) = 0 Then Return 0
    If CallFact.ClassId <> 9 OrElse CallFact.PointerDepth OrElse CallFact.Primitive <> "long" OrElse _
       CallFact.OperatorRow OrElse CallFact.SymbolId < 1 Then Return 0
    Dim As LongInt CallSlot = CallSlots(CallFact.RowIndex)
    If CallSlot <= 0 Then Return 0
    Dim As LongInt CallRow = Calls.Nodes(CallSlot).RowIndex
    Dim As String ProcedureText = LTrim(Str(CallFact.SymbolId))
    Dim As LongInt Declaration = Schema27Find("T", ProcedureText), Signature = Schema27Find("F", ProcedureText)
    If Schema27Value(Declaration, 15) <> "fb_StrComp" OrElse _
       Schema27Number(CallRow, 9) <> CallFact.SymbolId OrElse Schema27Property(Schema27Value(CallRow, 1), "call-kind") <> "direct" OrElse _
       Calls.Nodes(CallSlot).LeftSlot <> 0 OrElse Schema27Find("G", ProcedureText, "-1") Then Return 0
    Dim As LongInt BodyRow = Schema27First("P")
    Do While BodyRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(BodyRow, 1) = ProcedureText Then Return 0
        BodyRow = Schema27Rows(BodyRow).NextTag
    Loop
    Dim As String Linkage = Schema27Value(Schema27Find("K", "symbol", ProcedureText, "procedure-linkage"), 4)
    If Linkage <> "c" AndAlso Linkage <> "rtlib" Then Return 0
    Dim As String TargetName = Schema27Value(Schema27Find("Q", LTrim(Str(CallFact.ModuleOrdinal))), 2)
    Dim As String Convention = Schema27Value(Signature, 3)
    ' FBCALL is stdcall on Win32 and cdecl on Unix. Win64 unifies both.
    Select Case TargetName
    Case "win32": If Convention <> "stdcall" Then Return 0
    Case "win64": If Convention <> "stdcall" AndAlso Convention <> "cdecl" Then Return 0
    Case Else: If Convention <> "cdecl" Then Return 0
    End Select
    If Schema27Value(Signature, 2) <> "function" OrElse Schema27Number(Signature, 4) <> 3 OrElse _
       Schema27Number(Signature, 6) <> 0 OrElse Schema27Number(Declaration, 6) <> 11 OrElse _
       Schema27Number(Declaration, 7) <> 0 OrElse SemanticCallFormal(CallFact.SymbolId, 2, "int") = 0 Then Return 0
    For Ordinal As Integer = 0 To 1
        Dim As LongInt Formal = Schema27Find("G", ProcedureText, LTrim(Str(Ordinal)))
        Dim As LongInt FormalType = Schema27Find("T", Schema27Value(Formal, 2))
        ' The primitive number changes across compiler ABIs. Preserve the
        ' const modifier and selected by-reference ABI while resolving String
        ' through the accepted module's primitive table.
        Dim As LongInt FormalDtype = Schema27Number(FormalType, 6)
        If Schema27Value(Formal, 4) <> "byref" OrElse FormalDtype < 0 OrElse _
           FormalDtype - (FormalDtype And 31) <> 512 OrElse _
           Schema27PrimitiveName(FormalDtype, CallFact.ModuleOrdinal) <> "string" OrElse _
           Schema27Number(FormalType, 7) <> 0 Then Return 0
    Next Ordinal
    If Calls.Nodes(CallSlot).SourceAmbiguous Then FailureText = "string comparison call origin is ambiguous": Return 0
    Dim As LongInt ModeSlot
    If SemanticCallSelectedArgument(Calls, CallSlot, 2, ModeSlot, WorkLeft, FailureText) = 0 Then Return 0
    Dim As SemanticKnownBits Bits
    If SemanticNativeKnownBits(Calls, Calls.Nodes(ModeSlot).LeftSlot, Bits, WorkLeft, FailureText) = 0 Then Return 0
    If Bits.OneBits <> 0 OrElse Bits.ZeroBits <> SemanticKnownBitsMask(Bits.Bits) Then Return 0
    Dim As LongInt ModeId = Schema27Number(Calls.Nodes(ModeSlot).RowIndex, 1)
    Dim As String DefaultFlag = Schema27Property(LTrim(Str(ModeId)), "default-argument")
    If DefaultFlag = "1" Then
        If Schema27Number(Schema27Find("G", ProcedureText, "2"), 5) <> 1 OrElse _
           Schema27Find("K", "node", LTrim(Str(ModeId)), "call-argument-expression") Then
            FailureText = "string comparison default mode is inconsistent": Return 0
        End If
    ElseIf DefaultFlag = "0" Then
        Dim As SemanticExpressionFact ModeFact
        If SemanticCallArgumentInput(ModeId, ModeFact) = 0 Then FailureText = "string comparison mode origin is unavailable": Return 0
        Dim As String KeyText = RepeatedSourceKey(ModeFact.RowIndex, Values, WorkLeft)
        If Len(KeyText) = 0 Then Return 0
    Else
        FailureText = "string comparison default mode flag is unavailable": Return 0
    End If
    For Ordinal As Integer = 0 To 1
        Dim As LongInt ArgumentSlot
        Dim As SemanticExpressionFact ArgumentFact
        If SemanticCallArgument(Calls, CallSlot, Ordinal, ArgumentSlot, ArgumentFact, WorkLeft, FailureText) = 0 Then Return 0
        If StringCompareByteDomain(ArgumentFact, WorkLeft, FailureText) = 0 Then Return 0
    Next Ordinal
    Return -1
End Function

Private Function StringCompareWideCodeUnit(ByRef Primitive As String, ByVal ModuleOrdinal As LongInt) As Integer
    ' CRT headers declare wchar_t through target-sized integer code units,
    ' rather than the language's WString datatype. Compare pointee widths,
    ' not NT's pointer-storage size. Signedness cannot change zero equality.
    Dim As LongInt CharacterBytes = Schema27Number(Schema27Find("Y", LTrim(Str(ModuleOrdinal)), "7"), 4)
    Select Case CharacterBytes
    Case 1: Return Schema20Choice(Primitive, "|byte|ubyte|")
    Case 2: Return Schema20Choice(Primitive, "|short|ushort|")
    Case 4
        If Schema20Choice(Primitive, "|long|ulong|") Then Return -1
        Return (Schema20Choice(Primitive, "|integer|uinteger|") AndAlso _
            Schema27Number(Schema27Find("Q", LTrim(Str(ModuleOrdinal))), 6) = 4)
    End Select
    Return 0
End Function

Private Function StringCompareWideFormal(ByVal ProcedureId As LongInt, ByVal Ordinal As Integer, ByVal ModuleOrdinal As LongInt) As Integer
    If SemanticCallFormal(ProcedureId, Ordinal, "wide") Then Return -1
    Dim As LongInt Formal = Schema27Find("G", LTrim(Str(ProcedureId)), LTrim(Str(Ordinal)))
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", Schema27Value(Formal, 2), "value")
    Dim As LongInt Depth = Schema27Number(TypeRow, 6)
    Dim As String Mode = Schema27Value(Formal, 4), Primitive = Schema27Value(TypeRow, 4)
    If Mode = "byref" Then Depth += 1
    If (Mode <> "byval" AndAlso Mode <> "byref") OrElse Depth <> 1 OrElse Schema27Number(TypeRow, 5) Then Return 0
    Return StringCompareWideCodeUnit(Primitive, ModuleOrdinal)
End Function

Private Function StringCompareCrtApi(ByRef InputFact As SemanticExpressionFact, ByRef Calls As SemanticCallIndex, _
    CallSlots() As LongInt, ByRef CallFact As SemanticExpressionFact, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If StringCompareOriginal(InputFact, CallFact, WorkLeft) = 0 Then Return 0
    If CallFact.ClassId <> 9 OrElse CallFact.PointerDepth OrElse CallFact.Primitive <> "long" OrElse _
       CallFact.OperatorRow OrElse CallFact.SymbolId < 1 Then Return 0
    Dim As LongInt CallSlot = CallSlots(CallFact.RowIndex)
    If CallSlot <= 0 Then Return 0
    Dim As String AliasText = SemanticCallExternalAlias(Calls, CallSlot, WorkLeft, FailureText)
    If AliasText <> "strcmp" AndAlso AliasText <> "wcscmp" Then Return 0
    Dim As String ProcedureText = LTrim(Str(CallFact.SymbolId)), Primitive = IIf(AliasText = "strcmp", "zstring", "wstring")
    Dim As LongInt Signature = Schema27Find("F", ProcedureText), Declaration = Schema27Find("T", ProcedureText)
    If Schema27Number(Signature, 4) <> 2 OrElse Schema27Number(Declaration, 6) <> 11 OrElse _
       Schema27Number(Declaration, 7) <> 0 Then Return 0
    If Calls.Nodes(CallSlot).SourceAmbiguous Then FailureText = "C string comparison call origin is ambiguous": Return 0
    For Ordinal As Integer = 0 To 1
        If AliasText = "strcmp" Then
            If SemanticCallFormal(CallFact.SymbolId, Ordinal, "char") = 0 Then Return 0
        ElseIf StringCompareWideFormal(CallFact.SymbolId, Ordinal, CallFact.ModuleOrdinal) = 0 Then
            Return 0
        End If
        Dim As LongInt ArgumentSlot
        Dim As SemanticExpressionFact ArgumentFact, Original
        If SemanticCallArgument(Calls, CallSlot, Ordinal, ArgumentSlot, ArgumentFact, WorkLeft, FailureText) = 0 Then Return 0
        If StringCompareOriginal(ArgumentFact, Original, WorkLeft) = 0 Then Return 0
        For Depth As Integer = 0 To SEMANTIC_EXPRESSION_MACRO_DEPTH
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            If Original.Primitive = Primitive OrElse Original.PointerDepth <> 1 OrElse _
               Schema27Value(Original.OperatorRow, 2) <> "cast" OrElse Schema27Value(Original.RowIndex, 11) <> "builtin" Then Exit For
            Dim As SemanticExpressionFact Previous
            If SemanticExpressionRead(Schema27Number(Original.OperatorRow, 4), Previous) = 0 OrElse Previous.PointerDepth <> 1 Then Return 0
            If Previous.Identity >= Original.Identity OrElse StringCompareOriginal(Previous, Original, WorkLeft) = 0 Then Return 0
        Next Depth
        ' Managed/fixed strings retain bytes after NUL under native equality.
        ' Explicit ZString/WString pointer views state the terminated domain;
        ' merely passing a managed String to C does not state that replacement.
        If Original.PointerDepth > 1 OrElse Original.SubtypeId Then Return 0
        If Original.Primitive <> Primitive Then
            If Original.PointerDepth <> 1 Then Return 0
            If AliasText = "strcmp" Then
                If Schema20Choice(Original.Primitive, "|byte|ubyte|") = 0 Then Return 0
            ElseIf StringCompareWideCodeUnit(Original.Primitive, CallFact.ModuleOrdinal) = 0 Then
                Return 0
            End If
        End If
        Dim As SemanticKnownBits Bits
        If SemanticNativeKnownBits(Calls, Calls.Nodes(ArgumentSlot).LeftSlot, Bits, WorkLeft, FailureText) = 0 Then Return 0
        If Bits.Bits > 0 AndAlso Bits.OneBits = 0 AndAlso Bits.ZeroBits = SemanticKnownBitsMask(Bits.Bits) Then Return 0
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        If Original.PointerDepth > 0 AndAlso NumericSemanticInteger(Original.RowIndex, Magnitude, NegativeValue) Then
            If Magnitude = 0 Then Return 0
        End If
        If Original.PointerDepth = 0 Then
            Dim As String Payload = Original.ValueText
            Dim As Integer UnitWidth
            If Original.ValueKind = "bytes" Then UnitWidth = 2
            If Original.ValueKind = "wide-units" Then UnitWidth = 8
            If UnitWidth > 0 Then
                For Position As Integer = 1 To Len(Payload) Step UnitWidth
                    WorkLeft -= 1
                    If WorkLeft < 0 OrElse Mid(Payload, Position, UnitWidth) = String(UnitWidth, "0") Then Return 0
                Next Position
            End If
        End If
    Next Ordinal
    Return -1
End Function

Private Sub StringCompareTruth(ByVal ExpressionRow As LongInt, Candidates() As UByte, ByRef WorkLeft As LongInt)
    For Depth As Integer = 0 To SEMANTIC_EXPRESSION_MACRO_DEPTH
        WorkLeft -= 1
        If WorkLeft < 0 OrElse ExpressionRow = 0 Then Exit Sub
        Dim As SemanticExpressionFact InputFact, Fact
        If SemanticExpressionRead(Schema27Number(ExpressionRow, 1), InputFact) = 0 OrElse _
           StringCompareOriginal(InputFact, Fact, WorkLeft) = 0 Then Exit Sub
        Dim As String Family = Schema27Value(Fact.OperatorRow, 2), Operation = Schema27Value(Fact.OperatorRow, 3)
        ' Numeric NOT is bitwise. Only normalized Boolean NOT can be crossed.
        If Fact.Primitive = "boolean" AndAlso Fact.PointerDepth = 0 AndAlso _
           (Family = "cast" OrElse (Family = "unary" AndAlso Operation = "not")) Then
            ExpressionRow = Schema27Find("E", Schema27Value(Fact.OperatorRow, 4))
        Else
            Candidates(Fact.RowIndex) = 1: Exit Sub
        End If
    Next Depth
    WorkLeft = -1
End Sub

#Include Once "fb_linter_string_compare_contracts.bi"

Sub RunStringCompareChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-STR-038", "string") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: string comparison needs complete compiler inputs for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 9) = {"typed-source-expressions", "parsed-expression-origins", "selected-call-argument-inputs", _
        "procedure-linkage", "if-condition-inputs", "loop-condition-inputs", "original-iif-inputs", "explicit-cast-inputs", "numeric-assignment-targets", "lowered-ast"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Position As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Position)) = 0 Then
                RecordAnalysisFailure "fb-linter: string comparison needs " + Required(Position) + " for " + RootPath: Exit Sub
            End If
        Next Position
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = STRING_COMPARE_WORK, ByteCount
    Dim As String FailureText
    Dim As SemanticCallIndex Calls
    Dim As SemanticExpressionPolicyIndex Context
    Dim As RepeatedValueContext Values
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 OrElse SemanticExpressionPolicyBuild(Context, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    RepeatedValueIndex Values, WorkLeft
    Dim As UdtCompareIndex Contracts
    If Len(Options.CompareEqualityEquivalentTypes) > 0 Then
        If UdtCompareBuild(Contracts, Calls, WorkLeft, FailureText) = 0 Then
            If Len(FailureText) = 0 Then FailureText = "UDT comparison traversal budget exceeded"
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
        End If
    End If
    Dim As LongInt CallSlots()
    Dim As UByte Candidates(), Pending()
    ReDim CallSlots(0 To Schema27RowCount): ReDim Candidates(0 To Schema27RowCount): ReDim Pending(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2)), ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            ' Lowering a comparison can leave the native call node without a
            ' datatype. The source-expression link and procedure identity
            ' still connect it to the typed parser call; a known native type
            ' must continue to agree with that parser type.
            If Schema27Number(NodeRow, 4) = 9 AndAlso Schema27Number(ExpressionRow, 8) = 9 AndAlso _
               Schema27Value(NodeRow, 9) = Schema27Value(ExpressionRow, 13) AndAlso _
               (Schema27Value(NodeRow, 8) = "0" OrElse Schema27Value(NodeRow, 8) = Schema27Value(ExpressionRow, 12)) Then
                Dim As LongInt Slot = Calls.RowToNode(NodeRow)
                If CallSlots(ExpressionRow) = 0 OrElse CallSlots(ExpressionRow) = Slot Then
                    CallSlots(ExpressionRow) = Slot
                Else
                    CallSlots(ExpressionRow) = -1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As IfConditionInput Conditions()
    Dim As IifExpressionInput Iifs()
    Dim As LongInt ConditionCount, IifCount
    If IndexIfConditionInputs(Conditions(), ConditionCount) = 0 OrElse IndexIifExpressionInputs(Iifs(), IifCount) = 0 OrElse _
       Schema27ValidateLoopConditionCoverage() = 0 Then FailureText = "string comparison conditional inputs are incomplete"
    For Position As LongInt = 1 To ConditionCount
        StringCompareTruth Conditions(Position).ExpressionRow, Candidates(), WorkLeft
    Next Position
    For Position As LongInt = 1 To IifCount
        StringCompareTruth Iifs(Position).ConditionRow, Candidates(), WorkLeft
    Next Position
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String PropertyName = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(PropertyName, 26) = "loop-condition-expression:" Then
            StringCompareTruth Schema27Find("E", Schema27Value(RowIndex, 4)), Candidates(), WorkLeft
        ElseIf Schema27Value(RowIndex, 1) = "expression" AndAlso PropertyName = "assignment-target-dtype" AndAlso _
               (Schema27Number(RowIndex, 4) And &H1FF) = 1 Then
            StringCompareTruth Schema27Find("E", Schema27Value(RowIndex, 2)), Candidates(), WorkLeft
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        Dim As SemanticExpressionFact Fact
        If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 Then FailureText = "string comparison expression is unavailable": Exit Do
        Dim As String Family = Schema27Value(RowIndex, 2), Operation = Schema27Value(RowIndex, 3)
        If Family = "cast" AndAlso Fact.Primitive = "boolean" AndAlso Fact.PointerDepth = 0 Then
            StringCompareTruth Fact.RowIndex, Candidates(), WorkLeft
        ElseIf Family = "binary" AndAlso Schema20Choice(Operation, "|logical-and|logical-or|") Then
            StringCompareTruth Schema27Find("E", Schema27Value(RowIndex, 4)), Candidates(), WorkLeft
            StringCompareTruth Schema27Find("E", Schema27Value(RowIndex, 5)), Candidates(), WorkLeft
        ElseIf Family = "binary" AndAlso Schema20Choice(Operation, "|equal|not-equal|") AndAlso Fact.ClassId = 3 AndAlso Schema27Value(Fact.RowIndex, 11) = "builtin" Then
            For Side As Integer = 4 To 5
                Dim As LongInt OtherRow = Schema27Find("E", Schema27Value(RowIndex, 9 - Side))
                Dim As ULongInt Magnitude
                Dim As Integer NegativeValue
                If NumericSemanticInteger(OtherRow, Magnitude, NegativeValue) AndAlso Magnitude = 0 Then
                    Dim As String ZeroKey = RepeatedSourceKey(OtherRow, Values, WorkLeft)
                    If Len(ZeroKey) = 0 Then Continue For
                    Dim As SemanticExpressionFact InputFact, CallFact
                    If SemanticExpressionRead(Schema27Number(RowIndex, Side), InputFact) = 0 Then FailureText = "string comparison operand is unavailable": Exit For
                    If StringCompareOriginal(InputFact, CallFact, WorkLeft) Then Candidates(CallFact.RowIndex) = 1
                End If
            Next Side
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Number(RowIndex, 4) = 22 Then
            Dim As LongInt Formal = Schema27Find("T", Schema27Value(RowIndex, 9))
            If Schema27Value(Formal, 3) = "parameter" AndAlso (Schema27Number(Formal, 6) And &H1FF) = 1 Then
                Dim As LongInt Argument = Schema27Find("K", "node", Schema27Value(RowIndex, 1), "call-argument-expression")
                If Argument Then StringCompareTruth Schema27Find("E", Schema27Value(Argument, 4)), Candidates(), WorkLeft
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As FormalSpanFinding Sites(0 To STRING_COMPARE_SITE_LIMIT - 1)
    Dim As String Messages(0 To STRING_COMPARE_SITE_LIMIT - 1)
    Dim As LongInt SiteCount
    Dim As String Bytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then FailureText = "string comparison sources are incomplete: " + FailureText
    RowIndex = Schema27First("E")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If Candidates(RowIndex) Then
            Dim As SemanticExpressionFact Fact, CallFact
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 Then FailureText = "string comparison candidate is unavailable": Exit Do
            Dim As Integer ApiKind
            If StringCompareApi(Fact, Calls, CallSlots(), Values, CallFact, WorkLeft, FailureText) Then
                ApiKind = 1
            ElseIf Len(FailureText) = 0 AndAlso StringCompareCrtApi(Fact, Calls, CallSlots(), CallFact, WorkLeft, FailureText) Then
                ApiKind = 2
            ElseIf Len(FailureText) = 0 AndAlso Len(Options.CompareEqualityEquivalentTypes) > 0 Then
                If UdtCompareClassify(Fact, Contracts, Values, CallFact, WorkLeft, FailureText) Then ApiKind = 3
            End If
            If ApiKind AndAlso Pending(CallFact.RowIndex) = 0 Then
                Dim As Integer ConstantDeclaration, HasUse
                If SemanticExpressionPolicyContext(Context, CallFact, ConstantDeclaration, HasUse, WorkLeft, FailureText) Then
                    If ConstantDeclaration = 0 AndAlso HasUse Then
                        Dim As SemanticExpressionOrigin Origin
                        Dim As String AnchorText
                        If SemanticExpressionGetOrigin(CallFact, Origin, WorkLeft) = 0 Then FailureText = "string comparison physical origin is unavailable": Exit Do
                        If SiteCount >= STRING_COMPARE_SITE_LIMIT Then FailureText = "string comparison site budget exceeded": Exit Do
                        If UnusedRoundingLocation(Origin.LocationRow, Sites(SiteCount), AnchorText, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                        If ApiKind = 1 Then
                            Messages(SiteCount) = "Binary StrComp is used only for equality or truth; review native '=' or '<>' in the same byte-string domain. StrComp updates Err, so retain that observable effect and the original operand evaluations. No automatic rewrite."
                        ElseIf ApiKind = 3 Then
                            Messages(SiteCount) = "This configured Compare/equality contract has a compiler-selected compatible equality operator and matching parameter conversions. Review equality-based truth; retain Boolean normalization, invert normalized truth for inequality, and preserve the original result type and API effects. No automatic rewrite."
                        Else
                            Messages(SiteCount) = "This bound C string comparison is used only for equality or truth; review native comparison of the terminated contents. Use ZString Ptr/WString Ptr views before dereferencing numeric character pointers; comparing pointer addresses changes the meaning. Preserve buffer validity, lifetime, encoding and evaluations. No automatic rewrite."
                        End If
                        Pending(CallFact.RowIndex) = 1: SiteCount += 1
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    SemanticExpressionPolicyReset Context
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "string comparison traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Position As LongInt = 0 To SiteCount - 1
        If PlanFindingPublication(Sites(Position).Path, Sites(Position).LineNumber, Sites(Position).ColumnNumber, "FBL-STR-038", Messages(Position)) = 0 Then Exit For
    Next Position
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: string comparison publication failed for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Position As LongInt = 0 To SiteCount - 1
        ConstantReportAt Sites(Position).Path, Sites(Position).LineNumber, Sites(Position).ColumnNumber, "FBL-STR-038", Messages(Position), "string", SEVERITY_INFO
    Next Position
End Sub

#EndIf
' end of fb_linter_string_compare.bi
