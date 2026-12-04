' Project: fb-linter original literal regressions
' File: initializer-conditional.bas
' Purpose: Keep written literal boundaries distinct from folded values.
' Responsibilities: Exact native sites and intentional quiet controls.
' This file intentionally does NOT execute observed code.
#lang "fb"

#define JOINED "left" "right"
Sub Observe()
#if 1
 Dim labels(0 To 0) As String = {JOINED}
#else
 Dim inactive(0 To 0) As String = {"left" "right"}
#endif
End Sub

' end of initializer-conditional.bas
