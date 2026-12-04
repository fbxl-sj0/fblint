' Project: fb-linter configured type policy
' File: test_primitive_qb.bas
' Purpose: Check native QB extension-keyword origins and primitive selections.
' Responsibilities: Compiler-owned prefixed BOOLEAN and LONGINT spellings.
' This file intentionally does NOT translate or modernize the legacy dialect.
#lang "qb"
Dim boolean_value As __Boolean ' TYPE: __Boolean,1
Dim wide_value As __LongInt ' TYPE: __LongInt,1
' end of test_primitive_qb.bas
