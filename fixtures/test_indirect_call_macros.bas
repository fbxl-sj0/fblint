' Project: fb-linter regression fixtures
' File: test_indirect_call_macros.bas
' Purpose: Verify physical origins for macro-expanded indirect calls.
' Responsibilities: Invocation arguments, null values and safe controls.
' This file intentionally does NOT execute an unsafe expanded call.

#Lang "fb"

Type MacroAction As Sub(ByVal Value As Integer)

Private Sub MacroConsume(ByVal Value As Integer)
    If Value = -1 Then Print Value
End Sub

#Macro InvokeAction(CallbackValue, ArgumentValue)
    CallbackValue(ArgumentValue)
#EndMacro

#Macro ForwardAction(CallbackValue, ArgumentValue)
    InvokeAction(CallbackValue, ArgumentValue)
#EndMacro

Private Sub ExerciseMacroCalls()
    Dim NullAction As MacroAction = 0
    Dim AnyAction As MacroAction = Any
    Dim ValidAction As MacroAction = @MacroConsume

    InvokeAction(NullAction, 1) ' EXPECT: FBL-PTR-040 null
    InvokeAction(AnyAction, 2) ' EXPECT: FBL-PTR-040 uninitialized
    InvokeAction(ValidAction, 3)
    ForwardAction(NullAction, 4) ' EXPECT: FBL-PTR-040 null
End Sub

If Command(0) = "__fb_linter_never_execute__" Then ExerciseMacroCalls

' end of test_indirect_call_macros.bas
