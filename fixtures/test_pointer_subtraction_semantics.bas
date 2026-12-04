''
'' Project: fb-linter regression fixtures
'' File: test_pointer_subtraction_semantics.bas
'' Purpose: Exercise exact backing-object proofs for pointer subtraction.
'' Responsibilities: Definite distinct objects and conservative quiet controls.
'' This file intentionally does NOT execute any pointer-distance expression.
''

Type PointerSubtractionFixtureRecord
    LeftValue As Long
    RightValue As Long
    FirstArray(0 To 3) As Long
    SecondArray(0 To 3) As Long
End Type

Dim Shared As Long PointerSubtractionGlobalLeft
Dim Shared As Long PointerSubtractionGlobalRight

Sub PointerSubtractionConsume(ByVal Value As Integer)
End Sub

Sub PointerSubtractionReplace(ByRef Value As Long Ptr)
    Value = 0
End Sub

Function PointerSubtractionUnknown() As Long Ptr
    Return 0
End Function

#Macro POINTER_SUBTRACTION_MACRO(LeftPointer, RightPointer)
    PointerSubtractionConsume (LeftPointer) - (RightPointer)
#EndMacro

Sub PointerSubtractionDirectCases()
    Dim As Long LeftValue, RightValue
    Dim FirstArray(0 To 9) As Long
    Dim SecondArray(0 To 9) As Long
    Dim RecordValue As PointerSubtractionFixtureRecord

    PointerSubtractionConsume @LeftValue - @RightValue '' EXPECT[-]: FBL-PTR-042
    PointerSubtractionConsume @LeftValue - @LeftValue
    PointerSubtractionConsume (@LeftValue + 1) - @LeftValue
    PointerSubtractionConsume @FirstArray(8) - @FirstArray(2)
    PointerSubtractionConsume @FirstArray(8) - @SecondArray(2) '' EXPECT[-]: FBL-PTR-042
    PointerSubtractionConsume @RecordValue.LeftValue - _ '' EXPECT[-]: FBL-PTR-042
        @RecordValue.RightValue
    PointerSubtractionConsume @RecordValue.FirstArray(2) - _
        @RecordValue.FirstArray(0)
    PointerSubtractionConsume @RecordValue.FirstArray(2) - _ '' EXPECT[-]: FBL-PTR-042
        @RecordValue.SecondArray(0)
    PointerSubtractionConsume CPtr(Long Ptr, @RecordValue) - _
        @RecordValue.LeftValue
    PointerSubtractionConsume CPtr(Long Ptr, CPtr(Byte Ptr, _
        @FirstArray(1)) + SizeOf(Long)) - _ '' EXPECT[-]: FBL-PTR-042
        @SecondArray(1)
    PointerSubtractionConsume (@FirstArray(1) + 1) - _ '' EXPECT[-]: FBL-PTR-042
        @SecondArray(1)
    PointerSubtractionConsume (@LeftValue + 1) - _ '' EXPECT[-]: FBL-PTR-042
        @RightValue
    PointerSubtractionConsume CPtr(Long Ptr, CPtr(Byte Ptr, _
        @FirstArray(1)) + 1) - @FirstArray(1)
    POINTER_SUBTRACTION_MACRO(@FirstArray(4), @SecondArray(4)) '' EXPECT[POINTER_SUBTRACTION_MACRO]: FBL-PTR-042
End Sub

Sub PointerSubtractionAliasCases(ByVal Flag As Integer)
    Dim As Long FirstValue, SecondValue, ThirdValue
    Dim As Long Ptr LeftPointer, RightPointer

    LeftPointer = @FirstValue
    RightPointer = @SecondValue
    PointerSubtractionConsume LeftPointer - RightPointer '' EXPECT[-]: FBL-PTR-042

    RightPointer = @FirstValue
    PointerSubtractionConsume RightPointer - LeftPointer

    RightPointer = @SecondValue
    If Flag Then
        LeftPointer = @FirstValue
    Else
        LeftPointer = @FirstValue
    End If
    PointerSubtractionConsume LeftPointer - RightPointer '' EXPECT[-]: FBL-PTR-042

    If Flag Then
        LeftPointer = @FirstValue
    Else
        LeftPointer = @SecondValue
    End If
    PointerSubtractionConsume LeftPointer - RightPointer

    LeftPointer = @FirstValue
    RightPointer = LeftPointer
    PointerSubtractionConsume RightPointer - LeftPointer

    RightPointer = @SecondValue
    PointerSubtractionConsume (LeftPointer + 1) - _ '' EXPECT[-]: FBL-PTR-042
        RightPointer

    LeftPointer = IIf(Flag, @FirstValue, @FirstValue)
    PointerSubtractionConsume LeftPointer - RightPointer '' EXPECT[-]: FBL-PTR-042

    LeftPointer = IIf(Flag, @FirstValue, @SecondValue)
    PointerSubtractionConsume LeftPointer - RightPointer

    PointerSubtractionConsume IIf(Flag, @FirstValue, @FirstValue) - _ '' EXPECT[-]: FBL-PTR-042
        @SecondValue
    PointerSubtractionConsume IIf(Flag, @FirstValue, @SecondValue) - _
        @ThirdValue

    LeftPointer = @FirstValue
    PointerSubtractionReplace LeftPointer
    PointerSubtractionConsume LeftPointer - @SecondValue

    LeftPointer = PointerSubtractionUnknown()
    PointerSubtractionConsume LeftPointer - @SecondValue
End Sub

Sub PointerSubtractionLoopCases(ByVal Flag As Integer)
    Dim As Long FirstValue, SecondValue
    Dim As Long Ptr LeftPointer = @FirstValue
    Dim As Long Ptr RightPointer = @SecondValue

    Do While Flag <> 0
        LeftPointer = @FirstValue
        Exit Do
    Loop
    PointerSubtractionConsume LeftPointer - RightPointer '' EXPECT[-]: FBL-PTR-042

    Do While Flag <> 0
        LeftPointer = @SecondValue
        Exit Do
    Loop
    PointerSubtractionConsume LeftPointer - RightPointer

    LeftPointer = @FirstValue
    PointerSubtractionConsume LeftPointer - RightPointer '' EXPECT[-]: FBL-PTR-042
End Sub

Sub PointerSubtractionUnknownCases(ByVal LeftPointer As Long Ptr, _
    ByVal RightPointer As Long Ptr)
    Dim As Long FirstValue, SecondValue
    Dim As Long Ptr FirstHeap = New Long[4]
    Dim As Long Ptr SecondHeap = New Long[4]

    PointerSubtractionConsume LeftPointer - RightPointer
    PointerSubtractionConsume FirstHeap - SecondHeap
    PointerSubtractionConsume CPtr(Long Ptr, CInt(@FirstValue)) - _
        @SecondValue
    PointerSubtractionConsume CInt(@FirstValue) - CInt(@SecondValue)

    Delete[] FirstHeap
    Delete[] SecondHeap
End Sub

Sub PointerSubtractionGlobalCases()
    PointerSubtractionConsume @PointerSubtractionGlobalLeft - _ '' EXPECT[-]: FBL-PTR-042
        @PointerSubtractionGlobalRight
End Sub

'' Scalar normalization may create subtract nodes with no parsed EX. The
'' complete statement receipt distinguishes those nodes from written pointer
'' operations; the pointer rule must accept these ordinary arithmetic forms.
Function PointerSubtractionScalarNormalization(ByVal LeftValue As Integer, _
    ByVal MidValue As Integer, ByVal RightValue As Integer) As Integer
    Dim As Integer Result
    Result = LeftValue * MidValue - RightValue
    Result = (LeftValue * MidValue) - RightValue
    Result = LeftValue * (MidValue - RightValue)
    Return Result
End Function

'' end of test_pointer_subtraction_semantics.bas
