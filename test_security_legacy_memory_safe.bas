' Project: fb-linter regression tests
' ----------------------------------
'
' File: test_security_legacy_memory_safe.bas
'
' Purpose:
'
'     Ensure local procedures with legacy C API names are not mistaken for
'     imported C declarations.
'
' Responsibilities:
'
'     - define local bcmp, bcopy, and bzero lookalikes
'     - call each procedure without external aliases
'
' This file intentionally does NOT contain:
'
'     - external C declarations
'     - unsafe buffer operations

Function bcmp(ByVal LeftValue As Any Ptr, ByVal RightValue As Any Ptr, _
              ByVal Count As UInteger) As Integer
    Return 0
End Function

Sub bcopy(ByVal Source As Any Ptr, ByVal Destination As Any Ptr, _
          ByVal Count As UInteger)
    If Count = 0 Then Return
End Sub

Sub bzero(ByVal Destination As Any Ptr, ByVal Count As UInteger)
    If Count = 0 Then Return
End Sub

Dim Buffer As UByte
Dim OtherBuffer As UByte
Dim Result As Integer
Result = bcmp(@Buffer, @OtherBuffer, 1)
bcopy(@Buffer, @OtherBuffer, 1)
bzero(@Buffer, 1)

' end of test_security_legacy_memory_safe.bas
