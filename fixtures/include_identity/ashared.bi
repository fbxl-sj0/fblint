' Project: fb-linter regression fixtures
' File: ashared.bi
' Purpose: Distinguish an escaped legacy filename from a raw filename.
' Responsibilities: One guarded constant in a different physical header.
' This file intentionally does NOT alias a/shared.bi.
#Pragma Once
Const IncludeEscapedValue As Integer = 31
' end of ashared.bi
