' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_integer_literal_pointer_casts.bas
'
' Purpose:
'
'     Check FBL-PTR-014 against nonzero integer pointer casts while keeping
'     null conversions and non-pointer casts outside the rule.
'
' Responsibilities:
'
'     - mark nonzero integer-to-pointer casts as findings
'     - provide variable, call, address, and non-pointer negative controls
'
' This file intentionally does NOT contain:
'
'     - pointer dereferences or platform-specific address use
'     - runtime behavior beyond compiling the fixture
'
Type IntegerPointer As Integer Ptr

Dim As Any Ptr zeroAny = Cast(Any Ptr, 0)
Dim As Integer Ptr octalNull = CPtr(Integer Ptr, &O0)
Dim As Any Ptr hexNull = Cast(Any Ptr, &H0)
Dim As Any Ptr binaryNull = Cast(Any Ptr, &B0)
Dim As IntegerPointer aliasNull = Cast(IntegerPointer, 1234) ' EXPECT: FBL-PTR-014 EXPECT-LINUX: FBL-PTR-014

Dim As Integer integerValue = 0
Dim As Any Ptr variableCast = Cast(Any Ptr, integerValue)
Dim As Any Ptr namedConstantCast = Cast(Any Ptr, 0 + integerValue)
Dim As Any Ptr addressCast = Cast(Any Ptr, @integerValue)
Dim As Integer integerCast = Cast(Integer, 0)
Dim As String castText = "Cast(Any Ptr, 0) CPtr(Integer Ptr, 0)"
' CPtr(Integer Ptr, 0) is comment text and is not an expression.

If zeroAny = 0 AndAlso octalNull = 0 AndAlso hexNull = 0 AndAlso _
   binaryNull = 0 AndAlso aliasNull = 0 AndAlso variableCast = 0 AndAlso _
   namedConstantCast = 0 AndAlso addressCast = 0 AndAlso integerCast = 0 AndAlso _
   Len(castText) = 0 Then
    Print "pointer cast fixture"
End If

' end of test_integer_literal_pointer_casts.bas
