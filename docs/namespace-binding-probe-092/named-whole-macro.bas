' Project: fb-linter namespace parser probe
' File: named-whole-macro.bas
' Purpose: Observe native namespace and declaration ownership.
' Responsibilities: One complete parser control.
' This file intentionally does NOT implement linter policy.
#lang "fb"
#macro OpenScope?()
Namespace NamedScope
#endmacro
OpenScope()
End Namespace
' end of named-whole-macro.bas
