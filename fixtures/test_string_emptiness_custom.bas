' Project: fb-linter native string emptiness tests
' File: test_string_emptiness_custom.bas
' Purpose: Keep arbitrary overloaded LEN contracts outside built-in cardinality.
' Responsibilities: Negative custom lengths and string-like user types.
' This file intentionally does NOT assert an IsEmpty contract from method names.
#Lang "fb"
Type CustomLength
    ReportedLength As Integer
End Type
Operator Len(ByRef Value As Const CustomLength) As Integer
    Return Value.ReportedLength
End Operator
Type CustomText Extends ZString
    Content As ZString * 16
    ReportedLength As Integer
    Declare Operator Cast() ByRef As ZString
End Type
Operator CustomText.Cast() ByRef As ZString
    Return *Cast(ZString Ptr, @This.Content)
End Operator
Operator Len(ByRef Value As Const CustomText) As Integer
    Return Value.ReportedLength
End Operator
Dim As CustomLength SizeValue
Dim As CustomText TextValue
SizeValue.ReportedLength = -1: TextValue.ReportedLength = -1
Print Len(SizeValue) = 0, Len(SizeValue) > 0
Print Len(TextValue) = 0, Len(TextValue) >= 1
' end of test_string_emptiness_custom.bas
