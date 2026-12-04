' Project: fb-linter native assembler audit
' File: assembler_policy_qb_probe_102.bas
' Purpose: Observe accepted assembler constructs and their physical ownership.
' Responsibilities: Inline, block, empty, nested and generated native controls.
' This file intentionally does NOT execute instructions or classify portability.

__Asm nop ' EXPECT-ASM@1
__Asm ' EXPECT-ASM@1
    nop
    mov eax, 1
End __Asm
__Asm ' EXPECT-ASM@1
End __Asm
Print "__Asm nop is string text."
' __Asm nop is comment text.
/' __Asm nop '/
#if 0
__Asm nop
#endif

Sub AssemblyRoutine()
    __Asm nop ' EXPECT-ASM@5
End Sub
If 1 Then __Asm nop ' EXPECT-ASM@11
If 1 Then
    __Asm ' EXPECT-ASM@5
        nop
    End __Asm
End If

#define BeginAssembly __Asm
BeginAssembly ' EXPECT-ASM@1
    nop
End __Asm
BeginAssembly ' EXPECT-ASM@1
End __Asm
#define InlineAssembly __Asm nop
InlineAssembly ' EXPECT-ASM@1
#macro FullAssembly
    __Asm
        nop
    End __Asm
#endmacro
FullAssembly ' EXPECT-ASM@1

__Asm _
    nop ' EXPECT-ASM-PREVIOUS@1
__Asm ' EXPECT-ASM@1
    nop
End _
    __Asm

Dim Asm As Integer
Asm = 1
Print Asm

' end of assembler_policy_qb_probe_102.bas
