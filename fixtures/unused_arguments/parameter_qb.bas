' Project: fb-linter unused-argument regression work
' File: parameter_qb.bas
' Purpose: Verify compiler identities under QuickBASIC-compatible type rules.
' Responsibilities: Explicit ByVal slots and the dialect's narrow INTEGER.
' This file intentionally does NOT apply modern-mode signature assumptions.
#Lang "qb"

Sub qbWork(ByVal liveSlot As Integer, ByVal spareSlot As Integer) ' EXPECT-ARG: spareSlot
    Print liveSlot
End Sub

Call qbWork(33, 34)
End 0
' end of parameter_qb.bas
