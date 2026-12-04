' Project: fb-linter regression fixtures
' File: declarations.bas
' Purpose: Observe accepted redeclarations without source-signature matching.
' Responsibilities: Type aliases, variable definitions and macro declarations.
' This file intentionally does NOT require duplicate modern prototypes.
#Lang "fb"
Type NumberAlias As Integer
Extern SharedValue As Integer
Extern SharedValue As NumberAlias ' EXPECT: FBL-DECL-030@SharedValue
Dim Shared SharedValue As Integer
Type LetterAlias As Long
Type LetterAlias As Long ' EXPECT: FBL-DECL-030@LetterAlias
#Macro DeclareValue()
    Extern MacroValue As Integer
#EndMacro
DeclareValue()
DeclareValue() ' MACRO: FBL-DECL-030@DeclareValue
Extern MacroValue As Integer ' MACRO: FBL-DECL-030@MacroValue
Extern MacroValue As Integer ' EXPECT: FBL-DECL-030@MacroValue
' end of declarations.bas
