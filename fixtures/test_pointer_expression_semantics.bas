' Project: fb-linter regression tests
' File: test_pointer_expression_semantics.bas
' Purpose: Exercise accepted pointer casts and original address inputs.
' Responsibilities: Unsafe selections and safe target-width/name controls.
' This file intentionally does NOT run its unsafe pointer routines.
#lang "fb"
Type PointerAlias As Integer Ptr
Type TextHolder
    text As String
    Declare Constructor(ByRef value As Const String)
End Type
Constructor TextHolder(ByRef value As Const String)
    text = value
End Constructor
Sub Callback()
End Sub
Sub Observe(ByVal erased As Any Ptr, ByVal typed As Integer Ptr, ByVal offset As Integer)
    Dim shifted As Any Ptr = erased + offset ' EXPECT: FBL-PTR-013
    Dim sizedShift As Integer Ptr = typed + offset
    Dim absolute As PointerAlias = CPtr(PointerAlias, 1024 + 1) ' EXPECT: FBL-PTR-014
    Dim nullValue As PointerAlias = CPtr(PointerAlias, 0)
    Dim narrow As Long = CLng(CInt(typed)) ' EXPECT: WIN64 FBL-PTR-015
    Dim native As Integer = CInt(typed)
    Dim unsignedNative As UInteger = CUInt(typed)
    Dim text As String = "value"
    Dim descriptor As Any Ptr = VarPtr(text) ' EXPECT: FBL-PTR-016
    Dim descriptorIntent As String Ptr = @text
    Dim characters As ZString Ptr = StrPtr(text)
    Dim literalCharacters As ZString Ptr = StrPtr("literal")
    Dim temporaryCharacters As ZString Ptr = StrPtr(Type<TextHolder>("value").text) ' EXPECT: FBL-PTR-018
    Dim allocatedShift As Any Ptr = Allocate(20) + offset ' EXPECT: FBL-PTR-013 FBL-PTR-025
    Dim functionInteger As Integer = CInt(@Callback) ' EXPECT: FBL-PTR-029 FBL-PTR-030
    Dim functionUnsigned As UInteger = CUInt(@Callback) ' EXPECT: FBL-PTR-029
    Dim functionNarrow As Long = CLng(CInt(@Callback)) ' EXPECT: WIN64 FBL-PTR-015 FBL-PTR-029 FBL-PTR-030
    Dim indirect As Any Ptr Ptr
    typed = indirect ' EXPECT: FBL-PTR-026
    indirect = typed ' EXPECT: FBL-PTR-026
    typed = CPtr(Integer Ptr, indirect)
    Dim queryWidth As Integer = SizeOf(VarPtr(text))
    Dim castWidth As Integer = SizeOf(CPtr(Integer Ptr, 1024))
    Dim shiftedWidth As Integer = SizeOf(erased + offset)
End Sub
Namespace UserCode
    Function Allocate(ByVal bytes As Integer) As Any Ptr
        Return 0
    End Function
    Sub Observe()
        Dim shifted As Any Ptr = Allocate(20) + 2 ' EXPECT: FBL-PTR-013
    End Sub
End Namespace
#If 0
Dim ignored As Integer Ptr = CPtr(Integer Ptr, 1234)
#EndIf
' end of test_pointer_expression_semantics.bas
