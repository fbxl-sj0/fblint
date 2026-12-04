' Project: fb-linter legacy keyword boundary audit
' File: legacy_operand_macro.bas
' Purpose: Keep a physical LET site when its right-hand value is expanded.
' Responsibilities: Direct and continued statements with native value controls.
' This file intentionally does NOT parse or rewrite macro operands.
#Lang "fblite"
#Define OneValue 1
Dim Item As Long
Let Item = OneValue ' EXPECT-LEGACY:FBL-COMP-007:Let
If Item <> 1 Then End 1
Let Item = _ ' EXPECT-LEGACY:FBL-COMP-007:Let
    OneValue
If Item <> 1 Then End 2
End 0
' end of legacy_operand_macro.bas
