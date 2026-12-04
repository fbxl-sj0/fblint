' Project: fb-linter procedure declaration regression
' File: test_procedure_types.bi
' Purpose: Exercise included definition ownership and suppressions.
' Responsibilities: An actual included header and a narrowly suppressed header.
' This file intentionally does NOT contain an application entry point.
#Ifndef FB_LINTER_TEST_PROCEDURE_TYPES_BI
#Define FB_LINTER_TEST_PROCEDURE_TYPES_BI
Sub IncludedHeader() ' EXPECT: FBL-DECL-019@Sub
End Sub
' fblint: disable-next-line FBL-DECL-019
Sub IncludedSuppressed()
End Sub
#EndIf
' end of test_procedure_types.bi
