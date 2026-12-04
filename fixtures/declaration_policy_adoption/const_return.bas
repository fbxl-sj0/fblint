' Project: fb-linter returned qualifier qualification
' File: const_return.bas
' Purpose: Exercise native result qualifiers separately from receiver/pointee Const.
' Responsibilities: Scalar, aggregate, pointer, ByRef, prototype and override cases.
' This file intentionally does NOT call inspection procedures or edit signatures.
Type NumberAlias As Const Long
Type PointerAlias As Long Const Ptr
Type RecordValue
    Value As Long
End Type
Type SpecialValue
    Value As Long
    Declare Property ReadValue() As Const Long
    Declare Operator Cast() As Const Long
End Type
Property SpecialValue.ReadValue() As Const Long ' CONST-RETURN: ReadValue
    Return 1
End Property
Operator SpecialValue.Cast() As Const Long ' CONST-RETURN: Operator
    Return 2
End Operator
Function ScalarValue() As Const Long ' CONST-RETURN: ScalarValue
    Return 1
End Function
Function AliasValue() As NumberAlias ' CONST-RETURN: AliasValue
    Return 2
End Function
Function AggregateValue() As Const RecordValue ' CONST-RETURN: AggregateValue
    Return Type<RecordValue>(3)
End Function
Function TopPointer() As Long Const Ptr ' CONST-RETURN: TopPointer
    Return 0
End Function
Function AliasPointer() As PointerAlias ' CONST-RETURN: AliasPointer
    Return 0
End Function
Function DeepTopPointer() As Long Ptr Const Ptr ' CONST-RETURN: DeepTopPointer
    Return 0
End Function
Function BothPointer() As Const Long Const Ptr ' CONST-RETURN: BothPointer
    Return 0
End Function
Function PointeeOnly() As Const Long Ptr
    Return 0
End Function
Function DeepPointeeOnly() As Long Const Ptr Ptr
    Return 0
End Function
Dim Shared As Long SharedValue
Function ReferencedValue() ByRef As Const Long
    Return SharedValue
End Function
Declare Function DeclaredValue() As Const Long
Function DeclaredValue() As Const Long ' CONST-RETURN: DeclaredValue
    Return 1
End Function
Declare Function ExternalValue() As Const Long
Type BaseValue Extends Object
    Declare Virtual Function VirtualValue() As Const Long
    Declare Abstract Function AbstractValue() As Const Long ' CONST-RETURN: AbstractValue
    Declare Const Function ConstReceiver() As Long
End Type
Function BaseValue.VirtualValue() As Const Long ' CONST-RETURN: VirtualValue
    Return 1
End Function
Const Function BaseValue.ConstReceiver() As Long
    Return 2
End Function
Type DerivedValue Extends BaseValue
    Declare Function VirtualValue() As Const Long Override
    Declare Function AbstractValue() As Const Long Override
End Type
Function DerivedValue.VirtualValue() As Const Long
    Return 3
End Function
Function DerivedValue.AbstractValue() As Const Long
    Return 4
End Function
#Define MakeResult(Identifier) Function Identifier() As Const Long : Return 1 : End Function
#Define NestedResult(Identifier) MakeResult(Identifier)
MakeResult(MacroValue) ' CONST-RETURN-MACRO: MakeResult
NestedResult(NestedValue) ' CONST-RETURN-MACRO: NestedResult
Type Callback As Function() As Const Long
Type MacroCast
    Value As Long
    Declare Operator Cast() As Const Long
End Type
#Define MakeCastDefinition Operator MacroCast.Cast() As Const Long : Return 1 : End Operator
MakeCastDefinition ' CONST-RETURN-MACRO: MakeCastDefinition
#Define FinishResult End Function
Function EndMacroValue() As Const Long ' CONST-RETURN-END-MACRO: EndMacroValue
    Return 1
FinishResult
#Define ConstResultType Const Long
Function TypeMacroValue() As ConstResultType ' CONST-RETURN: TypeMacroValue
    Return 1
End Function
' end of const_return.bas
