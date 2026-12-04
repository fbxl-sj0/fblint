' Project: fb-linter regression fixtures
' File: nested_conditionals_macro.bas
' Purpose: Recover actual expanded conditional roles without inventing a keyword site.
' Responsibilities: Nested aliases and honest original statement anchors.
' This file intentionally does NOT treat macro spelling as diagnostic evidence.
#Lang "fb"
#Define Choice IIf

Sub NestedAliases(ByVal FirstFlag As Boolean, ByVal SecondFlag As Boolean)
    Dim As Integer Result
    Result = Choice(FirstFlag, Choice(SecondFlag, 2, 3), 4) ' EXPECT-NESTED-ANCHOR
    Result = Choice(FirstFlag, 2, 3) + Choice(SecondFlag, 4, 5)
End Sub

' end of nested_conditionals_macro.bas
