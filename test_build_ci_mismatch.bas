'
' Project: fb-linter regression suite
' -----------------------------------
'
' File: test_build_ci_mismatch.bas
'
' Purpose:
'
'     Verify that a source line naming different CI lint and release targets
'     remains a build-consistency diagnostic.
'
' This file intentionally does NOT contain a valid build configuration.
'

#Lang "fb"

Dim ci_lint_target As String = "check-release-source-set"

' end of test_build_ci_mismatch.bas
