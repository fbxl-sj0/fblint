' Project: fb-linter assembler portability tests
' File: test_assembler_policy.bas
' Purpose: Exercise native assembly ownership independently of source keywords.
' Responsibilities: Exact sites, negative controls, macros and accepted forms.
' This file intentionally does NOT execute assembly or implement a classifier.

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

Asm _ ' EXPECT-ASM@1
    nop
Asm ' EXPECT-ASM@1
    nop
End _
    Asm

' end of test_assembler_policy.bas
