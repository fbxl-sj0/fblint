' Project: fb-linter original default receipt tests
' File: default_merge.bas
' Purpose: Retain definition defaults independently of final callable signatures.
' Responsibilities: Discarded and merged original default expression ownership.
' This file intentionally does NOT call procedures or infer defaults from G.
#Lang "fb"

Declare Sub RequiredPrototype(ByVal inputValue As Long)
Sub RequiredPrototype(ByVal inputValue As Long = 7)
End Sub

Declare Sub OptionalPrototype(ByVal inputValue As Long = 7)
Sub OptionalPrototype(ByVal inputValue As Long = 9)
End Sub

' end of default_merge.bas
