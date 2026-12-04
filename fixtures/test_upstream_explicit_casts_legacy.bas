' Project: fb-linter upstream audit
' File: test_upstream_explicit_casts_legacy.bas
' Purpose: Exercise numeric cast syntax in compatibility dialects.
' Responsibilities: Native QB aliases, original typed inputs and negative controls.
' This file intentionally does NOT assume modern INTEGER width.
#lang "qb"
Sub ReviewLegacy(ByVal Value As Long)
    Dim Result As Long
    Result = CInt(Value) ' EXPECT:@CInt
    Result = CLng(Value) ' EXPECT:@CLng
    Result = CSng(Value) ' EXPECT:@CSng
    Result = CDbl(Value) ' EXPECT:@CDbl
    Result = __CByte(Value) ' EXPECT:@__CByte
    Result = __CUInt(Value) ' EXPECT:@__CUInt
    Result = __CLngInt(Value) ' EXPECT:@__CLngInt
    Result = __CSign(Value) ' EXPECT:@__CSign
    Result = __Cast(Long, Value) ' EXPECT:@__Cast
    Result = CInt<32>(Value) ' EXPECT:@CInt
    Result = Value
End Sub
' end of test_upstream_explicit_casts_legacy.bas
