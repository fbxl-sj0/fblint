' Project: fb-linter regression fixtures
' File: nested_conditionals_qb.bas
' Purpose: Exercise extended conditional syntax in QB without modern declarations.
' Responsibilities: Accepted __IIf argument roles and sibling controls.
' This file intentionally does NOT reinterpret QB truth values as Boolean types.
#Lang "qb"
Dim FirstFlag As Integer, SecondFlag As Integer, Result As Integer
Result = __IIf(FirstFlag, __IIf(SecondFlag, 2, 3), 4) ' EXPECT-NESTED: 2
Result = __IIf(FirstFlag, 2, __IIf(SecondFlag, 3, 4)) ' EXPECT-NESTED: 2
Result = __IIf(FirstFlag, 2, 3) + __IIf(SecondFlag, 4, 5)

' end of nested_conditionals_qb.bas
