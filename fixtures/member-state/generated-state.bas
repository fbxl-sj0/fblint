' Project: fb-linter member-state regression fixtures
' File: generated-state.bas
' Purpose: Anchor generated declarations to their introducing macro sites.
' Responsibilities: Member state, getter existence and written virtual defaults.
' This file intentionally does NOT claim physical parameter tokens in generated bodies.
#Lang "fb"

#Macro EMIT_STATE()
Type ExpandedRecord
    GeneratedValue As Long
    Declare Sub Touch()
    Declare Property Sink(ByVal NewValue As Long)
End Type
#EndMacro
EMIT_STATE() ' EXPECT: FBL-DECL-028@EMIT_STATE; EXPECT: FBL-DECL-032@EMIT_STATE; EXPECT: FBL-API-024@EMIT_STATE

#Macro EMIT_VIRTUAL()
Type ExpandedApi Extends Object
    Declare Virtual Sub Work(ByVal Amount As Long = 7)
End Type
#EndMacro
EMIT_VIRTUAL() ' EXPECT: FBL-API-013@EMIT_VIRTUAL

' end of generated-state.bas
