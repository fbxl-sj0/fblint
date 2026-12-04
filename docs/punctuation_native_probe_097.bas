' Project: fb-linter native punctuation controls
' File: punctuation_native_probe_097.bas
' Purpose: Establish native empty operands and consecutive separators.
' Responsibilities: Compile-only controls for the missing-gap policy.
' This file intentionally does NOT execute I/O or change compiler state.

Declare Sub optional_values(ByVal first_value As Integer = 1, ByVal second_value As Integer = 2)
Sub optional_values(ByVal first_value As Integer, ByVal second_value As Integer)
    Print first_value, second_value
End Sub

optional_values(,)
optional_values ,
Dim values(0 To 1) As Integer = {1,2}
Print 1,,2
Print 1,;2
Print 1;,2
Print 1;;2
Print 1,:Print 2
Print 1;:Print 2
Print 1::Print 2
mark_here:Print 3
Type FlagValues
Public:value As Integer
    bits:3 As UInteger
End Type
Asm mov eax,fs:[rax]
Asm
    mov eax,fs:[rax]
End Asm:Print 4

' end of punctuation_native_probe_097.bas
