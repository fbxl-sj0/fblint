' Project: fb-linter regression fixtures
' File: wrapper.bas
' Purpose: Verify included-source identity and multi-root deduplication.
' Responsibilities: Compile the duplicate fixture through another root.
' This file intentionally does NOT change the included preprocessing policy.
#Lang "fb"
#Include Once "duplicates.bas"
' end of wrapper.bas
