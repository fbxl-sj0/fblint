' Project: fb-linter original literal regressions
' File: initializer-quiet.bas
' Purpose: Keep written literal boundaries distinct from folded values.
' Responsibilities: Exact native sites and intentional quiet controls.
' This file intentionally does NOT execute observed code.
#lang "fb"

Sub Observe()
 Dim labels(0 To 1) As String = {("left" "right"), "one" & "two"}
 Dim text As String = "outside" "array"
End Sub

' end of initializer-quiet.bas
