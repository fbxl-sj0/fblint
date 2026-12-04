/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_private_shared_safe.bas

    Purpose:

        Verify that access modifiers preserve module-level shared symbols.

    Responsibilities:

        - cover name-first private shared declarations
        - cover type-first public shared declarations
        - use both declarations from routines

    This file intentionally does NOT contain:

        - undeclared identifiers
        - production linter logic
'/

#Lang "fb"

Private Dim Shared privateCounter As Integer
Public Dim Shared As Integer publicCounter
Dim Shared ByRef As Integer sharedByRefCounter = *CPtr(Integer Ptr, 0)

Private Sub AdvanceCounters()
    privateCounter += 1
    publicCounter += privateCounter
End Sub

Private Sub BindSharedByRefCounter(ByRef sourceCounter As Integer)
    @sharedByRefCounter = @sourceCounter
    sharedByRefCounter += 1
End Sub

Function ReadPublicCounter() As Integer
    Dim As Integer sourceCounter = 0

    AdvanceCounters()
    BindSharedByRefCounter(sourceCounter)
    Return publicCounter
End Function

' end of test_private_shared_safe.bas
