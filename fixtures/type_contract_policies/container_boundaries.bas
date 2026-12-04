' Project: fb-linter container representation boundaries
' File: container_boundaries.bas
' Purpose: Separate original size queries from folds and unrelated layouts.
' Responsibilities: Ratios, expressions, const values and array boundaries.
' This file intentionally does NOT execute container queries or rewrite code.
Function MakeText() As String
    Return "ABC"
End Function
Sub ReviewBoundaries(ByRef TextValue As String)
    Dim As Const String ConstantText = "ABC"
    Dim Values(0 To 2) As String
    Dim StoragePointer As String Ptr
    Dim ScalarValue As Integer
    Print SizeOf(ConstantText) ' CONTAINER: SizeOf
    Print SizeOf(*StoragePointer) ' CONTAINER: SizeOf
    Print SizeOf(MakeText()) ' CONTAINER: SizeOf
    Print SizeOf(Values)
    Print Len(Values)
    Print SizeOf("ABC")
    Print SizeOf(String) / SizeOf(TextValue) ' CONTAINER: SizeOf(TextValue)
    Print SizeOf(TextValue) / SizeOf(ConstantText) ' CONTAINER: SizeOf
    Print SizeOf(ScalarValue) / (SizeOf(TextValue))
    Print SizeOf(ScalarValue) \ CInt(SizeOf(TextValue))
    Print SizeOf(ScalarValue) Mod (CLngInt(SizeOf(TextValue)))
    Print SizeOf(ScalarValue) / (SizeOf(TextValue) + 1) ' CONTAINER: SizeOf(TextValue)
    Print SizeOf(SizeOf(TextValue)) ' CONTAINER: SizeOf(TextValue)
    #If 0
        Print SizeOf(TextValue)
    #EndIf
End Sub
' end of container_boundaries.bas
