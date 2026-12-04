' Project: fb-linter native byte policy controls
' File: endian_macros.bas
' Purpose: Attribute local macro byte conversions to checked invocation sites.
' Responsibilities: Duplicate operations, nested expansions and folded decoding.
' This file intentionally does NOT execute the sampled macro expansions.
#Define PackPair(Value) (MKL(Value) + MKSHORT(Value))
#Define NestedPack(Value) PackPair(Value)
#Define ForwardValue(Value) (Value)
#Define UnpackLong(Value) CVL(Value)
Print PackPair(1) ' ENDIAN: PackPair
Print NestedPack(2) ' ENDIAN: NestedPack
Print ForwardValue(MKL(3)) ' ENDIAN: ForwardValue
Print UnpackLong("ABCD") ' ENDIAN: UnpackLong
' end of endian_macros.bas
