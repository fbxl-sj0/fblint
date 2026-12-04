' Project: fb-linter compiler integration tests
' File: assignment_address_metadata.bas
' Purpose: Exercise address atoms in original assignment storage snapshots.
' Responsibilities: Procedure, scalar and constant-index array addresses.
' This file intentionally does NOT call the procedure or dereference pointers.
#Lang "fb"

Sub AddressCallback(ByVal value As Boolean)
End Sub

Dim callback As Sub(ByVal As Boolean) = @AddressCallback
Dim value As Integer
Dim values(0 To 1) As Integer
Dim valueAddress As Integer Ptr = @value
Dim elementAddress As Integer Ptr = @values(1)
' end of assignment_address_metadata.bas
