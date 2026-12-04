' Project: fb-linter regression tests
' File: test_branch_structure_receipts.bas
' Purpose: Provide a small real-model receipt-closure oracle.
' Responsibilities: Independent nested-If and ElseIf candidates without replay.
' This file intentionally does NOT contain macros or runtime assertions.
#Lang "fb"
Sub ReceivedBranches(ByVal LeftValue As Integer, ByVal RightValue As Integer)
    If LeftValue Then ' EXPECT: 033@If
        If RightValue Then Print "both"
    End If
    If LeftValue Then
        Print "first"
    Else ' EXPECT: 034@Else
        If RightValue Then Print "second"
    End If
End Sub
Type ReceiptTemporary
    Value As Integer
    Declare Destructor()
End Type
Destructor ReceiptTemporary()
    Print "cleanup"
End Destructor
Function ReceiptCondition() As ReceiptTemporary
    Return Type<ReceiptTemporary>(1)
End Function
Sub ReceiptCleanupBoundary(ByVal RightValue As Integer)
    #Line 1000 "mapped-branch-receipt.bas"
    If ReceiptCondition().Value Then
        If RightValue Then Print "cleanup-sensitive"
    End If
End Sub
' end of test_branch_structure_receipts.bas
