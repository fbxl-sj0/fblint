' Project: fb-linter regression fixtures
' File: test_null_pointer_flow_semantics.bas
' Purpose: Exercise compiler-owned null pointer dereference and arithmetic flow.
' Responsibilities: Cover guards, joins, loops, zero offsets and escapes.
' This file intentionally does NOT execute its deliberately unsafe procedures.
#Lang "fb"

Sub ConsumePointer(ByVal Value As Any Ptr)
End Sub

Sub RewritePointer(ByRef Value As Integer Ptr)
    Value = 0
End Sub

Function UnknownPointer() As Integer Ptr
    Return CPtr(Integer Ptr, 0)
End Function

Sub AddRight(ByVal PointerValue As Integer Ptr, ByVal Offset As Integer)
    Dim Result As Integer Ptr = PointerValue + Offset ' EXPECT: FBL-PTR-035@+
    ConsumePointer Result
End Sub

Sub AddLeft(ByVal PointerValue As Integer Ptr, ByVal Offset As Integer)
    Dim Result As Integer Ptr = Offset + PointerValue ' EXPECT: FBL-PTR-035@+
    ConsumePointer Result
End Sub

Sub SubtractOffset(ByVal PointerValue As Integer Ptr, ByVal Offset As Integer)
    Dim Result As Integer Ptr = PointerValue - Offset ' EXPECT: FBL-PTR-035@-
    ConsumePointer Result
End Sub

Sub DefaultNull(ByVal Offset As Integer)
    Dim PointerValue As Integer Ptr
    Dim Result As Integer Ptr = PointerValue + Offset ' EXPECT: FBL-PTR-035@+
    ConsumePointer Result
End Sub

Sub ExplicitNull()
    Dim PointerValue As Integer Ptr = 0
    Dim Result As Integer Ptr = PointerValue + 1 ' EXPECT: FBL-PTR-035@+
    ConsumePointer Result
End Sub

Sub NullBranch(ByVal PointerValue As Integer Ptr, ByVal Offset As Integer)
    If PointerValue <> 0 Then Exit Sub
    Dim Result As Integer Ptr = PointerValue + Offset ' EXPECT: FBL-PTR-035@+
    ConsumePointer Result
End Sub

Sub BranchJoin(ByVal ChooseNull As Integer, ByVal Offset As Integer)
    Dim Value As Integer
    Dim PointerValue As Integer Ptr = @Value
    If ChooseNull Then PointerValue = 0
    Dim Result As Integer Ptr = PointerValue + Offset ' EXPECT: FBL-PTR-035@+
    ConsumePointer Result
End Sub

Sub CompoundOffset(ByVal PointerValue As Integer Ptr, ByVal Offset As Integer)
    PointerValue += Offset ' EXPECT: FBL-PTR-035@+=
    ConsumePointer PointerValue
End Sub

Sub AllocationOffset()
    Dim PointerValue As Integer Ptr = Allocate(SizeOf(Integer) * 2)
    Dim Result As Integer Ptr = PointerValue + 1 ' EXPECT: FBL-PTR-035@+
    Deallocate PointerValue
    ConsumePointer Result
End Sub

Sub AnyPointerOffset(ByVal PointerValue As Any Ptr, ByVal Offset As Integer)
    Dim Result As Any Ptr = PointerValue + Offset ' EXPECT: FBL-PTR-035@+
    ConsumePointer Result
End Sub

Sub ConditionalOffset(ByVal ChooseValue As Integer, _
                      ByVal PointerValue As Integer Ptr, _
                      ByVal Offset As Integer)
    Dim Value As Integer
    Dim Result As Integer Ptr = IIf(ChooseValue, PointerValue + Offset, @Value) ' EXPECT: FBL-PTR-035@+
    ConsumePointer Result
End Sub

Sub LoopJoin(ByVal RepeatLoop As Integer, ByVal Offset As Integer)
    Dim Value As Integer
    Dim PointerValue As Integer Ptr = @Value
    Do
        Dim Result As Integer Ptr = PointerValue + Offset ' EXPECT: FBL-PTR-035@+
        ConsumePointer Result
        PointerValue = 0
    Loop While RepeatLoop
End Sub

Sub NullDereference(ByVal PointerValue As Integer Ptr)
    Print *PointerValue ' EXPECT: FBL-PTR-001
End Sub

Sub NullIndex(ByVal PointerValue As Integer Ptr, ByVal Index As Integer)
    Print PointerValue[Index] ' EXPECT: FBL-PTR-001
End Sub

Sub AllocationDereference()
    Dim PointerValue As Integer Ptr = Allocate(SizeOf(Integer))
    Print *PointerValue ' EXPECT: FBL-PTR-002
    Deallocate PointerValue
End Sub

Sub CheckedPointer(ByVal PointerValue As Integer Ptr, ByVal Offset As Integer)
    If PointerValue = 0 Then Exit Sub
    Dim Result As Integer Ptr = PointerValue + Offset
    Print *PointerValue
    ConsumePointer Result
End Sub

Sub ZeroOffsets(ByVal PointerValue As Integer Ptr)
    Dim AddedRight As Integer Ptr = PointerValue + 0
    Dim AddedLeft As Integer Ptr = 0 + PointerValue
    Dim Subtracted As Integer Ptr = PointerValue - 0
    ConsumePointer AddedRight
    ConsumePointer AddedLeft
    ConsumePointer Subtracted
End Sub

Sub FoldedZeroOffsets(ByVal PointerValue As Integer Ptr)
    Const ZeroOffset As Integer = 0
    Dim NamedZero As Integer Ptr = PointerValue + ZeroOffset
    Dim FoldedZero As Integer Ptr = PointerValue + (2 - 2)
    ConsumePointer NamedZero
    ConsumePointer FoldedZero
End Sub

Sub KnownAddress(ByVal Offset As Integer)
    Dim Value As Integer
    Dim PointerValue As Integer Ptr = @Value
    Dim Result As Integer Ptr = PointerValue + Offset
    ConsumePointer Result
End Sub

Sub CheckedAlias(ByVal PointerValue As Integer Ptr, ByVal Offset As Integer)
    If PointerValue = 0 Then Exit Sub
    Dim AliasValue As Integer Ptr = PointerValue
    Dim Result As Integer Ptr = AliasValue + Offset
    ConsumePointer Result
End Sub

Sub CheckedSelfAssignment(ByVal PointerValue As Integer Ptr, ByVal Offset As Integer)
    If PointerValue = 0 Then Exit Sub
    PointerValue = PointerValue
    Dim Result As Integer Ptr = PointerValue + Offset
    ConsumePointer Result
End Sub

Sub PointerDistance()
    Dim LeftValue As Integer
    Dim RightValue As Integer
    Dim LeftPointer As Integer Ptr = @LeftValue
    Dim RightPointer As Integer Ptr = @RightValue
    Dim Distance As Integer = LeftPointer - RightPointer
    ConsumePointer CPtr(Any Ptr, Distance)
End Sub

Sub NullPointerDistance()
    Dim LeftPointer As Integer Ptr
    Dim RightPointer As Integer Ptr
    Dim Distance As Integer = LeftPointer - RightPointer
    ConsumePointer CPtr(Any Ptr, Distance)
End Sub

Sub MixedPointerDistance()
    Dim Value As Integer
    Dim NullPointer As Integer Ptr
    Dim KnownPointer As Integer Ptr = @Value
    Dim Distance As Integer = NullPointer - KnownPointer
    ConsumePointer CPtr(Any Ptr, Distance)
End Sub

Type PointerContainer
    Value As Integer Ptr
End Type

Sub AggregateBases(ByRef Container As PointerContainer, ByVal Offset As Integer)
    Dim PointerValues(0 To 0) As Integer Ptr
    Dim FieldResult As Integer Ptr = Container.Value + Offset
    Dim ArrayResult As Integer Ptr = PointerValues(0) + Offset
    ConsumePointer FieldResult
    ConsumePointer ArrayResult
End Sub

Sub ReferenceEscape(ByRef PointerValue As Integer Ptr, ByVal Offset As Integer)
    Dim Result As Integer Ptr = PointerValue + Offset
    ConsumePointer Result
End Sub

Sub CallEscape(ByVal Offset As Integer)
    Dim PointerValue As Integer Ptr
    RewritePointer PointerValue
    Dim Result As Integer Ptr = PointerValue + Offset
    ConsumePointer Result
End Sub

Sub DeadArithmetic(ByVal PointerValue As Integer Ptr, ByVal Offset As Integer)
    Exit Sub
    Dim Result As Integer Ptr = PointerValue + Offset
    ConsumePointer Result
End Sub

Sub DeadIIfArm(ByVal PointerValue As Integer Ptr)
    Dim Value As Integer
    Dim Result As Integer Ptr = IIf(0, PointerValue + 1, @Value)
    ConsumePointer Result
End Sub

Sub UnknownCallResult(ByVal Offset As Integer)
    Dim Result As Integer Ptr = UnknownPointer() + Offset
    ConsumePointer Result
End Sub

Sub StoredUnknownCallResult(ByVal Offset As Integer)
    Dim PointerValue As Integer Ptr = UnknownPointer()
    Dim Result As Integer Ptr = PointerValue + Offset
    ConsumePointer Result
End Sub

' end of test_null_pointer_flow_semantics.bas
