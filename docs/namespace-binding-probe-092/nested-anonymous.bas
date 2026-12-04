' Project: fb-linter namespace parser probe
' File: nested-anonymous.bas
' Purpose: Observe native namespace and declaration ownership.
' Responsibilities: One complete parser control.
' This file intentionally does NOT implement linter policy.
#lang "fb"
Namespace OuterScope
Namespace
End Namespace
End Namespace
' end of nested-anonymous.bas
