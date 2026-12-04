' Project: fb-linter comment lexer probe
' File: generated-mode-macro.bas
' Purpose: Observe compiler-accepted keyword macros.
' Responsibilities: One native lexical counterexample.
' This file intentionally does NOT implement linter policy.
#lang "fblite"
#macro MakeMode(which)
#define EXPLICIT which
#endmacro
MakeMode(NoKeyword)
Option Explicit REM
Dim Rem As Integer
Print Rem
' end of generated-mode-macro.bas
