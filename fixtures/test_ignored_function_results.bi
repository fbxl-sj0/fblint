' Project: FBLint regression fixtures
' -----------------------------------
'
' File: test_ignored_function_results.bi
'
' Purpose:
'
'     Verify that included-source function references suppress root-only
'     discarded-result findings.
'
' Responsibilities:
'
'     - call a root-module function from included source
'
' This file intentionally does NOT contain:
'
'     - a declaration of the referenced function
'     - independent project or translation-unit analysis

Private Sub CallIncludedResult()
    IncludedResult()
End Sub

' end of test_ignored_function_results.bi
