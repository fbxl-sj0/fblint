' Project: fb-linter Const alias qualification
' File: const_alias.bas
' Purpose: Separate Const pointer typedefs from Const pointees and other types.
' Responsibilities: Exact declaration sites, qualifiers, macros and quiet controls.
' This file intentionally does NOT execute the inspection procedures.
Type IntegerPointer As Integer Ptr
Type SecondPointer As IntegerPointer
Type FrozenPointer As Const IntegerPointer
Type ReadOnlyPointer As Const Integer Ptr
Type PointerToPointer As Integer Ptr Ptr
Type ProtectedPointerPointer As Integer Const Ptr Ptr
Type DeepProtectedPointer As Const Integer Ptr Ptr
Type CallbackPointer As Function() As Integer
Type CallbackSlot As CallbackPointer Ptr
Namespace AliasDomain
    Type IntegerPointer As Integer Ptr
End Namespace
Type ForwardPointer As LaterRecord Ptr
Type LaterRecord
    Payload As Integer
End Type
Type AliasHolder
    PointerField As Const IntegerPointer ' CONSTALIAS: PointerField
    DirectField As Integer Const Ptr
    ProtectedField As Const ReadOnlyPointer
    CallbackField As Const CallbackPointer
    PointerArray(0 To 1) As Const IntegerPointer
End Type
Extern ExternalValue As Integer Const Ptr
Extern ExternalValue As Const IntegerPointer ' CONSTALIAS: ExternalValue
#Define PointerAlias IntegerPointer
#Define MakeConst(NameValue) Dim As Const IntegerPointer NameValue = 0
#Define MakeGenerated() Dim As Const IntegerPointer GeneratedPointer = 0
#Define MakePrototype() Declare Sub GeneratedPrototype(ByVal As Const IntegerPointer)
MakePrototype() ' CONSTALIAS: MakePrototype
#Define NestedGenerated() MakeGenerated()
Declare Sub Unnamed(ByVal As Const IntegerPointer) ' CONSTALIAS: ByVal
Sub InspectAlias( _
    ByVal Value As Const IntegerPointer, _ ' CONSTALIAS: Value
    ByRef RefValue As Const IntegerPointer) ' CONSTALIAS: RefValue
    *Value = 1
    *RefValue = 2
    Dim As Const ForwardPointer ForwardValue = 0 ' CONSTALIAS: ForwardValue
    Dim As Const IntegerPointer LocalValue = 0 ' CONSTALIAS: LocalValue
    Dim As Const SecondPointer ChainedValue = 0 ' CONSTALIAS: ChainedValue
    Dim As FrozenPointer ImplicitConst = 0 ' CONSTALIAS: ImplicitConst
    Dim As Const DeepProtectedPointer DeepValue = 0 ' CONSTALIAS: DeepValue
    Dim As Const ProtectedPointerPointer ImmediateProtected = 0
    Dim As Const PointerToPointer NestedValue = 0 ' CONSTALIAS: NestedValue
    Dim As Const AliasDomain.IntegerPointer QualifiedValue = 0 ' CONSTALIAS: QualifiedValue
    Dim As Const PointerAlias MacroType = 0 ' CONSTALIAS: MacroType
    Dim As Const IntegerPointer FirstValue = 0, SecondValue = 0 ' CONSTALIAS: FirstValue,SecondValue
    Const NamedPointer As IntegerPointer = CPtr(IntegerPointer, 0) ' CONSTALIAS: NamedPointer
    MakeConst(MacroName) ' CONSTALIAS: MakeConst
    Scope
        MakeGenerated() ' CONSTALIAS: MakeGenerated
    End Scope
    Scope
        NestedGenerated() ' CONSTALIAS: NestedGenerated
    End Scope
    Dim As IntegerPointer PlainValue = 0
    Dim As Const Integer Ptr DirectValue = 0
    Dim As Integer Const Ptr DirectConstPointer = 0
    Dim As Const ReadOnlyPointer ReadOnlyValue = 0
    Dim As Const CallbackPointer CallbackValue = 0
    Dim As Const CallbackSlot CallbackSlotValue = 0 ' CONSTALIAS: CallbackSlotValue
    Dim As Const IntegerPointer Values(0 To 1) = {0, 0}
    Dim As Const IntegerPointer Ptr ExtraPointer = 0
    Dim As IntegerPointer Const Ptr OuterPointer = 0
    Dim As IntegerPointer CastValue = Cast(Const IntegerPointer, 0)
End Sub
Sub ArrayParameter(InputValues() As IntegerPointer)
End Sub
Function ReturnAlias() As Const IntegerPointer
    Return 0
End Function
' end of const_alias.bas
