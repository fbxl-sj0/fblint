' Project: fb-linter property result controls
' File: test_property_result.bas
' Purpose: Separate missing getter results from explicit result and stub bodies.
' Responsibilities: Compiler-owned getter, setter, return, assignment and exit facts.
' This file intentionally does NOT execute terminating or incomplete getters.
#lang "fb"
Type GetterExamples
    touched As Long
    Declare Property Missing() As Long
    Declare Property OnlyExit() As Long
    Declare Property CallsReturningHelper() As Long
    Declare Property DirectReturn() As Long
    Declare Property AssignedResult() As Long
    Declare Property ConditionalResult() As Long
    Declare Property ZeroReturn() As Long
    Declare Property TerminationOnly() As Long
    Declare Property ErrorOnly() As Long
    Declare Property EmptyStub() As Long
    Declare Property InlineResult() As Long
    Declare Property ReferenceResult() ByRef As Long
    Declare Property SetterOnly(ByVal new_value As Long)
End Type

Function ReturnHelper() As Long
    Return 42
End Function

Property GetterExamples.Missing() As Long ' GETRESULT: Property
    touched += 1
End Property
Property GetterExamples.OnlyExit() As Long ' GETRESULT: Property
    touched += 1
    Exit Property
End Property
Property GetterExamples.CallsReturningHelper() As Long ' GETRESULT: Property
    Print ReturnHelper()
End Property
Property GetterExamples.DirectReturn() As Long
    Return 42
End Property
Property GetterExamples.AssignedResult() As Long
    Property = 42
End Property
Property GetterExamples.ConditionalResult() As Long
    If touched <> 0 Then Return 42
End Property
Property GetterExamples.ZeroReturn() As Long
    touched += 1
    Return 0
End Property
Property GetterExamples.TerminationOnly() As Long
    End 42
End Property
Property GetterExamples.ErrorOnly() As Long
    Error 5
End Property
Property GetterExamples.EmptyStub() As Long
    ' Intentionally unimplemented stub, like Python's pass-only method.
End Property
Property GetterExamples.InlineResult() As Long
    Asm
        nop
    End Asm
End Property
Property GetterExamples.ReferenceResult() ByRef As Long
    Return touched
End Property
Property GetterExamples.SetterOnly(ByVal new_value As Long)
    touched = new_value
End Property
' end of test_property_result.bas
