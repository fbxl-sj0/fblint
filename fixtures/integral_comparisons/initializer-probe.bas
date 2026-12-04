' Project: fb-linter integer comparison tests
' File: initializer-probe.bas
' Purpose: Check non-statement expression contexts using native parser evidence.
' Responsibilities: Constants, defaults, scalar initialization and preprocessor use.
' This file intentionally does NOT infer evaluation from an emitted node.
#lang "fb"
Const ConstantResult As Integer = (CLng(CShort(3)) > 300) ' EXPECT:043=F
Dim As Integer InitializedResult = (CLng(CShort(3)) > 300) ' EXPECT:043=F
Function WithDefault(ByVal NumberValue As Integer = (CLng(CShort(3)) > 300)) As Integer ' EXPECT:043=F
    Return NumberValue
End Function
#if CLng(CShort(3)) > 300 ' EXPECT:043=F
    #error Unexpected compile-time value
#endif
Print ConstantResult, InitializedResult, WithDefault()
' end of initializer-probe.bas
