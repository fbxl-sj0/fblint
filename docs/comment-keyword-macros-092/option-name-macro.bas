' Project: fb-linter comment lexer probe
' File: option-name-macro.bas
' Purpose: Observe compiler-accepted keyword macros.
' Responsibilities: One native lexical counterexample.
' This file intentionally does NOT implement linter policy.
#lang "fblite"
#define Removal NoKeyword
Option Removal REM
Dim Rem As Integer
Print Rem
' end of option-name-macro.bas
