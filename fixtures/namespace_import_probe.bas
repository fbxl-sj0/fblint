' Project: fb-linter regression tests
' File: namespace_import_probe.bas
' Purpose: Exercise explicit native namespace imports in all supported scopes.
' Responsibilities: Module, namespace, procedure, qualified and comma-list imports.
' This file intentionally does NOT require qualified uses to import a namespace.
#lang "fb"

Namespace AlphaScope
    Dim As Integer FirstValue
End Namespace
Namespace BetaScope.InnerScope
    Dim As Integer SecondValue
End Namespace

Using AlphaScope
Using AlphaScope, BetaScope.InnerScope

Namespace ClientScope
    Using AlphaScope
End Namespace

Sub LocalClient()
    Using BetaScope.InnerScope
    Dim As Integer LocalValue = SecondValue
End Sub

Dim As Integer QualifiedValue = AlphaScope.FirstValue

' end of namespace_import_probe.bas
