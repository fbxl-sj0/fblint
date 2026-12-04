' Project: fb-linter whole-binding numeric conversion
' File: fb_linter_binding_cast_inputs.bi
' Purpose: Close a local's source uses against its original explicit casts.
' Responsibilities: Canonical locals, native binding joins and value domains.
' This file intentionally does NOT parse declarations or infer conversions.
#Ifndef FB_LINTER_BINDING_CAST_INPUTS_BI
#Define FB_LINTER_BINDING_CAST_INPUTS_BI
#Include Once "fb_linter_semantic_value_context.bi"
#Include Once "fb_linter_conversion_policy.bi"

Const BINDING_CAST_WORK_LIMIT As LongInt = 64000000
Const BINDING_CAST_SITE_LIMIT As LongInt = 100000

Type BindingCastLocal
    DeclarationLocation As LongInt
    StatementRow As LongInt
    InputRow As LongInt
    TargetRow As LongInt
    InitializerRow As LongInt
    InitializerCount As LongInt
    BindingCount As LongInt
    CastCount As LongInt
    Blocked As Integer
End Type

Type BindingCastReference
    KeyText As String
    SymbolId As LongInt
    NextHash As Long
    Seen As Integer
    CastRow As LongInt
End Type

' This is an opt-in declaration recommendation, not a general type inference
' rule. Closed ordinary scalar locals avoid API, storage, alias and layout
' changes. Opaque procedure bodies cannot supply a complete source-use set.
Private Function BindingCastCandidate(ByVal SymbolId As LongInt) As Integer
    With ContractSymbols(SymbolId)
        If .CanonicalId <> SymbolId OrElse .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "source" OrElse .StorageText <> "local" OrElse .ArrayRank <> 0 OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 OrElse _
           (.DataTypeId And Not 31ll) <> 0 OrElse .SubTypeId <> 0 Then Return 0
        Dim As LongInt Rejected = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If (.Attributes And Rejected) <> 0 Then Return 0
        Select Case .DataTypeId
        Case 2, 3, 5, 6, 8, 9, 11 To 16
            Return -1
        End Select
    End With
    Return 0
End Function

Private Function BindingCastKey(ByVal SymbolId As LongInt, ByVal LocationRow As LongInt) As String
    Return Schema27Key("binding-cast", LTrim(Str(SymbolId)), Schema27Value(LocationRow, 4), _
        Schema27Value(LocationRow, 9) + ":" + Schema27Value(LocationRow, 10))
End Function

Private Function BindingCastLeaf(ByRef Fact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Do While Fact.OperatorRow > 0 AndAlso Schema27Value(Fact.OperatorRow, 2) = "group"
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "binding cast group budget exceeded": Return 0
        Dim As SemanticExpressionFact Child
        If SemanticExpressionRead(Schema27Number(Fact.OperatorRow, 4), Child) = 0 OrElse _
           Child.Identity >= Fact.Identity OrElse Child.ModuleOrdinal <> Fact.ModuleOrdinal OrElse _
           SemanticExpressionSameType(Fact, Child) = 0 Then
            FailureText = "binding cast original grouping is unavailable": Return 0
        End If
        Fact = Child
    Loop
    Return -1
End Function

Private Function BindingCastInitializer(ByRef LocalValue As BindingCastLocal) As Integer
    Dim As SemanticExpressionFact Initializer, InputValue, Target
    If LocalValue.InitializerCount <> 1 OrElse LocalValue.InitializerRow = 0 OrElse _
       SemanticExpressionRead(Schema27Number(LocalValue.InitializerRow, 1), Initializer) = 0 OrElse _
       SemanticExpressionRead(Schema27Number(LocalValue.InputRow, 1), InputValue) = 0 OrElse _
       SemanticExpressionRead(Schema27Number(LocalValue.TargetRow, 1), Target) = 0 Then Return 0
    If Initializer.StatementRow <> LocalValue.StatementRow OrElse _
       Initializer.PointerDepth <> 0 OrElse Initializer.SubtypeId <> 0 Then Return 0
    Dim As ConversionNumericType SourceType, TargetType
    If ConversionExpressionType(InputValue.RowIndex, SourceType) = 0 OrElse _
       ConversionExpressionType(Target.RowIndex, TargetType) = 0 OrElse _
       SourceType.IsBoolean OrElse TargetType.IsBoolean Then Return 0
    If Initializer.ClassId = 16 Then
        ' Both domains must contain the original constant. This excludes a
        ' value rounded or truncated by the old declaration, not just a lossy
        ' final explicit cast. Native float bits preserve the actual value.
        If Initializer.ValueRow = 0 Then Return 0
        Return ConversionValueFits(Initializer.ValueKind, Initializer.ValueText, SourceType) AndAlso _
            ConversionValueFits(Initializer.ValueKind, Initializer.ValueText, TargetType)
    End If
    ' Integer-to-integer conversion is independent of rounding mode. If the
    ' original initializer already has the local's exact type, moving its one
    ' conversion to the initializer preserves the value and evaluates all
    ' initializer effects once. Unknown floating inputs remain outside this
    ' proof because conversion can depend on the floating environment.
    If SourceType.IsFloating OrElse TargetType.IsFloating Then Return 0
    Return SemanticExpressionSameType(Initializer, InputValue)
End Function

#EndIf
' end of fb_linter_binding_cast_inputs.bi
