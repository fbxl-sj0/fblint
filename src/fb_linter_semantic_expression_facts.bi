' Project: fb-linter semantic infrastructure
' File: fb_linter_semantic_expression_facts.bi
' Purpose: Give rule passes typed access to the compiler's parsed expressions.
' Responsibilities: Original and selected operands, literals, calls and origins.
' This file intentionally does NOT recreate parsing, evaluate BASIC or guess effects.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_EXPRESSION_FACTS_BI
#Define FB_LINTER_SEMANTIC_EXPRESSION_FACTS_BI

' Query results own copied strings, not pointers into the row array. A handle
' belongs to one accepted model epoch. Reset, rejection and secondary-model
' suspension invalidate it even when a later expression happens to reuse its ID.
' The root reader and its consumers remain synchronous; no thread may reset the
' index during a query. Missing coverage is unknown, never evidence of absence.

Const SEMANTIC_EXPRESSION_STEP_LIMIT As LongInt = 1000000
Const SEMANTIC_EXPRESSION_MACRO_DEPTH As Integer = 64

Type SemanticExpressionFact
    Epoch As ULongInt
    RowIndex As LongInt
    Identity As LongInt
    ModuleOrdinal As LongInt
    Dtype As LongInt
    SymbolId As LongInt
    SubtypeId As LongInt
    ClassId As LongInt
    TypeRow As LongInt
    ValueRow As LongInt
    OperatorRow As LongInt
    StatementRow As LongInt
    Primitive As String
    PointerDepth As Integer
    StorageBytes As LongInt
    HasStorageBytes As Integer
    ValueKind As String
    ValueText As String
End Type

Type SemanticExpressionOperation
    Result As SemanticExpressionFact
    OriginalLeft As SemanticExpressionFact
    OriginalRight As SemanticExpressionFact
    SelectedLeft As SemanticExpressionFact
    SelectedRight As SemanticExpressionFact
    Family As String
    OperatorText As String
    HasSelectedOperands As Integer
End Type

Type SemanticNumericLiteral
    Expression As SemanticExpressionFact
    Kind As String
    Radix As String
    CanonicalText As String
    TextComplete As Integer
End Type

Type SemanticExpressionOrigin
    Epoch As ULongInt
    ExpressionId As LongInt
    LocationRow As LongInt
    SourceRow As LongInt
    FileRow As LongInt
    MacroRow As LongInt
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    EndLineNumber As LongInt
    EndColumnNumber As LongInt
    StartByte As LongInt
    EndByte As LongInt
    Generated As Integer
    HasPhysicalRange As Integer
End Type

Type SemanticSizeQuery
    Result As SemanticExpressionFact
    Operand As SemanticExpressionFact
    Kind As String
    InputKind As String
    InputDtype As LongInt
    InputSubtype As LongInt
    HasOperand As Integer
End Type

Type SemanticStringIntrinsic
    Result As SemanticExpressionFact
    Kind As String
    ArgumentCount As Integer
    IsAny As Integer
End Type

Type SemanticSourceAssignment
    Value As SemanticExpressionFact
    TargetSymbolId As LongInt
    NamedSymbolId As LongInt
    Kind As String
End Type

Type SemanticFormalDefault
    Value As SemanticExpressionFact
    ParameterSymbolId As LongInt
End Type

' -------------------------------------------------------------------------
' Immutable fact handles and exact target-selected types
' -------------------------------------------------------------------------

Function SemanticExpressionLive(ByRef Fact As SemanticExpressionFact) As Integer
    If Schema27FactsComplete = 0 OrElse Fact.Epoch = 0 OrElse Fact.Epoch <> Schema27Epoch OrElse _
       Fact.RowIndex < 1 OrElse Fact.RowIndex > Schema27RowCount Then Return 0
    Return (Schema27Number(Fact.RowIndex, 1) = Fact.Identity AndAlso _
        Schema27Rows(Fact.RowIndex).ModuleOrdinal = Fact.ModuleOrdinal)
End Function

Function SemanticExpressionRead(ByVal Identity As LongInt, ByRef Fact As SemanticExpressionFact) As Integer
    Dim As SemanticExpressionFact EmptyFact
    Fact = EmptyFact
    If Schema27FactsComplete = 0 OrElse Schema27Epoch = 0 OrElse Identity < 1 Then Return 0
    Dim As String IdentityText = LTrim(Str(Identity))
    Dim As LongInt RowIndex = Schema27Find("E", IdentityText)
    Dim As LongInt TypeRow = Schema27Find("NT", "expression", IdentityText, "value")
    If RowIndex = 0 OrElse TypeRow = 0 Then Return 0
    Dim As LongInt Dtype = Schema27Number(RowIndex, 12), Subtype = Schema27Number(RowIndex, 14)
    Dim As LongInt PointerDepth = (Dtype And &h1e0) Shr 5
    ' E field 13 is a referenced symbol. Field 14 is the nominal subtype.
    ' Equal storage widths do not make Long and Integer the same selected type.
    If Dtype < 0 OrElse PointerDepth > SCHEMA27_NATIVE_POINTER_DEPTH_LIMIT OrElse Schema27Number(TypeRow, 5) <> Subtype OrElse _
       Schema27Number(TypeRow, 6) <> PointerDepth OrElse _
       Schema27Value(TypeRow, 4) <> Schema27PrimitiveName(Dtype, Schema27Rows(RowIndex).ModuleOrdinal) Then Return 0
    Fact.Epoch = Schema27Epoch
    Fact.RowIndex = RowIndex
    Fact.Identity = Identity
    Fact.ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
    Fact.Dtype = Dtype
    Fact.SymbolId = Schema27Number(RowIndex, 13)
    Fact.SubtypeId = Subtype
    Fact.ClassId = Schema27Number(RowIndex, 8)
    Fact.TypeRow = TypeRow
    Fact.OperatorRow = Schema27Find("EX", IdentityText)
    Fact.StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "expression", IdentityText), 3))
    Fact.Primitive = Schema27Value(TypeRow, 4)
    Fact.PointerDepth = CInt(PointerDepth)
    Fact.HasStorageBytes = (Len(Schema27Value(TypeRow, 9)) > 0)
    If Fact.HasStorageBytes Then Fact.StorageBytes = Schema27Number(TypeRow, 9)
    Fact.ValueRow = Schema27Find("C", "expression", IdentityText)
    If Fact.ValueRow > 0 Then
        Fact.ValueKind = Schema27Value(Fact.ValueRow, 3)
        Fact.ValueText = Schema27Value(Fact.ValueRow, 4)
    End If
    Return -1
End Function

Function SemanticExpressionHasCapability(ByRef Fact As SemanticExpressionFact, ByVal FeatureText As String) As Integer
    If SemanticExpressionLive(Fact) = 0 Then Return 0
    Return ExpressionReceiptCapability(Fact.ModuleOrdinal, FeatureText)
End Function

Function SemanticExpressionSameType(ByRef LeftFact As SemanticExpressionFact, ByRef RightFact As SemanticExpressionFact) As Integer
    If SemanticExpressionLive(LeftFact) = 0 OrElse SemanticExpressionLive(RightFact) = 0 Then Return 0
    Return (LeftFact.ModuleOrdinal = RightFact.ModuleOrdinal AndAlso LeftFact.Dtype = RightFact.Dtype AndAlso _
        LeftFact.SubtypeId = RightFact.SubtypeId AndAlso LeftFact.Primitive = RightFact.Primitive AndAlso _
        LeftFact.PointerDepth = RightFact.PointerDepth AndAlso LeftFact.HasStorageBytes = RightFact.HasStorageBytes AndAlso _
        LeftFact.StorageBytes = RightFact.StorageBytes)
End Function

Function SemanticExpressionIsNumeric(ByRef Fact As SemanticExpressionFact) As Integer
    If SemanticExpressionLive(Fact) = 0 OrElse Fact.SubtypeId <> 0 OrElse Fact.PointerDepth <> 0 Then Return 0
    Return ExpressionReceiptNumericType(Fact.Dtype, Fact.ModuleOrdinal)
End Function

Function SemanticExpressionIsInteger(ByRef Fact As SemanticExpressionFact) As Integer
    If SemanticExpressionIsNumeric(Fact) = 0 Then Return 0
    Return (Fact.Primitive <> "single" AndAlso Fact.Primitive <> "double")
End Function

' -------------------------------------------------------------------------
' Original operands, converted operands and contributing parser observations
' -------------------------------------------------------------------------

Function SemanticExpressionGetOperation(ByRef Fact As SemanticExpressionFact, ByRef Operation As SemanticExpressionOperation) As Integer
    Dim As SemanticExpressionOperation EmptyOperation
    Operation = EmptyOperation
    If SemanticExpressionLive(Fact) = 0 OrElse Fact.OperatorRow = 0 Then Return 0
    Dim As LongInt LeftId = Schema27Number(Fact.OperatorRow, 4), RightId = Schema27Number(Fact.OperatorRow, 5)
    If LeftId > 0 AndAlso SemanticExpressionRead(LeftId, Operation.OriginalLeft) = 0 Then Return 0
    If RightId > 0 AndAlso SemanticExpressionRead(RightId, Operation.OriginalRight) = 0 Then Return 0
    Operation.Result = Fact
    Operation.Family = Schema27Value(Fact.OperatorRow, 2)
    Operation.OperatorText = Schema27Value(Fact.OperatorRow, 3)
    Dim As String IdentityText = LTrim(Str(Fact.Identity))
    If SemanticExpressionHasCapability(Fact, "selected-numeric-operands") Then
        Dim As LongInt SelectedLeftId = ExpressionReceiptNumber(IdentityText, "numeric-selected-left-expression")
        Dim As LongInt SelectedRightId = ExpressionReceiptNumber(IdentityText, "numeric-selected-right-expression")
        If SelectedLeftId > 0 AndAlso SelectedRightId > 0 Then
            If SemanticExpressionRead(SelectedLeftId, Operation.SelectedLeft) = 0 OrElse _
               SemanticExpressionRead(SelectedRightId, Operation.SelectedRight) = 0 Then Return 0
            Operation.HasSelectedOperands = -1
        End If
    End If
    Return -1
End Function

Function SemanticExpressionPredecessor(ByRef Fact As SemanticExpressionFact, ByRef Previous As SemanticExpressionFact) As Integer
    Dim As SemanticExpressionFact EmptyFact
    Previous = EmptyFact
    If SemanticExpressionHasCapability(Fact, "parsed-expression-origins") = 0 Then Return 0
    Dim As LongInt LinkRow = Schema27Alias(Schema27Key("expression-predecessor", LTrim(Str(Fact.Identity))))
    If LinkRow = 0 Then Return 0
    ' This is provenance, not equality. A folded addition may share storage
    ' with a literal operand while having a different value and type.
    Return SemanticExpressionRead(Schema27Number(LinkRow, 4), Previous)
End Function

Function SemanticExpressionUngroup(ByRef Fact As SemanticExpressionFact, ByRef Result As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As SemanticExpressionFact Current = Fact
    Dim As SemanticExpressionFact EmptyFact
    Result = EmptyFact
    If SemanticExpressionLive(Current) = 0 Then Return 0
    Do While Current.OperatorRow > 0 AndAlso Schema27Value(Current.OperatorRow, 2) = "group"
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As SemanticExpressionFact Child
        If SemanticExpressionRead(Schema27Number(Current.OperatorRow, 4), Child) = 0 OrElse _
           Child.Identity >= Current.Identity OrElse SemanticExpressionSameType(Current, Child) = 0 Then Return 0
        Current = Child
    Loop
    Result = Current
    Return -1
End Function

' -------------------------------------------------------------------------
' Complete literal, destination, query and intrinsic selections
' -------------------------------------------------------------------------

Function SemanticExpressionGetLiteral(ByRef Fact As SemanticExpressionFact, ByRef Literal As SemanticNumericLiteral) As Integer
    Dim As SemanticNumericLiteral EmptyLiteral
    Literal = EmptyLiteral
    If SemanticExpressionHasCapability(Fact, "parsed-numeric-literals") = 0 Then Return 0
    Dim As String IdentityText = LTrim(Str(Fact.Identity))
    If Schema27Find("K", "expression", IdentityText, "numeric-literal-kind") = 0 Then Return 0
    Literal.Expression = Fact
    Literal.Kind = ExpressionReceiptProperty(IdentityText, "numeric-literal-kind")
    Literal.Radix = ExpressionReceiptProperty(IdentityText, "numeric-literal-base")
    Literal.CanonicalText = ExpressionReceiptProperty(IdentityText, "numeric-literal-text")
    Literal.TextComplete = (ExpressionReceiptProperty(IdentityText, "numeric-literal-text-complete") = "1")
    Return -1
End Function

Function SemanticExpressionFindLiteral(ByRef Fact As SemanticExpressionFact, ByRef Literal As SemanticNumericLiteral, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As SemanticNumericLiteral EmptyLiteral
    Literal = EmptyLiteral
    Dim As SemanticExpressionFact Current = Fact
    If SemanticExpressionLive(Current) = 0 Then Return 0
    Do
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If SemanticExpressionGetLiteral(Current, Literal) Then Return -1
        Dim As SemanticExpressionFact Previous
        If Current.OperatorRow > 0 Then
            If Schema27Value(Current.OperatorRow, 2) <> "group" OrElse _
               SemanticExpressionRead(Schema27Number(Current.OperatorRow, 4), Previous) = 0 Then Return 0
        Else
            ' A same-value folded calculation is still a calculation. Follow
            ' precedence observations only when no operator was selected.
            If Len(Schema27Value(Current.RowIndex, 10)) > 0 OrElse _
               SemanticExpressionPredecessor(Current, Previous) = 0 Then Return 0
        End If
        If Previous.Identity >= Current.Identity OrElse SemanticExpressionSameType(Current, Previous) = 0 OrElse _
           Current.ValueRow = 0 OrElse Previous.ValueRow = 0 OrElse _
           Current.ValueKind <> Previous.ValueKind OrElse Current.ValueText <> Previous.ValueText Then Return 0
        Current = Previous
    Loop
End Function

Function SemanticExpressionAssignment(ByRef Fact As SemanticExpressionFact, ByRef TargetDtype As LongInt, ByRef KindText As String) As Integer
    TargetDtype = 0: KindText = ""
    If SemanticExpressionHasCapability(Fact, "numeric-assignment-targets") = 0 Then Return 0
    Dim As String IdentityText = LTrim(Str(Fact.Identity))
    If Schema27Find("K", "expression", IdentityText, "assignment-kind") = 0 Then Return 0
    TargetDtype = ExpressionReceiptNumber(IdentityText, "assignment-target-dtype")
    KindText = ExpressionReceiptProperty(IdentityText, "assignment-kind")
    Return -1
End Function

Function SemanticSourceNameSymbol(ByVal SymbolId As LongInt) As LongInt
    If Schema27FactsComplete = 0 OrElse SymbolId < 1 Then Return 0
    Dim As String IdentityText = LTrim(Str(SymbolId))
    Dim As LongInt SymbolRow = Schema27Find("S", IdentityText)
    Dim As LongInt TypeRow = Schema27Find("T", IdentityText)
    If SymbolRow = 0 OrElse TypeRow = 0 Then Return 0
    If Schema27Value(TypeRow, 18) = "source" Then Return SymbolId
    If Schema27Number(SymbolRow, 3) <> Schema20ClassId("variable") Then Return 0
    Dim As LongInt LinkRow = Schema27Alias(Schema27Key( _
        "source-parameter-variable", LTrim(Str(SymbolId))))
    If LinkRow = 0 Then Return 0
    Dim As LongInt ParameterId = Schema27Number(LinkRow, 2)
    Dim As LongInt ParameterRow = Schema27Find("S", LTrim(Str(ParameterId)))
    Dim As LongInt ParameterType = Schema27Find("T", LTrim(Str(ParameterId)))
    If ParameterId < 1 OrElse ParameterRow = 0 OrElse ParameterType = 0 OrElse _
       Schema27Number(ParameterRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM OrElse _
       Schema27Value(ParameterType, 18) <> "source" Then Return 0
    Return ParameterId
End Function

Function SemanticExpressionSourceAssignment(ByRef Fact As SemanticExpressionFact, _
    ByRef Assignment As SemanticSourceAssignment) As Integer
    Dim As SemanticSourceAssignment EmptyAssignment
    Assignment = EmptyAssignment
    If SemanticExpressionHasCapability(Fact, "source-assignment-targets") = 0 Then Return 0
    Dim As String IdentityText = LTrim(Str(Fact.Identity))
    If Schema27Find("K", "expression", IdentityText, "source-assignment-symbol") = 0 Then Return 0
    Assignment.Value = Fact
    Assignment.TargetSymbolId = ExpressionReceiptNumber(IdentityText, "source-assignment-symbol")
    Assignment.NamedSymbolId = SemanticSourceNameSymbol(Assignment.TargetSymbolId)
    Assignment.Kind = ExpressionReceiptProperty(IdentityText, "source-assignment-kind")
    Return (Assignment.NamedSymbolId > 0)
End Function

Function SemanticFormalDefaultInput(ByVal ParameterSymbolId As LongInt, _
    ByRef FormalDefault As SemanticFormalDefault) As Integer
    Dim As SemanticFormalDefault EmptyDefault
    FormalDefault = EmptyDefault
    If Schema27FactsComplete = 0 OrElse ParameterSymbolId < 1 Then Return 0
    Dim As String IdentityText = LTrim(Str(ParameterSymbolId))
    Dim As LongInt ParameterRow = Schema27Find("S", IdentityText)
    If Schema27Number(ParameterRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM Then Return 0
    Dim As LongInt PropertyRow = Schema27Find( _
        "K", "symbol", IdentityText, "formal-default-expression")
    If PropertyRow = 0 OrElse ExpressionReceiptCapability( _
        Schema27Rows(PropertyRow).ModuleOrdinal, "formal-default-inputs") = 0 Then Return 0
    FormalDefault.ParameterSymbolId = ParameterSymbolId
    Return SemanticExpressionRead(Schema27Number(PropertyRow, 4), FormalDefault.Value)
End Function

Function SemanticExpressionGetSizeQuery(ByRef Fact As SemanticExpressionFact, ByRef Query As SemanticSizeQuery) As Integer
    Dim As SemanticSizeQuery EmptyQuery
    Query = EmptyQuery
    If SemanticExpressionHasCapability(Fact, "size-query-inputs") = 0 Then Return 0
    Dim As String IdentityText = LTrim(Str(Fact.Identity))
    If Schema27Find("K", "expression", IdentityText, "size-query-kind") = 0 Then Return 0
    Query.Result = Fact
    Query.Kind = ExpressionReceiptProperty(IdentityText, "size-query-kind")
    Query.InputKind = ExpressionReceiptProperty(IdentityText, "size-query-input")
    Query.InputDtype = ExpressionReceiptNumber(IdentityText, "size-query-dtype")
    Query.InputSubtype = ExpressionReceiptNumber(IdentityText, "size-query-subtype")
    Dim As LongInt OperandId = ExpressionReceiptNumber(IdentityText, "size-query-operand")
    If OperandId > 0 Then
        If SemanticExpressionRead(OperandId, Query.Operand) = 0 Then Return 0
        Query.HasOperand = -1
    End If
    Return -1
End Function

Function SemanticExpressionSizeQuerySource(ByRef Fact As SemanticExpressionFact, _
    ByRef Source As SemanticExpressionFact) As Integer
    Dim As SemanticExpressionFact NoFact, NativeFact, Previous
    Source = NoFact
    If SemanticExpressionHasCapability(Fact, "size-query-inputs") = 0 OrElse _
       SemanticExpressionRead(Fact.Identity, NativeFact) = 0 Then Return 0
    If SemanticExpressionSameType(Fact, NativeFact) = 0 OrElse Fact.ClassId <> NativeFact.ClassId OrElse _
       Fact.SymbolId <> NativeFact.SymbolId OrElse Fact.ValueKind <> NativeFact.ValueKind OrElse _
       Fact.ValueText <> NativeFact.ValueText Then Return 0
    Dim As LongInt LinkRow = Schema27Alias(Schema27Key("expression-size-query", LTrim(Str(Fact.Identity))))
    If LinkRow = 0 Then Return -1
    If Schema27Alias(Schema27Key("expression-size-query-ambiguous", LTrim(Str(Fact.Identity)))) > 0 Then Return -1
    If SemanticExpressionRead(Schema27Number(LinkRow, 4), Previous) = 0 Then Return 0
    ' The explicit size-query edge supplies provenance across the parser's
    ' duplicate observations. An ordinary predecessor is not a value proof:
    ' folding can reuse an AST node while changing its type or constant value.
    If SemanticExpressionSameType(Fact, Previous) = 0 OrElse Fact.ClassId <> Previous.ClassId OrElse _
       Fact.SymbolId <> Previous.SymbolId OrElse Fact.ValueKind <> Previous.ValueKind OrElse _
       Fact.ValueText <> Previous.ValueText Then Return -1
    Source = Previous
    Return -1
End Function

Function SemanticExpressionGetStringIntrinsic(ByRef Fact As SemanticExpressionFact, ByRef Intrinsic As SemanticStringIntrinsic) As Integer
    Dim As SemanticStringIntrinsic EmptyIntrinsic
    Intrinsic = EmptyIntrinsic
    If SemanticExpressionHasCapability(Fact, "parsed-string-intrinsics") = 0 Then Return 0
    Dim As String IdentityText = LTrim(Str(Fact.Identity))
    If Schema27Find("K", "expression", IdentityText, "string-intrinsic-kind") = 0 Then Return 0
    Intrinsic.Result = Fact
    Intrinsic.Kind = ExpressionReceiptProperty(IdentityText, "string-intrinsic-kind")
    Intrinsic.ArgumentCount = CInt(ExpressionReceiptNumber(IdentityText, "string-intrinsic-count"))
    Intrinsic.IsAny = (ExpressionReceiptProperty(IdentityText, "string-intrinsic-any") = "1")
    Return -1
End Function

Function SemanticStringIntrinsicArgument(ByRef Intrinsic As SemanticStringIntrinsic, ByVal Ordinal As Integer, _
    ByRef ArgumentFact As SemanticExpressionFact) As Integer
    Dim As SemanticExpressionFact EmptyFact
    ArgumentFact = EmptyFact
    If SemanticExpressionLive(Intrinsic.Result) = 0 OrElse Ordinal < 1 OrElse Ordinal > Intrinsic.ArgumentCount Then Return 0
    Dim As String IdentityText = LTrim(Str(Intrinsic.Result.Identity))
    Return SemanticExpressionRead(ExpressionReceiptNumber(IdentityText, "string-intrinsic-argument-" + LTrim(Str(Ordinal))), ArgumentFact)
End Function

Function SemanticCallArgumentInput(ByVal ArgumentNodeId As LongInt, ByRef ArgumentFact As SemanticExpressionFact) As Integer
    Dim As SemanticExpressionFact EmptyFact
    ArgumentFact = EmptyFact
    If Schema27FactsComplete = 0 OrElse ArgumentNodeId < 1 Then Return 0
    Dim As String IdentityText = LTrim(Str(ArgumentNodeId))
    Dim As LongInt NodeRow = Schema27Find("N", IdentityText)
    If NodeRow = 0 OrElse ExpressionReceiptCapability(Schema27Rows(NodeRow).ModuleOrdinal, "selected-call-argument-inputs") = 0 Then Return 0
    Dim As LongInt PropertyRow = Schema27Find("K", "node", IdentityText, "call-argument-expression")
    If PropertyRow = 0 Then Return 0
    Return SemanticExpressionRead(Schema27Number(PropertyRow, 4), ArgumentFact)
End Function

' -------------------------------------------------------------------------
' Reporting origins, kept separate from editable expansion bytes
' -------------------------------------------------------------------------

Function SemanticExpressionGetOrigin(ByRef Fact As SemanticExpressionFact, ByRef Origin As SemanticExpressionOrigin, _
    ByRef WorkLeft As LongInt, ByVal OperatorSite As Integer = 0) As Integer
    Dim As SemanticExpressionOrigin EmptyOrigin
    Origin = EmptyOrigin
    If SemanticExpressionLive(Fact) = 0 Then Return 0
    Dim As String IdentityText = LTrim(Str(Fact.Identity)), RoleText = IIf(OperatorSite, "operator", "range")
    Dim As LongInt LocationRow = Schema27Find("LOC", "expression", IdentityText, RoleText)
    Dim As LongInt MacroOrigin = Schema27Find("MR", "expression", IdentityText, IIf(OperatorSite, "operator", "start"))
    Dim As LongInt MacroRow
    If OperatorSite = 0 AndAlso MacroOrigin = 0 AndAlso Schema27Number(Fact.RowIndex, 2) = 0 Then
        MacroOrigin = Schema27Find("MR", "expression", IdentityText, "end")
    End If
    ' A physical operator can take a generated operand. The complete E range
    ' is then nonphysical, but that does not erase the operator's own LOC.
    ' #line also clears the legacy E physical flag. Its checked LOC remains
    ' a physical range; a logical filename alone does not make it a macro.
    If MacroOrigin > 0 OrElse (Schema27Number(Fact.RowIndex, 2) = 0 AndAlso _
       Schema27Value(LocationRow, 11) <> "mapped") Then
        If MacroOrigin = 0 Then MacroOrigin = Schema27Find("MR", "expression", IdentityText, "start")
        If MacroOrigin = 0 Then MacroOrigin = Schema27Find("MR", "expression", IdentityText, "end")
        If MacroOrigin = 0 Then Return 0
        MacroRow = Schema27Find("MI", Schema27Value(MacroOrigin, 3))
        Dim As Integer Depth
        Do While MacroRow > 0
            WorkLeft -= 1: Depth += 1
            If WorkLeft < 0 OrElse Depth > SEMANTIC_EXPRESSION_MACRO_DEPTH Then Return 0
            ' #line changes logical coordinates, not the existence of the
            ' written invocation. Its checked LOC is stronger than MI's legacy
            ' physical flag; generated nested invocations still have no LOC.
            Dim As LongInt InvocationLocation = Schema27Find("LOC", "macro-attempt", Schema27Value(MacroRow, 1), "name")
            If Schema27Value(InvocationLocation, 11) = "mapped" Then Exit Do
            MacroRow = Schema27Find("MI", Schema27Value(MacroRow, 2))
        Loop
        If MacroRow = 0 Then Return 0
        LocationRow = Schema27Find("LOC", "macro-attempt", Schema27Value(MacroRow, 1), "name")
        Origin.Generated = -1
    End If
    If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then Return 0
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    If FileRow = 0 OrElse Schema27Number(SourceRow, 4) <> Fact.ModuleOrdinal Then Return 0
    Origin.Epoch = Fact.Epoch
    Origin.ExpressionId = Fact.Identity
    Origin.LocationRow = LocationRow
    Origin.SourceRow = SourceRow
    Origin.FileRow = FileRow
    Origin.MacroRow = MacroRow
    Origin.Path = Schema27Value(FileRow, 2)
    Origin.LineNumber = Schema27Number(LocationRow, 5)
    Origin.ColumnNumber = Schema27Number(LocationRow, 6) + 1
    Origin.EndLineNumber = Schema27Number(LocationRow, 7)
    Origin.EndColumnNumber = Schema27Number(LocationRow, 8) + 1
    ' A generated expression's LOC may be the caller's macro name. It is a
    ' useful reporting anchor, not the bytes of the expanded expression.
    Origin.HasPhysicalRange = (Origin.Generated = 0)
    Origin.StartByte = -1: Origin.EndByte = -1
    If Origin.HasPhysicalRange Then
        Origin.StartByte = Schema27Number(LocationRow, 9)
        Origin.EndByte = Schema27Number(LocationRow, 10)
    End If
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_expression_facts.bi
