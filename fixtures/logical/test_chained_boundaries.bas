' Project: fb-linter comparison boundary fixtures
' File: test_chained_boundaries.bas
' Purpose: Check compiler folding and nonphysical-expression vetoes.
' Responsibilities: Constants, macros, inactive text and included code.
' This file intentionally does NOT infer runtime values from declarations.

#Include Once "test_chained_header.bi"
#Define ComparisonOperand(Value) Value

Sub CheckBoundaries(ByVal Lower As Integer, ByVal Value As Integer, ByVal Upper As Integer)
    Print 1 < 2 < 3 ' EXPECT: FBL-BOOL-013
    Print 1 = 2 = 3 ' EXPECT: FBL-BOOL-013
    Print ComparisonOperand(Lower) < Value < Upper
    Print Lower < Value < Upper ' FB-LINTER: DISABLE-LINE FBL-BOOL-013
    #If 0
        Print Lower < Value < Upper
    #EndIf
End Sub

' end of test_chained_boundaries.bas
