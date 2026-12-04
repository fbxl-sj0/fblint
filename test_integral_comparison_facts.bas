' Project: fb-linter integer domain tests
' File: test_integral_comparison_facts.bas
' Purpose: Check the domain kernel and query real compiler comparisons.
' Responsibilities: Exhaustive byte images, target matrices and API guards.
' This file intentionally does NOT manufacture valid compiler models.
#lang "fb"
Const FBLINT_MAX_SEMANTIC_SYMBOL_TYPES As LongInt = FBLINT_TEST_SYMBOL_LIMIT
Const FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS As LongInt = FBLINT_TEST_PARAMETER_LIMIT
Const FBLINT_SEMANTIC_MAX_INTEGER As LongInt = FBLINT_TEST_INTEGER_LIMIT
Const FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM As LongInt = FBLINT_TEST_PARAM_CLASS
Const DECIMAL_RADIX As Integer = 10
#include "src/fb_linter_semantic_wire.bi"
#include "src/fb_linter_semantic_schema20.bi"
#include "src/fb_linter_semantic_schema27.bi"
#include "src/fb_linter_integral_comparison_facts.bi"

Sub RequireCheck(ByVal Passed As Integer, ByVal LabelText As String, ByRef Checks As LongInt)
    If Passed = 0 Then Print "FAILED: "; LabelText: End 2
    Checks += 1
End Sub

Function SmallBound(ByVal Value As Integer) As IntegralBound
    Dim As IntegralBound Result
    If Value < 0 Then Result.Negative = -1: Result.Magnitude = CULngInt(-Value) Else Result.Magnitude = CULngInt(Value)
    Return Result
End Function

Function DomainContains(ByRef Domain As IntegralDomain, ByRef Value As IntegralBound) As Integer
    For Slot As Integer = 0 To Domain.Count - 1
        If IntegralBoundCompare(Value, Domain.Intervals(Slot).Lower) >= 0 AndAlso _
           IntegralBoundCompare(Value, Domain.Intervals(Slot).Upper) <= 0 Then Return -1
    Next Slot
    Return 0
End Function

Dim As LongInt Checks
If Command(1) = "matrix" Then
    Dim As Integer Widths(0 To 3) = {8, 16, 32, 64}
    For SourceWidth As Integer = 0 To 3
        For SourceSign As Integer = 0 To 1
            For TargetWidth As Integer = 0 To 3
                For TargetSign As Integer = 0 To 1
                    Dim As IntegralDomain SourceDomain, Converted
                    RequireCheck IntegralTypeDomain(Widths(SourceWidth), -SourceSign, SourceDomain), "source type", Checks
                    RequireCheck IntegralDomainProject(SourceDomain, Widths(TargetWidth), -TargetSign, Converted), "full type image", Checks
                    RequireCheck (Converted.Exact AndAlso IntegralDomainValid(Converted)), "exact full type image", Checks
                    Print Widths(SourceWidth); Chr(9); SourceSign; Chr(9); Widths(TargetWidth); Chr(9); TargetSign; Chr(9); Converted.Count;
                    For Slot As Integer = 0 To Converted.Count - 1
                        Print Chr(9); IntegralBoundText(Converted.Intervals(Slot).Lower); Chr(9); IntegralBoundText(Converted.Intervals(Slot).Upper);
                    Next Slot
                    Print
                Next TargetSign
            Next TargetWidth
        Next SourceSign
    Next SourceWidth
    End 0
End If

If Command(1) = "kernel" Then
    Dim As String Good(0 To 5) = {"0", "1", "-1", "-9223372036854775808", "9223372036854775807", "18446744073709551615"}
    Dim As String Bad(0 To 10) = {"", "-0", "+0", "01", "-01", " 1", "1 ", "1.0", "1x", "18446744073709551616", "999999999999999999999"}
    For Slot As Integer = 0 To UBound(Good)
        Dim As IntegralBound Value
        RequireCheck (IntegralBoundParse(Good(Slot), Value) AndAlso IntegralBoundText(Value) = Good(Slot)), "canonical roundtrip", Checks
    Next Slot
    For Slot As Integer = 0 To UBound(Bad)
        Dim As IntegralBound Value
        Value.Negative = -1: Value.Magnitude = 127
        RequireCheck (IntegralBoundParse(Bad(Slot), Value) = 0 AndAlso Value.Negative = 0 AndAlso Value.Magnitude = 0), "rejected payload clears output", Checks
    Next Slot
    ' This oracle enumerates values using ordinary small signed arithmetic.
    ' It does not reuse the production residue, interval or merge helpers.
    For SourceSign As Integer = 0 To 1
        Dim As Integer FirstValue = IIf(SourceSign, -128, 0)
        Dim As Integer LastValue = IIf(SourceSign, 127, 255)
        For TargetSign As Integer = 0 To 1
            For LowerValue As Integer = FirstValue To LastValue
                For UpperValue As Integer = LowerValue To LastValue
                    Dim As IntegralDomain SourceDomain, Converted
                    RequireCheck IntegralTypeDomain(8, -SourceSign, SourceDomain), "byte source", Checks
                    SourceDomain.Intervals(0).Lower = SmallBound(LowerValue)
                    SourceDomain.Intervals(0).Upper = SmallBound(UpperValue)
                    RequireCheck (IntegralDomainProject(SourceDomain, 8, -TargetSign, Converted) AndAlso Converted.Exact), "byte projection", Checks
                    Dim As UByte Expected(0 To 255)
                    For OriginalValue As Integer = LowerValue To UpperValue
                        Dim As Integer Residue = OriginalValue
                        If Residue < 0 Then Residue += 256
                        Expected(Residue) = 1
                    Next OriginalValue
                    For Residue As Integer = 0 To 255
                        Dim As Integer TargetValue = Residue
                        If TargetSign AndAlso Residue >= 128 Then TargetValue -= 256
                        Dim As IntegralBound Value = SmallBound(TargetValue)
                        RequireCheck (DomainContains(Converted, Value) = (Expected(Residue) <> 0)), "exhaustive byte image", Checks
                    Next Residue
                Next UpperValue
            Next LowerValue
        Next TargetSign
    Next SourceSign
    Dim As IntegralDomain InputDomain, Converted
    RequireCheck IntegralTypeDomain(8, -1, InputDomain), "signed byte domain", Checks
    RequireCheck (IntegralDomainProject(InputDomain, 64, 0, Converted) AndAlso Converted.Count = 2), "unsigned widening preserves gap", Checks
    RequireCheck (IntegralBoundText(Converted.Intervals(0).Upper) = "127" AndAlso _
        IntegralBoundText(Converted.Intervals(1).Lower) = "18446744073709551488"), "unsigned gap endpoints", Checks
    Dim As IntegralDomain ConstantDomain
    RequireCheck IntegralTypeDomain(64, 0, ConstantDomain), "unsigned constant type", Checks
    RequireCheck IntegralBoundParse("300", ConstantDomain.Intervals(0).Lower), "unsigned constant", Checks
    ConstantDomain.Intervals(0).Upper = ConstantDomain.Intervals(0).Lower
    Dim As Integer Known, Truth
    RequireCheck (IntegralDomainRelation(Converted, ConstantDomain, "equal", Known, Truth) AndAlso Known AndAlso Truth = 0), "gap equality false", Checks
    RequireCheck (IntegralDomainRelation(Converted, ConstantDomain, "not-equal", Known, Truth) AndAlso Known AndAlso Truth), "gap inequality true", Checks
    RequireCheck (IntegralDomainRelation(Converted, ConstantDomain, "greater-than", Known, Truth) AndAlso Known = 0 AndAlso Truth = 0), "gap ordering unknown", Checks
    RequireCheck (IntegralDomainRelation(Converted, ConstantDomain, "add", Known, Truth) = 0 AndAlso Known = 0 AndAlso Truth = 0), "invalid relation clears output", Checks
    RequireCheck (IntegralDomainProject(Converted, 8, -1, Converted) AndAlso Converted.Count = 1 AndAlso _
        IntegralBoundText(Converted.Intervals(0).Lower) = "-128" AndAlso _
        IntegralBoundText(Converted.Intervals(0).Upper) = "127"), "alias-safe narrowing", Checks
    Dim As IntegralDomain BadDomain = Converted
    BadDomain.Count = 3
    RequireCheck (IntegralDomainProject(BadDomain, 64, -1, Converted) = 0 AndAlso Converted.Count = 0), "bad domain clears output", Checks
    Print "INTEGRAL_KERNEL=passed; checks="; Checks
    End 0
End If

Dim As String ModelPath = Command(1), FailureText, LatestTypes()
Dim As LongInt CanonicalIds(), WorkLeft = 1000000
If FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds()) = 0 Then
    Print "FAILED model: "; Schema27Failure: End 1
End If
Dim As LongInt RowIndex = Schema27First("EX")
Dim As ULongInt NativeEpoch = Schema27Epoch
If Command(2) = "guards" Then
    Dim As Integer RuleKind, MessageKind
    Dim As SemanticExpressionFact ParentFact
    Do While RowIndex > 0
        RequireCheck IntegralComparisonEligible(RowIndex, NativeEpoch, 3, RuleKind, MessageKind, ParentFact, WorkLeft, FailureText), "native comparison query", Checks
        If RuleKind Then Exit Do
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RequireCheck (RowIndex > 0), "positive native comparison", Checks
    Dim As LongInt GoodRow = RowIndex
    Dim As LongInt BadBudgets(0 To 2) = {0, -1, &h8000000000000000ll}
    For Slot As Integer = 0 To 2
        WorkLeft = BadBudgets(Slot)
        RequireCheck (IntegralComparisonEligible(RowIndex, NativeEpoch, 3, RuleKind, MessageKind, ParentFact, WorkLeft, FailureText) = 0 AndAlso _
            RuleKind = 0 AndAlso MessageKind = 0 AndAlso WorkLeft = BadBudgets(Slot)), "query budget guard", Checks
    Next Slot
    WorkLeft = 1000000
    RequireCheck (IntegralComparisonEligible(0, NativeEpoch, 3, RuleKind, MessageKind, ParentFact, WorkLeft, FailureText) = 0), "invalid row guard", Checks
    RequireCheck (IntegralComparisonEligible(Schema27First("M"), NativeEpoch, 3, RuleKind, MessageKind, ParentFact, WorkLeft, FailureText) = 0), "wrong row family", Checks
    RequireCheck (IntegralComparisonEligible(RowIndex, NativeEpoch + 1, 3, RuleKind, MessageKind, ParentFact, WorkLeft, FailureText) = 0), "stale epoch", Checks
    RequireCheck (IntegralComparisonEligible(RowIndex, NativeEpoch, 0, RuleKind, MessageKind, ParentFact, WorkLeft, FailureText) = 0), "invalid query mode", Checks
    RequireCheck IntegralComparisonEligible(GoodRow, NativeEpoch, 3, RuleKind, MessageKind, ParentFact, WorkLeft, FailureText), "fresh native comparison", Checks
    Dim As SemanticExpressionOperation Operation
    RequireCheck SemanticExpressionGetOperation(ParentFact, Operation), "original native operation", Checks
    Dim As SemanticExpressionFact Changed = Operation.OriginalLeft
    Dim As IntegralDomain Domain
    Changed.StorageBytes += 1
    RequireCheck (SemanticIntegralDomain(Changed, Domain, FailureText) = 0 AndAlso Domain.Count = 0), "changed width handle", Checks
    Changed = Operation.OriginalLeft: Changed.ClassId += 1
    RequireCheck (SemanticIntegralDomain(Changed, Domain, FailureText) = 0 AndAlso Domain.Count = 0), "changed class handle", Checks
    Changed = Operation.OriginalLeft: Changed.SymbolId += 1
    RequireCheck (SemanticIntegralDomain(Changed, Domain, FailureText) = 0 AndAlso Domain.Count = 0), "changed symbol handle", Checks
    Changed = Operation.OriginalLeft: Changed.ValueText = "0"
    RequireCheck (SemanticIntegralDomain(Changed, Domain, FailureText) = 0 AndAlso Domain.Count = 0), "changed value handle", Checks
    ResetSchema27Facts
    RequireCheck (IntegralComparisonEligible(GoodRow, NativeEpoch, 3, RuleKind, MessageKind, ParentFact, WorkLeft, FailureText) = 0 AndAlso _
        RuleKind = 0 AndAlso MessageKind = 0), "reset invalidation", Checks
    Print "INTEGRAL_GUARDS=passed; checks="; Checks
    End 0
End If
Do While RowIndex > 0
    Dim As Integer RuleKind, MessageKind
    Dim As SemanticExpressionFact ParentFact
    If IntegralComparisonEligible(RowIndex, NativeEpoch, 3, RuleKind, MessageKind, ParentFact, WorkLeft, FailureText) = 0 Then
        Print "FAILED policy: "; FailureText: End 1
    End If
    If RuleKind Then
        Dim As SemanticExpressionOrigin Origin
        If SemanticExpressionGetOrigin(ParentFact, Origin, WorkLeft, -1) = 0 Then Print "FAILED origin": End 1
        Print Origin.LineNumber; Chr(9); Origin.ColumnNumber; Chr(9); RuleKind; Chr(9); MessageKind
    End If
    RowIndex = Schema27Rows(RowIndex).NextTag
Loop
' end of test_integral_comparison_facts.bas
