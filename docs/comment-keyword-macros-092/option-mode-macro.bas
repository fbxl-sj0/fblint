' Project: fb-linter comment lexer probe
' File: option-mode-macro.bas
' Purpose: Observe compiler-accepted keyword macros.
' Responsibilities: One native lexical counterexample.
' This file intentionally does NOT implement linter policy.
#lang "fblite"
#define EXPLICIT NoKeyword
Option Explicit REM
Dim Rem As Integer
Print Rem
' end of option-mode-macro.bas
