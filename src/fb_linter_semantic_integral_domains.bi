' Project: fb-linter native integer domain queries
' File: fb_linter_semantic_integral_domains.bi
' Purpose: Attach checked integer domains to accepted compiler snapshots.
' Responsibilities: Target widths, constant payloads and exact coercion images.
' This file intentionally does NOT derive types from source spelling or names.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_INTEGRAL_DOMAINS_BI
#Define FB_LINTER_SEMANTIC_INTEGRAL_DOMAINS_BI
#Include Once "fb_linter_integral_domains.bi"
#Include Once "fb_linter_semantic_numeric_values.bi"

Function SemanticIntegralDomain(ByRef Fact As SemanticExpressionFact, ByRef Domain As IntegralDomain, _
    ByRef FailureText As String, ByVal IncludeConstant As Integer = -1) As Integer
    Dim As IntegralDomain EmptyDomain
    Domain = EmptyDomain
    If SemanticExpressionLive(Fact) = 0 Then FailureText = "integer domain handle is stale": Return 0
    Dim As SemanticExpressionFact NativeFact
    If SemanticExpressionRead(Fact.Identity, NativeFact) = 0 OrElse _
       SemanticExpressionSameType(Fact, NativeFact) = 0 OrElse Fact.ClassId <> NativeFact.ClassId OrElse _
       Fact.SymbolId <> NativeFact.SymbolId OrElse Fact.ValueRow <> NativeFact.ValueRow OrElse _
       Fact.ValueKind <> NativeFact.ValueKind OrElse Fact.ValueText <> NativeFact.ValueText Then
        FailureText = "integer domain handle differs from its native snapshot": Return 0
    End If
    ' Boolean has a separate value contract. Ordered Boolean comparisons are
    ' not FreeBASIC operations; enums, pointers and array descriptors are not
    ' primitive integer values either, even with matching storage widths.
    If SemanticExpressionIsInteger(NativeFact) = 0 OrElse NativeFact.Primitive = "boolean" OrElse _
       NativeFact.ClassId = 25 Then Return -1
    Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(NativeFact.ModuleOrdinal)), LTrim(Str(NativeFact.Dtype And 31)))
    ' Y field 4 is byte size; field 5 is ABI alignment. DOS LongInt occupies
    ' eight bytes but is aligned to four, so alignment is not a width proof.
    If TypeRow = 0 OrElse NativeFact.HasStorageBytes = 0 OrElse _
       Schema27Number(TypeRow, 4) <> NativeFact.StorageBytes Then
        FailureText = "integer domain target storage is unavailable": Return 0
    End If
    Dim As Integer SignedValue
    Select Case NativeFact.StorageBytes
    Case 1, 2, 4, 8
    Case 16
        ' A valid 128-bit type has no representable domain in this query's
        ' 64-bit bound carrier. Preserve the empty/unknown result instead of
        ' failing otherwise usable models or truncating their values.
        If Schema27WideIntegerType(NativeFact.Dtype, NativeFact.ModuleOrdinal) Then Return -1
        FailureText = "integer domain target width is unsupported": Return 0
    Case Else: FailureText = "integer domain target width is unsupported": Return 0
    End Select
    If SemanticIntegralSigned(NativeFact, SignedValue) = 0 OrElse _
       IntegralTypeDomain(CInt(NativeFact.StorageBytes * 8), SignedValue, Domain) = 0 Then
        FailureText = "integer domain target width is unsupported": Return 0
    End If
    If NativeFact.ClassId <> 16 Then Return -1
    Dim As IntegralBound Value
    If NativeFact.ValueRow = 0 OrElse NativeFact.ValueKind <> IIf(SignedValue, "signed", "unsigned") OrElse _
       IntegralBoundParse(NativeFact.ValueText, Value) = 0 OrElse _
       IntegralBoundCompare(Value, Domain.Intervals(0).Lower) < 0 OrElse _
       IntegralBoundCompare(Value, Domain.Intervals(0).Upper) > 0 Then
        Domain = EmptyDomain: FailureText = "integer constant is outside its native target domain": Return 0
    End If
    If IncludeConstant Then Domain.Intervals(0).Lower = Value: Domain.Intervals(0).Upper = Value
    Return -1
End Function

Function SemanticIntegralCoerce(ByRef InputDomain As IntegralDomain, ByRef Selected As SemanticExpressionFact, _
    ByRef OutputDomain As IntegralDomain, ByRef FailureText As String, ByVal CheckConstant As Integer = -1) As Integer
    Dim As IntegralDomain EmptyDomain, SelectedDomain, SourceDomain = InputDomain
    OutputDomain = EmptyDomain
    If SemanticIntegralDomain(Selected, SelectedDomain, FailureText) = 0 Then Return 0
    If SourceDomain.Count = 0 OrElse SelectedDomain.Count = 0 Then Return -1
    If IntegralDomainProject(SourceDomain, SelectedDomain.Bits, SelectedDomain.SignedValue, OutputDomain) = 0 Then
        FailureText = "integer domain conversion is inconsistent": Return 0
    End If
    If CheckConstant AndAlso Selected.ClassId = 16 Then
        If OutputDomain.Count <> 1 OrElse _
           IntegralBoundCompare(OutputDomain.Intervals(0).Lower, OutputDomain.Intervals(0).Upper) <> 0 OrElse _
           IntegralBoundCompare(OutputDomain.Intervals(0).Lower, SelectedDomain.Intervals(0).Lower) <> 0 Then
            OutputDomain = EmptyDomain: FailureText = "integer constant conversion disagrees with its selected value": Return 0
        End If
    End If
    Return -1
End Function

Function SemanticIntegralUngroup(ByRef Fact As SemanticExpressionFact, ByRef Result As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact EmptyFact, Current = Fact
    Result = EmptyFact
    If SemanticExpressionLive(Current) = 0 Then FailureText = "integer group handle is stale": Return 0
    Do While Current.OperatorRow > 0 AndAlso Schema27Value(Current.OperatorRow, 2) = "group"
        If SemanticValueSpendWork(WorkLeft, "integer group budget exceeded", FailureText) = 0 Then Return 0
        Dim As SemanticExpressionFact Child
        If SemanticExpressionRead(Schema27Number(Current.OperatorRow, 4), Child) = 0 OrElse _
           Child.Identity >= Current.Identity OrElse SemanticExpressionSameType(Current, Child) = 0 OrElse _
           SemanticNumericSelectionConsistent(Current, Child) = 0 Then
            FailureText = "integer group disagrees with its original child": Return 0
        End If
        Current = Child
    Loop
    Result = Current
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_integral_domains.bi
