' Project: fb-linter legacy keyword controls
' File: legacy_modern.bas
' Purpose: Keep modern aggregate-destructuring LET out of obsolete-prefix advice.
' Responsibilities: Actual modern parser ownership and a safe native value check.
' This file intentionally does NOT omit LET or change the aggregate layout.
#Lang "fb"
Type ValuePair
    FirstValue As Long
    SecondValue As Long
End Type
Dim As ValuePair SourceValue = (3, 5)
Dim As Long FirstResult, SecondResult
Let(FirstResult, SecondResult) = SourceValue
If FirstResult <> 3 OrElse SecondResult <> 5 Then End 1
End 0
' end of legacy_modern.bas
