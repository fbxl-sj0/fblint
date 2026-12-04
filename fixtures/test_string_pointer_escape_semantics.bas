' Project: fb-linter semantic fixtures
' File: test_string_pointer_escape_semantics.bas
' Purpose: Verify retained character pointers against compiler storage lifetime.
' Responsibilities: Temporaries, aliases, fixed storage, fields and caller-owned inputs.
' This file intentionally does NOT execute dangling pointer operations.

Type CharacterHolder
    characterPointer As ZString Ptr
End Type
Type TemporaryCarrier
    textValue As String
End Type
Dim Shared sharedHolder As CharacterHolder
Dim Shared stableText As String
Extern globalPointer As ZString Ptr
Declare Sub ImmediateRead(ByVal value As ZString Ptr)

Function CarrierResult() As TemporaryCarrier
    Dim result As TemporaryCarrier
    result.textValue = "contents"
    Return result
End Function

Sub RetainedTemporary()
    Dim p As ZString Ptr = StrPtr(CarrierResult().textValue) ' EXPECT: FBL427
    Print p
End Sub

Function TemporaryReturn() As ZString Ptr
    Return StrPtr(CarrierResult().textValue) + 1 ' EXPECT: FBL427
End Function

Sub TemporaryField()
    sharedHolder.characterPointer = StrPtr(CarrierResult().textValue) ' EXPECT: FBL427
End Sub

Function LocalReturn() As ZString Ptr
    Dim owner As String = "contents"
    Return StrPtr(owner) ' EXPECT: FBL427
End Function

Function FixedReturn() As ZString Ptr
    Dim owner As String * 32 = "contents"
    Return StrPtr(owner) ' EXPECT: FBL427
End Function

Function WideReturn() As WString Ptr
    Dim owner As WString * 32 = "contents"
    Return StrPtr(owner) ' EXPECT: FBL427
End Function

Function LocalAliasReturn() As ZString Ptr
    Dim owner As String = "contents"
    Dim characterPointer As ZString Ptr = StrPtr(owner)
    Return characterPointer ' EXPECT: FBL427
End Function

Function LocalAliasChain() As ZString Ptr
    Dim owner As String = "contents"
    Dim firstPointer As ZString Ptr = StrPtr(owner)
    Dim secondPointer As ZString Ptr = firstPointer
    Return secondPointer ' EXPECT: FBL427
End Function

Function OverwrittenAlias() As ZString Ptr
    Dim owner As String = "contents"
    Dim characterPointer As ZString Ptr = StrPtr(owner)
    characterPointer = StrPtr(stableText)
    Return characterPointer
End Function

Function BranchAlias(ByVal chooseLocal As Boolean) As ZString Ptr
    Dim owner As String = "contents"
    Dim characterPointer As ZString Ptr = StrPtr(stableText)
    If chooseLocal Then characterPointer = StrPtr(owner)
    Return characterPointer ' EXPECT: FBL427
End Function

Function LoopAlias(ByVal repeatCount As Integer) As ZString Ptr
    Dim owner As String = "contents"
    Dim characterPointer As ZString Ptr = StrPtr(stableText)
    Do While repeatCount > 0
        characterPointer = StrPtr(owner)
        repeatCount -= 1
    Loop
    Return characterPointer ' EXPECT: FBL427
End Function

Function ConditionalAlias(ByVal chooseLocal As Boolean) As ZString Ptr
    Dim owner As String = "contents"
    Dim characterPointer As ZString Ptr = _
        IIf(chooseLocal, StrPtr(owner), StrPtr(stableText))
    Return characterPointer ' EXPECT: FBL427
End Function

Function ConstantSafeAlias() As ZString Ptr
    Dim owner As String = "contents"
    Dim characterPointer As ZString Ptr = _
        IIf(False, StrPtr(owner), StrPtr(stableText))
    Return characterPointer
End Function

Sub LongerObject()
    Dim owner As String = "contents"
    sharedHolder.characterPointer = StrPtr(owner) ' EXPECT: FBL427
End Sub

Sub GlobalStorage()
    Dim owner As String = "contents"
    globalPointer = StrPtr(owner) ' EXPECT: FBL427
End Sub

Sub GlobalAliasStorage()
    Dim owner As String = "contents"
    Dim characterPointer As ZString Ptr = StrPtr(owner)
    globalPointer = characterPointer ' EXPECT: FBL427
End Sub

Sub CallerOutputStorage(ByRef destination As ZString Ptr)
    Dim owner As String = "contents"
    destination = StrPtr(owner) ' EXPECT: FBL427
End Sub

Sub CallerAliasOutputStorage(ByRef destination As ZString Ptr)
    Dim owner As String = "contents"
    Dim characterPointer As ZString Ptr = StrPtr(owner)
    destination = characterPointer ' EXPECT: FBL427
End Sub

Sub CallerIndirectStorage(ByVal destination As ZString Ptr Ptr)
    Dim owner As String = "contents"
    *destination = StrPtr(owner) ' EXPECT: FBL427
End Sub

Sub CallerOwnedOutput(ByRef destination As ZString Ptr, ByRef owner As String)
    destination = StrPtr(owner)
End Sub

Sub OuterStorage()
    Dim p As ZString Ptr
    Scope
        Dim owner As String = "contents"
        p = StrPtr(owner) ' EXPECT: FBL427
    End Scope
    Print p
End Sub

Sub SameScopeStorage()
    Dim owner As String = "contents"
    Dim holder As CharacterHolder
    holder.characterPointer = StrPtr(owner)
    Print holder.characterPointer
End Sub

Sub SameScopeAliasStorage()
    Dim owner As String = "contents"
    Dim holder As CharacterHolder
    Dim characterPointer As ZString Ptr = StrPtr(owner)
    holder.characterPointer = characterPointer
    Print holder.characterPointer
End Sub

Function StaticReturn() As ZString Ptr
    Static owner As String
    Return StrPtr(owner)
End Function

Function SharedReturn() As ZString Ptr
    Return StrPtr(stableText)
End Function

Function CallerStorage(ByRef owner As String) As ZString Ptr
    Return StrPtr(owner)
End Function

Sub ImmediateConsumption()
    ImmediateRead(StrPtr(CarrierResult().textValue))
    Print StrPtr(CarrierResult().textValue)
    Print *StrPtr(CarrierResult().textValue)
    Print SizeOf(StrPtr(CarrierResult().textValue))
End Sub

' end of test_string_pointer_escape_semantics.bas
