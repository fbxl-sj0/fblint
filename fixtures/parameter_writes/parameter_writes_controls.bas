' Project: fb-linter parameter-write fixtures
' File: parameter_writes_controls.bas
' Purpose: Reject storage and inactive-source lookalikes.
' Responsibilities: BYREF, descriptors, fields, pointers, shadows and opaque calls.
' This file intentionally does NOT promise interprocedural alias analysis.
#Lang "fb"
Type Record
    value As Long
End Type
Declare Sub ChangeExternally(ByRef value As Long)
Declare Sub PrototypeOnly(ByVal value As Long)
Type Callback As Sub(ByVal value As Long)

Sub ReferenceInput(ByRef value As Long)
    value = 1
End Sub
Sub IndirectInput(ByVal address As Long Ptr)
    *address = 1
    address[0] = 2
    Read *address
    Input #1, *address
    Get #1,, *address
End Sub
Sub FieldInput(ByVal recordValue As Record)
    recordValue.value = 1
End Sub
Sub ArrayInput(values() As Long)
    values(0) = 1
End Sub
Sub ShadowInput(ByVal counter As Long)
    Scope
        For counter As Long = 0 To 1
            Print counter
        Next
    End Scope
    Print counter
End Sub
Sub ReadOnlyInput(ByVal text As String)
    Print text
End Sub
Sub OpaqueCall(ByVal value As Long)
    ChangeExternally(value)
End Sub
Sub InactiveInput(ByVal value As Long)
    #If 0
        value = 1
    #EndIf
    #Macro UnusedWriter()
        value = 2
    #EndMacro
    Print value
End Sub
Sub FileNumberInput(ByVal handle As Integer)
    Dim destination As Long
    Get #handle,, destination
    Put #handle,, destination
End Sub

' end of parameter_writes_controls.bas
