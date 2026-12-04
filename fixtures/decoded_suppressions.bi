' Project: fb-linter regression fixtures
' File: decoded_suppressions.bi
' Purpose: Check included constant-test comments through the decoded source view.
' Responsibilities: Positive and suppressed compiler-owned IF tests.
' This file intentionally does NOT infer constant values from variable spelling.
#Ifndef DECODED_SUPPRESSIONS_BI
#Define DECODED_SUPPRESSIONS_BI

Function IncludedConstant() As Integer
    Dim As Integer Value
    If 1 Then Value = 1 ' EXPECT-CONSTANT
    If 1 Then Value = 2 ' EXPECT-CONSTANT-SUPPRESSED; fblint:disable-line FBL-BOOL-007
    Return Value
End Function

#EndIf
' end of decoded_suppressions.bi
