' Project: fb-linter upstream audit
' File: declarations_parameters.bas
' Purpose: Exercise native source parameters without a named-header approximation.
' Responsibilities: Prototypes, definitions, callback types, varargs and empty lists.
' This file intentionally does NOT call unresolved external routines.
#Lang "fblite"

Declare Sub Worker(prototype_value) ' TYPE: prototype_value
Sub Worker(body_value) ' TYPE: body_value
End Sub
Declare Sub Empty()
Declare Sub Foreign Cdecl(ByVal first As Integer, ...)
Dim callback As Function(callback_value) As Integer ' TYPE: callback_value
Type CallbackHolder
    entry As Function(ByVal nested_value) As Integer ' TYPE: nested_value
End Type

' end of declarations_parameters.bas
