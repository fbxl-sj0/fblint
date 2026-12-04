' Project: fb-linter grammar controls
' File: rejected-const-pair.bas
' Purpose: Verify whether receiver constness can distinguish member overloads.
' Responsibilities: An intentionally rejected native declaration pair.
' This file intentionally does NOT form an accepted linter fixture.
#Lang "fb"
Type ConstPairProbe
    StateValue As Long
    Declare Function Paired Overload(ByVal InputValue As Long) As Long
    Declare Const Function Paired Overload(ByVal InputValue As Long) As Long
End Type
' end of rejected-const-pair.bas
