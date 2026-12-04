' Project: fb-linter native string-conversion probe
' File: string_cast_native_probe_099.bas
' Purpose: Check real Cast return contracts without executing output.
' Responsibilities: String aliases, Unicode strings, references and owners.
' This file intentionally does NOT test application formatting or run I/O.

Type TextAlias As String
Type ByteText
    value As Integer
    Declare Operator Cast() As TextAlias
End Type
Operator ByteText.Cast() As TextAlias
    Print "byte text"
    Return Str(value)
End Operator

Type UnicodeText
    value As Integer
    Declare Operator Cast() As UString
End Type
Operator UnicodeText.Cast() As UString
    Print "unicode text"
    Return "unicode result"
End Operator

Type ReferenceText
    value As String
    Declare Operator Cast() ByRef As String
End Type
Operator ReferenceText.Cast() ByRef As String
    Print "reference text"
    Return value
End Operator

Type ZeroText
    value As String
    Declare Operator Cast() As ZString Ptr
End Type
Operator ZeroText.Cast() As ZString Ptr
    Print "zero text"
    Return StrPtr(value)
End Operator

Type WideText
    value As WString * 32
    Declare Operator Cast() As WString Ptr
End Type
Operator WideText.Cast() As WString Ptr
    Print "wide text"
    Return @value
End Operator

Dim As ByteText byte_value
Dim As UnicodeText unicode_value
Dim As ReferenceText reference_value
Dim As ZeroText zero_value
Dim As WideText wide_value
Print byte_value
Print unicode_value
Print reference_value
#Ifdef REJECT_POINTER_PRINT
    Print zero_value
    Print wide_value
#EndIf

' end of string_cast_native_probe_099.bas
