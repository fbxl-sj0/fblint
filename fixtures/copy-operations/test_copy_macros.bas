' Project: fb-linter regression tests
' File: test_copy_macros.bas
' Purpose: Verify copy roles for expanded and inactive compiler source.
' Responsibilities: Macro-created copies, implicit modes and inactive controls.
' This file intentionally does NOT use a spelling-based copy detector.

#Lang "fb"
#Macro MakeCopyValue(TypeName)
    Type TypeName
        Value As Long
        Declare Constructor(InputValue As TypeName)
    End Type
    Constructor TypeName(InputValue As TypeName)
        InputValue.Value = 42
        This.Value = InputValue.Value
    End Constructor
#EndMacro
MakeCopyValue(ExpandedCopyValue) ' EXPECT: FBL-CTOR-002

#If 0
    Type InactiveCopyValue
        Value As Long
        Declare Constructor(ByRef InputValue As InactiveCopyValue)
    End Type
    Constructor InactiveCopyValue(ByRef InputValue As InactiveCopyValue)
        InputValue.Value = 42
    End Constructor
#EndIf

' end of test_copy_macros.bas
