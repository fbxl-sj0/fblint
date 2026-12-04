' Project: fb-linter configured type policy
' File: test_primitive_identity.bas
' Purpose: Define source keyword-family policy without storage-type guessing.
' Responsibilities: Explicit widths, aliases and intrinsic conversions stay distinct.
' This file intentionally does NOT forbid every value with LONG storage.
#lang "fb"
Dim explicit_value As Long ' TYPE: Long,1
Dim sized_integer As Integer<32>
Type LongAlias As Long ' TYPE: Long,2
Dim alias_value As LongAlias
Var converted_value = CLng(2)
' end of test_primitive_identity.bas
