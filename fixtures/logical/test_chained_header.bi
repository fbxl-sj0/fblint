' Project: fb-linter included comparison fixtures
' File: test_chained_header.bi
' Purpose: Cover header sites and their own suppression scope.
' Responsibilities: Continued comparisons and included-header controls.
' This file intentionally does NOT run these expressions.

Sub HeaderChains(ByVal Lower As Integer, ByVal Value As Integer, ByVal Upper As Integer)
    Print Lower < _
        Value < Upper ' EXPECT: FBL-BOOL-013
    Print Lower < Value < Upper ' FB-LINTER: DISABLE-LINE FBL-BOOL-013
End Sub

' end of test_chained_header.bi
