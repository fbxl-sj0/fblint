' Project: fb-linter regression fixtures
' File: test_pointer_flow_semantics.bas
' Purpose: Exercise compiler-owned pointer value flow and guard inversions.
' Responsibilities: Nullable reads, branches, loops and conservative controls.
' This file intentionally does NOT execute its unsafe procedures.
#Lang "fb"
Sub UncheckedParameter(ByVal p As Integer Ptr)
    Print *p ' EXPECT: FBL-PTR-001
    If p = 0 Then Return ' EXPECT: FBL-PTR-003
End Sub
Sub UncheckedAllocation()
    Dim p As Integer Ptr = Allocate(SizeOf(Integer))
    Print *p ' EXPECT: FBL-PTR-002 FBL800
    Deallocate(p)
End Sub
Sub CheckedReturn(ByVal p As Integer Ptr)
    If p = 0 Then Return
    Print *p
End Sub
Sub CheckedElse(ByVal p As Integer Ptr)
    If p = 0 Then
        Print "missing"
    Else
        Print *p
    End If
End Sub
Sub CheckedShortCircuit(ByVal p As Integer Ptr)
    If p <> 0 AndAlso *p > 0 Then Print *p
End Sub
Sub Reassigned(ByVal p As Integer Ptr)
    If p = 0 Then Return
    p = 0
    Print *p ' EXPECT: FBL-PTR-001
End Sub
Sub BranchJoin(ByVal choose As Integer)
    Dim value As Integer = 1
    Dim p As Integer Ptr = @value
    If choose Then p = 0
    Print *p ' EXPECT: FBL-PTR-001
End Sub
Sub CheckedLoop(ByVal p As Integer Ptr)
    While p <> 0
        Print *p
        p = 0
    Wend
End Sub
Sub LoopReassignment(ByVal p As Integer Ptr)
    If p = 0 Then Return
    Do
        Print *p ' EXPECT: FBL-PTR-001
        p = 0
    Loop
End Sub
Sub AllocationGuard()
    Dim p As Integer Ptr = Callocate(1, SizeOf(Integer))
    If p <> 0 Then Print *p
    Deallocate(p)
End Sub
Sub UnusedAllocation()
    Dim p As Any Ptr = Allocate(16)
    Deallocate(p)
End Sub
Sub ResetBeforeGuard(ByVal p As Integer Ptr)
    Print *p ' EXPECT: FBL-PTR-001
    Dim value As Integer = 1
    p = @value
    If p <> 0 Then Print *p
End Sub
Sub LaterGuard(ByVal p As Integer Ptr)
    If p <> 0 Then Print *p
    If p = 0 Then Return
    Print *p
End Sub
Sub ScalarShadow(ByVal p As Integer Ptr)
    If p = 0 Then Return
    Scope
        Dim p As Integer Ptr
        Print *p ' EXPECT: FBL-PTR-001
    End Scope
    Print *p
End Sub
Sub AddressTaken(ByRef p As Integer Ptr)
    Print *p
End Sub
Sub Rewrite(ByRef p As Integer Ptr)
    p = 0
End Sub
Sub UnknownReference(ByVal p As Integer Ptr)
    Rewrite(p)
    Print *p
End Sub
Sub DeadRead(ByVal p As Integer Ptr)
    Return
    Print *p
End Sub
#If 0
Sub InactiveRead(ByVal p As Integer Ptr)
    Print *p
End Sub
#EndIf
Sub CheckedOrElse(ByVal p As Integer Ptr)
    If p = 0 OrElse *p < 0 Then Return
    Print *p
End Sub
Sub ReversedGuard(ByVal p As Integer Ptr)
    If *p > 0 AndAlso p <> 0 Then Print "positive" ' EXPECT: FBL-PTR-001 FBL-PTR-003
End Sub
Sub EagerGuard(ByVal p As Integer Ptr)
    If p <> 0 And *p > 0 Then Print "positive" ' EXPECT: FBL-PTR-001
End Sub
Sub AllocationJoin(ByVal choose As Integer)
    Dim value As Integer = 1
    Dim p As Integer Ptr = @value
    If choose Then
        p = Allocate(SizeOf(Integer))
        If p = 0 Then Return
    Else
        p = 0
    End If
    Print *p ' EXPECT: FBL-PTR-001
End Sub
Sub PointerIndex(ByVal p As Integer Ptr, ByVal index As Integer)
    Print p[index] ' EXPECT: FBL-PTR-001
End Sub
Sub CheckedPointerIndex(ByVal p As Integer Ptr, ByVal index As Integer)
    If p = 0 Then Return
    Print p[index]
End Sub
' end of test_pointer_flow_semantics.bas
