' Project: fb-linter comparison fixtures
' File: comparison_policies.bi
' Purpose: Prove that included comparisons keep their original reporting sites.
' Responsibilities: All three policies and included macro recovery.
' This file intentionally does NOT depend on fixture variable spellings.
#Ifndef FBLINT_COMPARISON_POLICIES_BI
#Define FBLINT_COMPARISON_POLICIES_BI
#Macro IncludedZero(Operand)
    ((Operand) = 0)
#EndMacro
Sub IncludedComparisons(ByVal Value As Integer, ByVal Enabled As Boolean)
    Dim As Integer Result
    Result = 3 < Value ' EXPECT: 028
    Result = Value <> 0 ' EXPECT: 029
    Result = Enabled = False ' EXPECT: 014
    Result = IncludedZero(Value) ' EXPECT: 029; ANCHOR: IncludedZero
End Sub
#EndIf
' end of comparison_policies.bi
