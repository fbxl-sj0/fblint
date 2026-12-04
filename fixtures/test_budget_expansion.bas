' Project: fb-linter regression fixtures
' File: test_budget_expansion.bas
' Purpose: Verify compiler-owned declarations without physical name bindings.
' Responsibilities: Expanded prototypes and real procedure body slots.
' This file intentionally does NOT make unknown prototype names look proven.
#lang "fb"
#define EXPANDED_API Declare Sub ExpandedPrototype(ByVal a As Integer, ByVal b As Integer, ByVal c As Integer, ByVal d As Integer, ByVal e As Integer, ByVal f As Integer, ByVal g As Integer, ByVal h As Integer)
EXPANDED_API
#macro BODY_API()
    Sub ExpandedBody(ByVal a As Integer, ByVal b As Integer, ByVal c As Integer, ByVal d As Integer, ByVal e As Integer, ByVal f As Integer, ByVal g As Integer, ByVal h As Integer)
    End Sub
#endmacro
BODY_API()
' end of test_budget_expansion.bas
