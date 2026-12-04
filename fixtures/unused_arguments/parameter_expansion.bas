' Project: fb-linter unused-argument regression work
' File: parameter_expansion.bas
' Purpose: Exercise parameter evidence after preprocessing and macro expansion.
' Responsibilities: Inactive uses, generated definitions and opaque assembly.
' This file intentionally does NOT invent physical ranges for macro-only names.
#Lang "fb"

#Macro MakeUnusedProcedure(procedureName)
    Sub procedureName(ByVal hiddenSlot As Integer)
        Print 21
    End Sub
#EndMacro
MakeUnusedProcedure(expandedWork) ' EXPECT-BODY

Sub inactiveUse(ByVal inactiveSlot As Integer) ' EXPECT-ARG: inactiveSlot
    #If 0
        Print inactiveSlot
    #EndIf
    Print 22
End Sub

Sub opaqueUse(ByVal assemblySlot As Integer)
    Asm
        nop
    End Asm
    Print 23
End Sub

expandedWork 24
inactiveUse 25
opaqueUse 26
End 0
' end of parameter_expansion.bas
