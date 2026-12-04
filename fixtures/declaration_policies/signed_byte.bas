' Project: fb-linter signed byte qualification
' File: signed_byte.bas
' Purpose: Exercise original encoded-byte widening contexts and quiet controls.
' Responsibilities: Assignment, equality, array dimensions, casts and aliases.
' This file intentionally does NOT execute the inspection procedure.
Type NumericByte As Byte
Type NumericByteAlias As NumericByte
Namespace ByteDomain
    Type NumericByte As Byte
End Namespace
Dim Shared As NumericByte ModuleAlias
Function AliasResult() As NumericByte
    Return -1
End Function
Type ByteBox
    Value As Byte
    AliasField As NumericByte
End Type
#Define AliasType NumericByte
#Define ByteCompare(FirstValue, SecondValue) ((FirstValue) = (SecondValue))
#Define ByteAssign(OutputValue, InputValue) OutputValue = InputValue
#Define NestedByteAssign(OutputValue, InputValue) ByteAssign(OutputValue, InputValue)
Sub InspectByte(ByVal SignedValue As Byte, ByVal UnsignedValue As UByte, ByVal AliasValue As NumericByteAlias)
    Dim As Long ResultValue = SignedValue ' BYTE: Dim
    ResultValue = SignedValue ' BYTE: ResultValue
    ResultValue = CInt(SignedValue) ' BYTE: ResultValue
    ResultValue = CShort(SignedValue) ' BYTE: ResultValue
    ResultValue = CUInt(SignedValue) ' BYTE: ResultValue
    ResultValue = CUByte(SignedValue)
    ResultValue = CByte(127)
    ResultValue = CByte(-1) ' BYTE: ResultValue
    ResultValue = AliasValue ' EXCLUDE NUMERIC ' BYTE: ResultValue
    ResultValue = (SignedValue = UnsignedValue) ' COMPARISON ' BYTE: ResultValue
    ResultValue = (UnsignedValue <> SignedValue) ' COMPARISON ' BYTE: ResultValue
    ResultValue = (SignedValue = CUByte(127))
    ResultValue = (SignedValue = CUByte(128)) ' COMPARISON ' BYTE: ResultValue
    ResultValue = (CUByte(SignedValue) = UnsignedValue)
    ResultValue = (SignedValue < UnsignedValue)
    ResultValue = (SignedValue + 0)
    Dim As Long ArrayValue(0 To 255), GridValue(0 To 255, 0 To 255)
    ResultValue = ArrayValue(SignedValue) ' BYTE: ResultValue
    ResultValue = GridValue(UnsignedValue, SignedValue) ' BYTE: ResultValue
    ResultValue = ArrayValue(CUByte(SignedValue))
    ResultValue = ArrayValue(CInt(SignedValue)) ' BYTE: ResultValue
    Dim As ByteBox BoxValue
    ResultValue = BoxValue.Value ' BYTE: ResultValue
    ResultValue = ByteCompare(SignedValue, UnsignedValue) ' COMPARISON ' BYTE: ResultValue
    ByteAssign(ResultValue, SignedValue) ' BYTE: ByteAssign(ResultValue,
    NestedByteAssign(ResultValue, SignedValue) ' BYTE: NestedByteAssign(ResultValue,
    Dim As Long Ptr PointerValue = @ArrayValue(0)
    ResultValue = PointerValue[SignedValue] ' BYTE: ResultValue
    Dim DynamicValue() As Long
    ResultValue = DynamicValue(SignedValue) ' BYTE: ResultValue
    Dim As String TextValue = "encoded"
    ResultValue = TextValue[SignedValue] ' BYTE: ResultValue
    Dim As AliasType MacroAlias = -1
    ResultValue = MacroAlias ' EXCLUDE NUMERIC ' BYTE: ResultValue
    Dim As NumericByte LocalAlias = -1
    Dim As NumericByte FirstAlias = Cast(NumericByte, -1), SecondAlias = -1
    Dim As ByteDomain.NumericByte OtherAlias = -1
    ResultValue = LocalAlias ' EXCLUDE NUMERIC ' BYTE: ResultValue
    ResultValue = FirstAlias ' EXCLUDE NUMERIC ' BYTE: ResultValue
    ResultValue = SecondAlias ' EXCLUDE NUMERIC ' BYTE: ResultValue
    ResultValue = OtherAlias ' EXCLUDE DOMAIN ' BYTE: ResultValue
    ResultValue = ModuleAlias ' EXCLUDE NUMERIC ' BYTE: ResultValue
    ResultValue = AliasResult() ' EXCLUDE NUMERIC ' BYTE: ResultValue
    ResultValue = BoxValue.AliasField ' EXCLUDE NUMERIC ' BYTE: ResultValue
    ResultValue = Cast(NumericByte, -1) ' EXCLUDE NUMERIC ' BYTE: ResultValue
    Const AliasConstant As NumericByte = -1
    ResultValue = AliasConstant ' EXCLUDE NUMERIC ' BYTE: ResultValue
    Dim As NumericByte AliasArray(0 To 1)
    ResultValue = AliasArray(0) ' EXCLUDE NUMERIC ' BYTE: ResultValue
    Dim As NumericByte Ptr AliasPointer = @LocalAlias
    ResultValue = *AliasPointer ' EXCLUDE NUMERIC ' BYTE: ResultValue
    ResultValue = AliasPointer[0] ' EXCLUDE NUMERIC ' BYTE: ResultValue
    Dim As WString * 8 WideText
    Dim As ZString * 8 ZeroText
    Dim As UString UnicodeText = "encoded"
    ResultValue = WideText[SignedValue] ' BYTE: ResultValue
    ResultValue = ZeroText[SignedValue] ' BYTE: ResultValue
    ResultValue = UnicodeText[SignedValue] ' BYTE: ResultValue
    Dim As Long QueryValue = SizeOf(ArrayValue(SignedValue))
    QueryValue = SizeOf(TextValue[SignedValue])
End Sub
' end of signed_byte.bas
