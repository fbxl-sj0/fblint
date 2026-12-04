' Project: fb-linter regression fixtures
' File: test_budget_ignored_expansion.bas
' Purpose: Verify exact formal names from compiler-expanded prototypes.
' Responsibilities: Ignored identifiers and intentionally unnamed fixed slots.
' This file intentionally does NOT invent physical macro declaration ranges.
#Lang "fb"
#Define IGNORED_API Declare Sub IgnoredPrototype(ByVal ignored_1 As Integer, ByVal ignored_2 As Integer, ByVal ignored_3 As Integer, ByVal ignored_4 As Integer, ByVal ignored_5 As Integer, ByVal ignored_6 As Integer, ByVal ignored_7 As Integer, ByVal ignored_8 As Integer)
IGNORED_API
Declare Sub AnonymousPrototype(ByVal As Integer, ByVal As Integer, ByVal As Integer, ByVal As Integer, ByVal As Integer, ByVal As Integer, ByVal As Integer, ByVal As Integer)
' end of test_budget_ignored_expansion.bas
