'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_unused_private_procedures.bas
'
' Purpose:
'
'     Exercise compiler-backed reporting of unreferenced private procedures.
'
' Responsibilities:
'
'     - report unreferenced private procedures and recursive-only procedures
'     - preserve resolved calls, procedure addresses, overloads, and includes
'     - keep public procedures and compiler-less analysis quiet
'
' This file intentionally does NOT contain:
'
'     - project-wide callback or reflection discovery
'     - production application behavior
'
#lang "fb"

Private Sub NeverCalled() ' EXPECT: FBL-DATA-003 NeverCalled
End Sub

Private Function Recursive(ByVal value As Integer) As Integer ' EXPECT: FBL-DATA-003
    If value <= 0 Then Return 0
    Return Recursive(value - 1)
End Function

Private Sub CalledDirectly()
End Sub

Private Sub AddressTaken()
End Sub

Private Sub ReferencedFromInclude()
End Sub

Public Sub PublicHostProcedure()
End Sub

Declare Sub UnusedDeclared()
Private Sub UnusedDeclared() ' EXPECT: FBL-DATA-003
End Sub

Private Function Pick Overload(ByVal x As Integer) As Integer
    Return x
End Function

Private Function Pick Overload(ByVal x As String) As Integer ' EXPECT: FBL-DATA-003
    Return Len(x)
End Function

Public Sub CallSelectedOverload()
    Dim As Integer selectedValue = Pick(1)
    CalledDirectly()
End Sub

Dim procedureAddress As Sub()
procedureAddress = ProcPtr(AddressTaken)

#include "fixtures/test_unused_private_procedures.bi"

' end of test_unused_private_procedures.bas
