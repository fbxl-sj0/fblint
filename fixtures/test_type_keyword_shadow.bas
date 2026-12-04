' Project: fb-linter configured type policy
' File: test_type_keyword_shadow.bas
' Purpose: Preserve a declared type identity after its keyword is disabled.
' Responsibilities: Distinguish a real alias from the primitive DOUBLE policy.
' This file intentionally does NOT infer a primitive use from an alias value.
#lang "deprecated"
Option NoKeyword Double
Type Double As Long
Dim alias_value As Double ' TYPE: Double,1
' end of test_type_keyword_shadow.bas
