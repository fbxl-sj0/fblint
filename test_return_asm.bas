'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_return_asm.bas
'
' Purpose:
'
'     Verify the two documented assembly forms that provide a function result
'     without a BASIC Return expression.
'
' Responsibilities:
'
'     - assign the hidden [Function] result slot in inline assembly
'     - return from a Naked function through the ABI result register
'
' This file intentionally does NOT contain:
'
'     - a BASIC function-name assignment
'     - a BASIC Return expression
'

#Lang "fb"

Function AddOne(ByVal Value As Long) As Long
    Asm
        mov eax, [Value]
        add eax, 1
        mov [Function], eax
    End Asm
End Function

Function AddTwo Naked CDecl(ByVal Value As Long) As Long
    Asm
        mov eax, [esp+4]
        add eax, 2
        ret
    End Asm
End Function

' end of test_return_asm.bas
