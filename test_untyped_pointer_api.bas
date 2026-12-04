' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_untyped_pointer_api.bas
'
' Purpose:
'
'     Verify the opt-in compiler-backed check for untyped procedure pointers.
'
' Responsibilities:
'
'     - find compiler-resolved ANY PTR parameters, aliases, and results
'     - keep typed pointers, local pointers, and array descriptors quiet
'     - ignore nested callback formals and external ABI declarations
'
' This file intentionally does NOT contain:
'
'     - recommendations to remove every generic pointer
'     - compiler-less positive expectations

#lang "fb"

Type OpaquePointer As Any Ptr

Private Function ReturnAnyPointer() As Any Ptr ' EXPECT: FBL-API-006
    Return 0
End Function

Private Sub AcceptAnyPointer( _
    ByVal pointerValue As Any Ptr) ' EXPECT: FBL-API-006
    If pointerValue <> 0 Then Print "pointer"
End Sub

Private Sub ReplaceAnyPointer( _
    ByRef pointerValue As Any Ptr) ' EXPECT: FBL-API-006
    pointerValue = 0
End Sub

Private Sub AcceptOpaqueAlias( _
    ByVal pointerValue As OpaquePointer) ' EXPECT: FBL-API-006
    If pointerValue <> 0 Then Print "alias"
End Sub

Private Function ReturnMultipleAnyPointers( _
    ByVal firstPointer As Any Ptr, _
    ByVal secondPointer As Any Ptr) As Any Ptr ' EXPECT: FBL-API-006
    If firstPointer <> 0 Then Return firstPointer
    Return secondPointer
End Function

Private Sub AcceptTypedPointer(ByVal pointerValue As Long Ptr)
    If pointerValue <> 0 Then Print *pointerValue
End Sub

Private Sub KeepAnyPointerLocal()
    Dim pointerValue As Any Ptr
    pointerValue = 0
    If pointerValue <> 0 Then Print "local"
End Sub

Private Sub AcceptPointerArray(pointerValues() As Any Ptr)
    If UBound(pointerValues) >= LBound(pointerValues) Then _
        Print UBound(pointerValues)
End Sub

Private Function AcceptCallback( _
    ByVal callback As Function( _
        ByVal callbackContext As Any Ptr) As Integer) As Integer
    If callback <> 0 Then Return callback(0)
    Return 0
End Function

Declare Function PrototypeOnly(ByVal pointerValue As Any Ptr) As Any Ptr

Extern "c"
    Declare Function ForeignPointer(ByVal pointerValue As Any Ptr) As Any Ptr
End Extern

Function ExportedPointer(ByVal pointerValue As Any Ptr) As Any Ptr Export
    Return pointerValue
End Function

' end of test_untyped_pointer_api.bas
