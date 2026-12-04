' Project: fb-linter namespace parser probe
' File: nested-name-macro.bas
' Purpose: Observe native namespace and declaration ownership.
' Responsibilities: One complete parser control.
' This file intentionally does NOT implement linter policy.
#lang "fb"
#define NamePiece NamedScope
#macro OpenScope?()
Namespace NamePiece
#endmacro
OpenScope()
End Namespace
' end of nested-name-macro.bas
