' Project: fb-linter regression fixtures
' File: nested_conditionals.bas
' Purpose: Compile root and included nested conditionals under the modern dialect.
' Responsibilities: Expression ownership, coordinates and line suppressions.
' This file intentionally does NOT call fixture procedures or rewrite source.
#Lang "fb"
#Include "nested_conditionals.bi"

Dim As Boolean RootFlag = True
Dim As Integer RootResult = IIf(RootFlag, IIf(RootFlag, 2, 3), 4) ' EXPECT-NESTED: 2
RootResult = IIf(RootFlag, IIf(RootFlag, 2, 3), 4) ' EXPECT-NESTED-SUPPRESSED: 2; fblint:disable-line FBL-STYLE-010
If RootResult <> 2 Then End 1

' end of nested_conditionals.bas
