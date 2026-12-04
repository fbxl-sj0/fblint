' Project: fb-linter container representation policy
' File: sizeof_container.bas
' Purpose: Distinguish native descriptor byte sizes from element lengths.
' Responsibilities: Dynamic string cases and fixed/type/ratio controls.
' This file intentionally does NOT execute suspicious allocation sizes.
Type Box
    TextValue As String
End Type
Type TextAlias As String
Sub Review(ByRef TextValue As String, ByVal IndexValue As Integer)
    Dim OtherValue As TextAlias
    Dim ObjectValue As Box
    Dim Values(0 To 2) As String
    Print SizeOf(TextValue) ' CONTAINER: SizeOf
    Print SizeOf((TextValue)) ' CONTAINER: SizeOf
    Print SizeOf(OtherValue) ' CONTAINER: SizeOf
    Print SizeOf(ObjectValue.TextValue) ' CONTAINER: SizeOf
    Print SizeOf(Values(IndexValue)) ' CONTAINER: SizeOf
    Dim ByteCount As Integer = SizeOf(TextValue) ' CONTAINER: SizeOf
    Print Len(TextValue)
    Print SizeOf(String)
    Print SizeOf(TextAlias)
    Print SizeOf(Box)
    Dim FixedValue As String * 12
    Dim ZeroValue As ZString * 12
    Dim WideValue As WString * 12
    Print SizeOf(FixedValue), SizeOf(ZeroValue), SizeOf(WideValue)
    Dim StoragePointer As String Ptr
    Print SizeOf(StoragePointer)
    Print SizeOf(IndexValue) / SizeOf(TextValue)
    Print SizeOf(ObjectValue) Mod SizeOf(TextValue)
    Print 1 / SizeOf(TextValue) ' CONTAINER: SizeOf
    Print SizeOf(TextValue) / 2 ' CONTAINER: SizeOf
    Print Len(SizeOf(TextValue)) ' CONTAINER: SizeOf
End Sub
' end of sizeof_container.bas
