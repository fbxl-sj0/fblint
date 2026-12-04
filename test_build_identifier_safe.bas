'
' Project: fb-linter regression suite
' -----------------------------------
'
' File: test_build_identifier_safe.bas
'
' Purpose:
'
'     Verify that an application release-button identifier next to a linter
'     comment is not classified as a CI/release target mismatch.
'
' This file intentionally does NOT contain build configuration.
'

#Lang "fb"

Dim Shared editor_ReleaseButton As Integer ' FB-LINTER review marker

' end of test_build_identifier_safe.bas
