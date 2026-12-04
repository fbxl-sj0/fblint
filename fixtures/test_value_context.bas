' Project: fb-linter semantic value context tests
' File: test_value_context.bas
' Purpose: Distinguish integer values from storage reaching native ByRef formals.
' Responsibilities: Wrappers, conversions, computed inputs and actual call binding.
' This file intentionally does NOT implement lint decisions or use local references after return.
#lang "fb"
Dim Shared StoredNumber As Integer = 17
Dim Shared StoredUnsigned As UInteger = 17
Sub ChangeNumber(ByRef Destination As Integer)
    Destination = 99
End Sub
Sub ChangeShort(ByRef Destination As Short)
    Destination = 99
End Sub
Function NextValue() As Integer
    Return 7
End Function
Function ReferenceValue() ByRef As Integer
    Return StoredNumber
End Function

ChangeNumber Int(StoredNumber)
Print "direct-int="; StoredNumber
ChangeNumber CInt(Int(StoredNumber))
Print "cast-int="; StoredNumber
ChangeNumber CInt(Fix(StoredNumber))
Print "cast-fix="; StoredNumber
ChangeNumber CInt(StoredNumber)
Print "cast-variable="; StoredNumber
StoredNumber = 17
ChangeNumber StoredNumber + 0
Print "addition="; StoredNumber
ChangeNumber StoredNumber * 1
Print "multiplication="; StoredNumber
StoredNumber = 17
ChangeNumber CSign(StoredUnsigned + 0)
Print "signed-cast="; StoredUnsigned
ChangeShort CShort(Int(StoredNumber))
Print "narrowing-cast="; StoredNumber
ChangeNumber CInt(Int(NextValue()))
ChangeNumber CInt(Int(ReferenceValue()))
Print "reference-return="; StoredNumber
Print StoredNumber Or 0, StoredNumber And -1, StoredNumber Shl 0, StoredNumber Mod 30
' end of test_value_context.bas
