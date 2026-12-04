' Project: fb-linter empty conditional qualification
' File: test_empty_if_macro.bas
' Purpose: Isolate source macro ancestry from unrelated conditionals.
' Responsibilities: One native empty generated body and an original invocation.
' This file intentionally does NOT execute the condition.
#lang "fb"
#Macro EmptyMacro(x)
    If x Then
    End If
#EndMacro
' EMPTY: EmptyMacro
EmptyMacro(1)
' end of test_empty_if_macro.bas
