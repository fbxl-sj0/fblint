' Project: fb-linter output parameter fixtures
' File: procedure_function.bas
' Purpose: Independently marked single-output and one-level forwarding cases.
' Responsibilities: Direct/conditional writes, exact formals and negative edges.
' This file intentionally does NOT execute subject procedures.
#lang "fb"

Sub DirectWrite(ByRef ResultValue As Long) ' OUTPUT: DirectWrite
    ResultValue = 42
End Sub

Sub InOutWrite(ByRef ResultValue As Long) ' OUTPUT: InOutWrite
    ResultValue += 1
End Sub

Sub ConditionalWrite(ByVal Enabled As Integer, ByRef ResultValue As Long) ' OUTPUT: ConditionalWrite
    If Enabled Then ResultValue = 42
End Sub

Sub ForwardWrite(ByRef ResultValue As Long) ' OUTPUT: ForwardWrite
    DirectWrite(ResultValue)
End Sub

Sub TwoLevels(ByRef ResultValue As Long)
    ForwardWrite(ResultValue)
End Sub

Sub ReadOnly(ByRef ResultValue As Long)
    Dim As Long OtherValue = ResultValue
End Sub

Sub MultipleOutputs(ByRef LeftValue As Long, ByRef RightValue As Long)
    LeftValue = 1: RightValue = 2
End Sub

Sub ConstInput(ByRef SourceValue As Const Long, ByRef ResultValue As Long) ' OUTPUT: ConstInput
    ResultValue = SourceValue
End Sub

Sub StringWrite(ByRef ResultValue As String) ' OUTPUT: StringWrite
    ResultValue = "result"
End Sub

Sub ForwardString(ByRef ResultValue As String) ' OUTPUT: ForwardString
    StringWrite(ResultValue)
End Sub

Sub PointerWrite(ByVal SourceValue As Long Ptr, ByRef ResultValue As Long Ptr) ' OUTPUT: PointerWrite
    ResultValue = SourceValue
End Sub

Sub ForwardPointer(ByVal SourceValue As Long Ptr, ByRef ResultValue As Long Ptr) ' OUTPUT: ForwardPointer
    PointerWrite(SourceValue, ResultValue)
End Sub

Sub PointeeWrite(ByRef ResultValue As Long Ptr)
    *ResultValue = 42
End Sub

Type RecordValue
    Value As Long
End Type

Sub FieldWrite(ByRef ResultValue As RecordValue)
    ResultValue.Value = 42
End Sub

Sub AggregateWrite(ByVal SourceValue As RecordValue, ByRef ResultValue As RecordValue) ' OUTPUT: AggregateWrite
    ResultValue = SourceValue
End Sub

Sub ForwardAggregate(ByVal SourceValue As RecordValue, ByRef ResultValue As RecordValue) ' OUTPUT: ForwardAggregate
    AggregateWrite(SourceValue, ResultValue)
End Sub

Sub CopyInput(ByVal ResultValue As Long)
    ResultValue = 42
End Sub

Function AlreadyFunction(ByRef ResultValue As Long) As Long
    ResultValue = 42
    Return ResultValue
End Function

Sub UnknownTarget(ByRef ResultValue As Long, ByVal Action As Sub(ByRef As Long))
    Action(ResultValue)
End Sub

Sub DifferentStorage(ByRef ResultValue As Long)
    Dim As Long LocalValue
    DirectWrite(LocalValue)
End Sub

Sub DescriptorOutput(ResultValues() As Long)
    ResultValues(0) = 42
End Sub

Declare Sub WithPrototype(ByRef As Long)
Sub WithPrototype(ByRef ResultValue As Long) ' OUTPUT: WithPrototype
    ResultValue = 42
End Sub

Sub FixedCallback(ByRef ResultValue As Long)
    ResultValue = 42
End Sub
Dim As Sub(ByRef As Long) Callback = @FixedCallback

Sub ForeignConvention Cdecl(ByRef ResultValue As Long)
    ResultValue = 42
End Sub

Type MemberValue
    Value As Long
    Declare Sub SetValue(ByRef As Long)
End Type
Sub MemberValue.SetValue(ByRef ResultValue As Long) ' OUTPUT: SetValue
    ResultValue = 42
End Sub

' end of procedure_function.bas
