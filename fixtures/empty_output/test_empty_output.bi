' Project: fb-linter native empty-output fixtures
' File: test_empty_output.bi
' Purpose: Exercise an included output body and its physical review site.
' Responsibilities: Empty literal output inside an included procedure.
' This file intentionally does NOT execute the procedure or own test policy.
#Ifndef TEST_EMPTY_OUTPUT_BI
#Define TEST_EMPTY_OUTPUT_BI

Sub included_empty_output()
    Print ("") ' EXPECT-EMPTY:Print
End Sub

#EndIf
' end of test_empty_output.bi
