' Project: fb-linter result typing tests
' File: nonnumeric_defaults.bas
' Purpose: Keep default receipt validation independent of numeric assignment facts.
' Responsibilities: Named pointer/string defaults and a generated unnamed pointer.
' This file intentionally does NOT call or implement the declared procedures.
#Lang "fb"

Declare Sub PointerDefault(ByVal Value As Const ZString Ptr = 0)
Declare Sub StringDefault(ByVal Text As String = "")
#Define generated_pointer Declare Sub GeneratedPointer(ByVal As Any Ptr = 0)
generated_pointer

' end of nonnumeric_defaults.bas
