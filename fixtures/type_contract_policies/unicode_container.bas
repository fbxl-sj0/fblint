' Project: fb-linter Unicode container representation policy
' File: unicode_container.bas
' Purpose: Review native Unicode string descriptors with the new compiler.
' Responsibilities: Exact Unicode scalar, pointer and array-element queries.
' This file intentionally does NOT execute pointer accesses or change encodings.
Sub ReviewUnicode(ByRef UnicodeText As UString, ByVal UnicodePointer As UString Ptr)
    Dim UnicodeValues(0 To 1) As UString
    Print SizeOf(UnicodeText) ' CONTAINER: SizeOf
    Print SizeOf(*UnicodePointer) ' CONTAINER: SizeOf
    Print SizeOf(UnicodeValues(0)) ' CONTAINER: SizeOf
    Print SizeOf(UString), SizeOf(UnicodePointer), SizeOf(UnicodeValues)
    Print Len(UnicodeText)
End Sub
' end of unicode_container.bas
