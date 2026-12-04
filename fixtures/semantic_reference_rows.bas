' Project: fb-linter regression fixtures
' File: semantic_reference_rows.bas
' Purpose: Emit genuine reference-bearing rows absent from the dense fixture.
' Responsibilities: Assembly tokens, diagnostics and preprocessor probes.
' This file intentionally does NOT implement or run the reference validator.
#Lang "fb"
' The out-of-range initializer deliberately produces a compiler warning.
Dim As Byte NarrowValue = 256
#Define REFERENCE_PRESENT 1
#If Defined(REFERENCE_PRESENT)
Dim As Integer Value = REFERENCE_PRESENT
Asm
    nop
End Asm
#EndIf
' end of semantic_reference_rows.bas
