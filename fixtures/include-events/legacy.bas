' Project: fb-linter regression fixtures
' File: legacy.bas
' Purpose: Observe accepted repeated legacy procedure prototypes.
' Responsibilities: Original prototype identities and the later definition.
' This file intentionally does NOT modernize the compatibility dialect.
#Lang "fblite"
Declare Sub PerformAction(ByVal firstValue As Integer)
Declare Sub PerformAction(ByVal secondValue As Integer) ' EXPECT: FBL-DECL-030@PerformAction
Sub PerformAction(ByVal finalValue As Integer)
End Sub
' end of legacy.bas
