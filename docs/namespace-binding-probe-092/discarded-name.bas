' Project: fb-linter namespace parser probe
' File: discarded-name.bas
' Purpose: Observe native namespace and declaration ownership.
' Responsibilities: One complete parser control.
' This file intentionally does NOT implement linter policy.
#lang "fb"
#define IgnoreName(x)
Namespace IgnoreName(NotANamespace)
End Namespace
' end of discarded-name.bas
