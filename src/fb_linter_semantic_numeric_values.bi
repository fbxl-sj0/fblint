' Project: fb-linter native numeric queries
' File: fb_linter_semantic_numeric_values.bi
' Purpose: Compare compiler-selected scalar values without host arithmetic.
' Responsibilities: Canonical integral payloads and consistent selection snapshots.
' This file intentionally does NOT evaluate BASIC, parse literals or infer effects.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_NUMERIC_VALUES_BI
#Define FB_LINTER_SEMANTIC_NUMERIC_VALUES_BI
#Include Once "fb_linter_semantic_constant_context.bi"

Function SemanticIntegralValueIs(ByRef Fact As SemanticExpressionFact, ByVal ValueText As String) As Integer
    If SemanticExpressionLive(Fact) = 0 OrElse SemanticExpressionIsInteger(Fact) = 0 OrElse Fact.ClassId <> 16 OrElse Fact.ValueRow = 0 Then Return 0
    Return ((Fact.ValueKind = "signed" OrElse Fact.ValueKind = "unsigned") AndAlso Fact.ValueText = ValueText)
End Function

Function SemanticNumericOperandsCovered(ByRef Operation As SemanticExpressionOperation) As Integer
    ' The producer's numeric snapshots cover primitive scalar inputs only.
    ' An enum or UDT conversion is valid source, but its missing snapshot is
    ' outside that capability, not a broken receipt for a primitive operation.
    Return (SemanticExpressionIsNumeric(Operation.OriginalLeft) AndAlso _
        SemanticExpressionIsNumeric(Operation.OriginalRight))
End Function

Function SemanticNumericBuiltinResult(ByRef Operation As SemanticExpressionOperation) As Integer
    If SemanticExpressionLive(Operation.Result) = 0 OrElse Operation.Family <> "binary" Then Return 0
    Dim As String BindingText = Schema27Value(Operation.Result.RowIndex, 11)
    If BindingText = "builtin" OrElse Operation.Result.ClassId = 16 Then Return -1
    ' On Win32, native LongInt division/remainder becomes an RTL CALL with no
    ' E operator concept. Its attached binary EX still records the builder's
    ' original operation. Primitive original inputs exclude overloaded UDTs;
    ' the caller separately requires all selected-numeric receipts. A source
    ' function call has no such binary EX, regardless of its name or result.
    Return (Operation.Result.ClassId = 9 AndAlso BindingText = "none" AndAlso _
        SemanticNumericOperandsCovered(Operation) AndAlso _
        (Operation.OperatorText = "integer-divide" OrElse Operation.OperatorText = "modulo"))
End Function

Function SemanticIntegralSigned(ByRef Fact As SemanticExpressionFact, ByRef SignedValue As Integer) As Integer
    SignedValue = 0
    If SemanticExpressionIsInteger(Fact) = 0 Then Return 0
    Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(Fact.ModuleOrdinal)), LTrim(Str(Fact.Dtype And 31)))
    If TypeRow = 0 Then Return 0
    SignedValue = (Schema27Number(TypeRow, 6) = 1)
    Return -1
End Function

Function SemanticIntegralMinimum(ByRef Fact As SemanticExpressionFact) As String
    Dim As Integer SignedValue
    If SemanticIntegralSigned(Fact, SignedValue) = 0 OrElse SignedValue = 0 OrElse Fact.HasStorageBytes = 0 Then Return ""
    ' These canonical endpoints describe the target-selected storage, not the
    ' host's Integer. No negation, Abs or width-sized shift can overflow here.
    Select Case Fact.StorageBytes
    Case 1: Return "-128"
    Case 2: Return "-32768"
    Case 4: Return "-2147483648"
    Case 8: Return "-9223372036854775808"
    End Select
    Return ""
End Function

Function SemanticNumericSelectionConsistent(ByRef Original As SemanticExpressionFact, _
    ByRef Selected As SemanticExpressionFact) As Integer
    ' Selection may legitimately convert a constant to a different type.
    ' Without a type change, its two native snapshots must agree exactly.
    If SemanticExpressionLive(Original) = 0 OrElse SemanticExpressionLive(Selected) = 0 Then Return 0
    If SemanticExpressionSameType(Original, Selected) = 0 OrElse Original.ValueRow = 0 Then Return -1
    Return (Selected.ValueRow > 0 AndAlso Original.ValueKind = Selected.ValueKind AndAlso Original.ValueText = Selected.ValueText)
End Function

#EndIf
' end of fb_linter_semantic_numeric_values.bi
