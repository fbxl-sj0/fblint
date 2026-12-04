' Project: fb-linter native random policy fixtures
' File: test_native_random_included.bas
' Purpose: Supply the root and declarations for included policy sites.
' Responsibilities: Bind the include body to the actual C rand prototype.
' This file intentionally does NOT contain the finding sites.
#Lang "fb"
#Include Once "test_native_random_headers.bi"
Dim As Long SampleValue
#Include Once "test_native_random_body.bi"
' end of test_native_random_included.bas
