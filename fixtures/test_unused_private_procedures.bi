'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_unused_private_procedures.bi
'
' Purpose:
'
'     Verify that included-source references keep private procedures alive.
'
' Responsibilities:
'
'     - reference a private procedure declared by the parent module
'
' This file intentionally does NOT contain:
'
'     - production application behavior
'     - an independently usable program entry point
'
Sub CallIncludedProcedure()
    ReferencedFromInclude()
End Sub

' end of test_unused_private_procedures.bi
