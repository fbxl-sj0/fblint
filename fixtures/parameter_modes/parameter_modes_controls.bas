' Project: fb-linter parameter-mode fixtures
' File: parameter_modes_controls.bas
' Purpose: Exercise forms that do not establish omitted scalar body modifiers.
' Responsibilities: Explicit modes, generated words, prototypes, callbacks and descriptors.
' This file intentionally does NOT call external declarations or variadic routines.
#Lang "fb"
Declare Sub DeclarationOnly(value As Long, As String)
Declare Sub VariadicOnly Cdecl(ByVal firstValue As Long, ...)
Type CallbackShape As Sub(callbackValue As Long)
#Define ByValueWord ByVal
#Define ByReferenceWord ByRef
Sub ExplicitModes(ByValueWord value As Long, ByReferenceWord text As String)
    value += Len(text)
End Sub
Sub DescriptorModes(values() As Long, fixedValues(Any) As Long)
    Print LBound(values), LBound(fixedValues)
End Sub
Sub CallbackMode(ByVal callbackProc As Sub(innerValue As Long))
    Print "callback signature is not a procedure body"
End Sub
#If 0
Sub InactiveMode(value As Long)
End Sub
#EndIf
Print "explicit and descriptor controls preserved"
' end of parameter_modes_controls.bas
