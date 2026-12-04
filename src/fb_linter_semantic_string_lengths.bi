' Project: fb-linter native string cardinality queries
' File: fb_linter_semantic_string_lengths.bi
' Purpose: Separate empty and nonempty content-length domains from storage sizes.
' Responsibilities: Native LEN inputs, target widths and checked cast images.
' This file intentionally does NOT infer custom length contracts or edit source.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_STRING_LENGTHS_BI
#Define FB_LINTER_SEMANTIC_STRING_LENGTHS_BI
#Include Once "fb_linter_semantic_integral_domains.bi"
#Include Once "fb_linter_semantic_value_context.bi"

' Keep traversal iterative and bounded even for externally supplied models.
' The caller's work budget also covers every original group/cast edge.
Const SEMANTIC_STRING_LENGTH_DEPTH As Integer = 128

Function SemanticStringLengthDomains(ByRef Original As SemanticExpressionFact, _
    ByRef EmptyDomain As IntegralDomain, ByRef NonemptyDomain As IntegralDomain, _
    ByRef LengthFact As SemanticExpressionFact, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As IntegralDomain NoDomain, CurrentDomain
    Dim As SemanticExpressionFact NoFact, Current = Original
    EmptyDomain = NoDomain: NonemptyDomain = NoDomain: LengthFact = NoFact
    If SemanticExpressionLive(Current) = 0 Then FailureText = "string length handle is stale": Return 0
    Dim As SemanticExpressionFact Wrappers(0 To SEMANTIC_STRING_LENGTH_DEPTH - 1)
    Dim As Integer WrapperCount = 0
    Do
        If SemanticValueSpendWork(WorkLeft, "string length query budget exceeded", FailureText) = 0 Then Return 0
        If SemanticIntegralDomain(Current, CurrentDomain, FailureText) = 0 Then Return 0
        If CurrentDomain.Count = 0 Then Return -1
        If Schema27Find("K", "expression", LTrim(Str(Current.Identity)), "size-query-kind") > 0 Then Exit Do
        Dim As SemanticExpressionFact QuerySource
        If SemanticExpressionSizeQuerySource(Current, QuerySource) = 0 Then
            FailureText = "string length size-query source is unavailable": Return 0
        End If
        If QuerySource.Identity > 0 Then Current = QuerySource: Exit Do
        If Current.OperatorRow = 0 Then Return -1
        Dim As String Family = Schema27Value(Current.OperatorRow, 2)
        If Family <> "group" AndAlso Family <> "cast" Then Return -1
        If Family = "cast" AndAlso Schema27Value(Current.OperatorRow, 3) <> "cast" Then Return -1
        Dim As SemanticExpressionFact Child
        If SemanticExpressionRead(Schema27Number(Current.OperatorRow, 4), Child) = 0 OrElse _
           Child.Identity >= Current.Identity OrElse Child.ModuleOrdinal <> Current.ModuleOrdinal Then
            FailureText = "string length wrapper lacks its original child": Return 0
        End If
        Dim As IntegralDomain ChildDomain, Converted
        If SemanticIntegralDomain(Child, ChildDomain, FailureText) = 0 Then Return 0
        If ChildDomain.Count = 0 Then Return -1
        If Family = "group" AndAlso (SemanticExpressionSameType(Current, Child) = 0 OrElse _
           SemanticNumericSelectionConsistent(Current, Child) = 0) Then
            FailureText = "string length group disagrees with its child": Return 0
        End If
        If SemanticIntegralCoerce(ChildDomain, Current, Converted, FailureText) = 0 Then Return 0
        If WrapperCount >= SEMANTIC_STRING_LENGTH_DEPTH Then
            FailureText = "string length wrapper depth exceeded": Return 0
        End If
        Wrappers(WrapperCount) = Current: WrapperCount += 1: Current = Child
    Loop
    Dim As SemanticSizeQuery Query
    If SemanticExpressionGetSizeQuery(Current, Query) = 0 Then
        FailureText = "string length requires complete size-query inputs": Return 0
    End If
    If Query.Kind <> "len" OrElse Query.InputKind <> "expression" Then Return -1
    If Query.HasOperand = 0 OrElse Query.Operand.ModuleOrdinal <> Current.ModuleOrdinal OrElse _
       Query.Operand.Identity >= Current.Identity OrElse Query.Operand.Dtype <> Query.InputDtype OrElse _
       Query.Operand.SubtypeId <> Query.InputSubtype Then
        FailureText = "string length input disagrees with its native type": Return 0
    End If
    If Query.Operand.PointerDepth <> 0 OrElse Query.Operand.ClassId = 25 Then Return -1
    Select Case Query.Operand.Primitive
    Case "string", "zstring", "wstring"
    Case Else: Return -1
    End Select
    ' Fixed strings, raw pointers, type arguments and unindexed arrays use
    ' storage sizes. UDT LEN operators have no built-in nonnegative contract.
    ' Z/W literals can fold to lexical length even with an embedded NUL. Keep
    ' that constant identity so clients cannot suggest CString emptiness there.
    If Current.ClassId <> 9 AndAlso Current.ClassId <> 16 Then
        FailureText = "string length has an unsupported native result": Return 0
    End If
    Dim As IntegralDomain TypeDomain
    If SemanticIntegralDomain(Current, TypeDomain, FailureText, 0) = 0 Then Return 0
    If TypeDomain.Count <> 1 OrElse TypeDomain.SignedValue = 0 Then
        FailureText = "string length lacks its signed target length domain": Return 0
    End If
    If Current.ClassId = 16 AndAlso CurrentDomain.Intervals(0).Lower.Negative Then
        FailureText = "built-in string length is negative": Return 0
    End If
    Dim As IntegralBound ZeroValue, OneValue
    OneValue.Magnitude = 1
    EmptyDomain = TypeDomain: EmptyDomain.Intervals(0).Lower = ZeroValue: EmptyDomain.Intervals(0).Upper = ZeroValue
    NonemptyDomain = TypeDomain: NonemptyDomain.Intervals(0).Lower = OneValue
    LengthFact = Current
    For Slot As Integer = WrapperCount - 1 To 0 Step -1
        If SemanticValueSpendWork(WorkLeft, "string length conversion budget exceeded", FailureText) = 0 Then Return 0
        Dim As IntegralDomain EmptyImage, NonemptyImage
        ' These are counterfactual partitions, not this particular literal's
        ' constant value. Actual constants were checked on the original chain.
        If SemanticIntegralCoerce(EmptyDomain, Wrappers(Slot), EmptyImage, FailureText, 0) = 0 OrElse _
           SemanticIntegralCoerce(NonemptyDomain, Wrappers(Slot), NonemptyImage, FailureText, 0) = 0 Then Return 0
        EmptyDomain = EmptyImage: NonemptyDomain = NonemptyImage
    Next Slot
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_string_lengths.bi
