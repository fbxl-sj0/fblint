' Project: fb-linter semantic fixtures
' File: test_pointer_array_initialization.bas
' Purpose: Review reads of allocated pointer slots before observed writes.
' Responsibilities: Branch joins, cleared storage and unevaluated expressions.
' This file intentionally does NOT execute unsafe pointer operations.
#lang "fb"
Type SlotValue As Long Ptr
Declare Sub UnknownOwner(ByRef value As SlotValue Ptr)
Declare Sub ReadSlot(ByVal value As SlotValue)

Sub BeforeWrites()
    Dim As SlotValue Ptr slots = Allocate(2 * SizeOf(SlotValue))
    ReadSlot(slots[0])
    slots[0] = 0
    ReadSlot(slots[0])
    ReadSlot(slots[1])
    slots[0] = slots[1]
    Deallocate(slots)
End Sub

Sub OneBranch(ByVal chooseFirst As Boolean)
    Dim As SlotValue Ptr slots = Allocate(2 * SizeOf(SlotValue))
    If chooseFirst Then slots[0] = 0
    ReadSlot(slots[0])
    Deallocate(slots)
End Sub

Sub BothBranches(ByVal chooseFirst As Boolean)
    Dim As SlotValue Ptr slots = Allocate(2 * SizeOf(SlotValue))
    If chooseFirst Then
        slots[0] = 0
    Else
        slots[0] = 0
    End If
    ReadSlot(slots[0])
    Deallocate(slots)
End Sub

Sub TerminatingBranch(ByVal chooseFirst As Boolean)
    Dim As SlotValue Ptr slots = Allocate(2 * SizeOf(SlotValue))
    If chooseFirst Then
        slots[0] = 0
    Else
        End 1
    End If
    ReadSlot(slots[0])
    Deallocate(slots)
End Sub

Sub VariableStore(ByVal selected As Integer)
    Dim As SlotValue Ptr slots = Allocate(2 * SizeOf(SlotValue))
    slots[selected] = 0
    ReadSlot(slots[0])
    Deallocate(slots)
End Sub

Sub ClearedSlots()
    Dim As SlotValue Ptr slots = Callocate(2, SizeOf(SlotValue))
    ReadSlot(slots[0])
    Deallocate(slots)
End Sub

Sub NewSlots()
    Dim As SlotValue Ptr slots = New SlotValue[2]
    ReadSlot(slots[0])
    Delete[] slots
End Sub

Sub UnevaluatedSlot()
    Dim As SlotValue Ptr slots = Allocate(2 * SizeOf(SlotValue))
    Print SizeOf(slots[0])
    Print SizeOf(*slots[0])
    slots[0] = 0
    ReadSlot(slots[0])
    Deallocate(slots)
End Sub

Sub EscapedSlots()
    Dim As SlotValue Ptr slots = Allocate(2 * SizeOf(SlotValue))
    UnknownOwner(slots)
    ReadSlot(slots[0])
    Deallocate(slots)
End Sub

Sub NestedStore()
    Dim As SlotValue Ptr slots = Allocate(2 * SizeOf(SlotValue))
    *slots[0] = 1
    Deallocate(slots)
End Sub
#If 0
    ReadSlot(missingSlots[0])
#EndIf
' end of test_pointer_array_initialization.bas
