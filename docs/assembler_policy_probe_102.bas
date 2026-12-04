' Project: fb-linter native assembler audit
' File: assembler_policy_probe_102.bas
' Purpose: Observe accepted assembler constructs and their physical ownership.
' Responsibilities: Inline, block, empty, nested and generated native controls.
' This file intentionally does NOT execute instructions or classify portability.

Asm nop ' EXPECT-ASM@1
Asm ' EXPECT-ASM@1
    nop
    mov eax, 1
End Asm
Asm ' EXPECT-ASM@1
End Asm
Print "Asm nop is string text."
' Asm nop is comment text.
/' Asm nop '/
#if 0
Asm nop
#endif

Sub AssemblyRoutine()
    Asm nop ' EXPECT-ASM@5
End Sub
If 1 Then Asm nop ' EXPECT-ASM@11
If 1 Then
    Asm ' EXPECT-ASM@5
        nop
    End Asm
End If

#define BeginAssembly Asm
BeginAssembly ' EXPECT-ASM@1
    nop
End Asm
BeginAssembly ' EXPECT-ASM@1
End Asm
#define InlineAssembly Asm nop
InlineAssembly ' EXPECT-ASM@1
#macro FullAssembly
    Asm
        nop
    End Asm
#endmacro
FullAssembly ' EXPECT-ASM@1

Asm _
    nop ' EXPECT-ASM-PREVIOUS@1
Asm ' EXPECT-ASM@1
    nop
End _
    Asm

' end of assembler_policy_probe_102.bas
