' Project: fb-linter regression fixtures
' File: single_relative.bas
' Purpose: Reject the former parent-relative-path-only diagnostics.
' Responsibilities: One valid include and observed constant output.
' This file intentionally does NOT include the same identity twice.
#Lang "fb"
#Include "../include_identity/leaf.bi"
Print IncludeIdentityValue
' end of single_relative.bas
