' Project: fb-linter comment policy tests
' File: test_empty_comment_macro_arguments.bas
' Purpose: Keep physical macro-argument comments visible to the native reader.
' Responsibilities: Function-like macro syntax and a trailing line comment.
' This file intentionally does NOT implement macro expansion independently.
#Lang "fb"
#Define Echo(x) x
Dim As Integer Value
Value = Echo(1) '
' end of test_empty_comment_macro_arguments.bas
