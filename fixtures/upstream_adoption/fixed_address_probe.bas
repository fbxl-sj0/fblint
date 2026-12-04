' Project: fb-linter FixedAddressDereference qualification
' File: fixed_address_probe.bas
' Purpose: Expose fixed and ordinary pointer origins at real memory accesses.
' Responsibilities: Cover direct, local, branch, call, return, field and index forms.
' This file intentionally does NOT execute the probe procedures.

Const FIXED_ADDRESS As UInteger = &H12340

Type FixedRecord
    Value As Integer
End Type

Sub DirectFixedWrite()
    *Cast(Integer Ptr, FIXED_ADDRESS) = 1
End Sub

Sub DirectFixedRead()
    Dim Result As Integer = *Cast(Integer Ptr, FIXED_ADDRESS + 4)
End Sub

Sub LocalFixedWrite()
    Dim PointerValue As Integer Ptr = Cast(Integer Ptr, FIXED_ADDRESS)
    *PointerValue = 2
End Sub

Sub FoldedFixedWrite()
    Dim PointerValue As Integer Ptr
    PointerValue = Cast(Integer Ptr, (FIXED_ADDRESS + 16) And &HFFFFF)
    *PointerValue = 3
End Sub

Sub FixedIndexWrite()
    Dim PointerValue As Integer Ptr = Cast(Integer Ptr, FIXED_ADDRESS)
    PointerValue[2] = 4
End Sub

Sub FixedFieldWrite()
    Dim PointerValue As FixedRecord Ptr = Cast(FixedRecord Ptr, FIXED_ADDRESS)
    PointerValue->Value = 5
End Sub

Sub ParameterWrite(ByVal PointerValue As Integer Ptr)
    *PointerValue = 6
End Sub

Sub FixedParameterCaller()
    ParameterWrite Cast(Integer Ptr, FIXED_ADDRESS)
End Sub

Function FixedResult() As Integer Ptr
    Return Cast(Integer Ptr, FIXED_ADDRESS)
End Function

Sub FixedReturnCaller()
    Dim PointerValue As Integer Ptr = FixedResult()
    *PointerValue = 7
End Sub

Sub BranchFixedWrite(ByVal SelectFixed As Integer)
    Dim LocalValue As Integer
    Dim PointerValue As Integer Ptr = @LocalValue
    If SelectFixed Then PointerValue = Cast(Integer Ptr, FIXED_ADDRESS)
    *PointerValue = 8
End Sub

Sub OrdinaryWrite()
    Dim LocalValue As Integer
    Dim PointerValue As Integer Ptr = @LocalValue
    *PointerValue = 9
End Sub

Sub UnknownWrite(ByVal PointerValue As Integer Ptr)
    *PointerValue = 10
End Sub

Sub CastOnly()
    Dim PointerValue As Integer Ptr = Cast(Integer Ptr, FIXED_ADDRESS)
    If PointerValue = Cast(Integer Ptr, FIXED_ADDRESS) Then Exit Sub
End Sub

Sub NullWrite()
    *Cast(Integer Ptr, 0) = 11
End Sub

Sub FixedPeek()
    Dim Result As Integer = Peek(Integer, FIXED_ADDRESS)
End Sub

Sub FixedPoke()
    Poke Integer, FIXED_ADDRESS, 12
End Sub

' end of fixed_address_probe.bas
