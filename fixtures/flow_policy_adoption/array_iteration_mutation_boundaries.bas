' Project: fb-linter array iteration mutation qualification
' File: array_iteration_mutation_boundaries.bas
' Purpose: Exercise exact dynamic-array mutation during bound-dependent FOR loops.
' Responsibilities: Positive, negative, nested, macro, array-kind and rank cases.
' This file intentionally does NOT use source-name matching or collection emulation.

Type TrackedValue
    Payload As String
End Type

#Macro ResizeDuringTraversal(Storage)
    ReDim Preserve Storage(0 To 9)
#EndMacro

Sub CheckNumericArrays()
    Dim As Integer Values(), OtherValues(), Matrix()
    Dim As Integer Counter, InnerCounter
    ReDim Values(0 To 6)
    ReDim OtherValues(0 To 6)
    ReDim Matrix(0 To 2, 0 To 2)

    For Counter = LBound(Values) To 4
        ReDim Preserve Values(0 To 5) ' EXPECT: FBL-ARR-015 lower bound
    Next Counter

    For Counter = 0 To UBound(Values)
        ReDim Values(0 To 4) ' EXPECT: FBL-ARR-015 upper bound
    Next Counter

    For Counter = LBound(Values) + 1 To UBound(Values) - 1
        Erase Values ' EXPECT: FBL-ARR-015 nested bound expression
    Next Counter

    For Counter = LBound(Values) To UBound(Values)
        ReDim Preserve OtherValues(0 To 5)
    Next Counter

    For Counter = 0 To 4
        ReDim Values(0 To 3)
    Next Counter

    For Counter = LBound(Values) To UBound(Values)
        For InnerCounter = 0 To 1
            ReDim Preserve Values(0 To 6) ' EXPECT: FBL-ARR-015 outer loop
        Next InnerCounter
    Next Counter

    For Counter = LBound(Values) To UBound(Values)
        For InnerCounter = LBound(OtherValues) To UBound(OtherValues)
            ReDim Values(0 To 2) ' EXPECT: FBL-ARR-015 outer loop through inner loop
            Erase OtherValues ' EXPECT: FBL-ARR-015 inner loop
        Next InnerCounter
    Next Counter

    For Counter = LBound(Values) To UBound(Values)
        Values(Counter) = Counter
    Next Counter

    For Counter = LBound(Values) To UBound(Values)
        Exit For
        ReDim Values(0 To 1) ' EXPECT: quiet unreachable mutation
    Next Counter

    For Counter = LBound(Matrix, 1) To UBound(Matrix, 1)
        ReDim Preserve Matrix(0 To 3, 0 To 3) ' EXPECT: FBL-ARR-015 rank two
    Next Counter

    For Counter = LBound(Values) To UBound(Values)
        ResizeDuringTraversal(Values) ' EXPECT: FBL-ARR-015 macro invocation
    Next Counter
End Sub

Sub CheckArrayKinds()
    Dim As String TextValues()
    Dim As TrackedValue Objects()
    Dim As Integer Counter
    ReDim TextValues(0 To 2)
    ReDim Objects(0 To 2)

    For Counter = LBound(TextValues) To UBound(TextValues)
        Erase TextValues ' EXPECT: FBL-ARR-015 string erase
    Next Counter

    For Counter = LBound(Objects) To UBound(Objects)
        Erase Objects ' EXPECT: FBL-ARR-015 object erase
    Next Counter
End Sub

Sub CheckParameter(Values() As Integer)
    Dim As Integer Counter
    For Counter = LBound(Values) To UBound(Values)
        ReDim Preserve Values(0 To 8) ' EXPECT: FBL-ARR-015 parameter
    Next Counter
End Sub

Sub CheckSuppression()
    Dim As Integer Values(), Counter
    ReDim Values(0 To 2)
    For Counter = LBound(Values) To UBound(Values)
        ' FB-LINTER: DISABLE-NEXT-LINE FBL-ARR-015
        ReDim Preserve Values(0 To 3) ' EXPECT: FBL-ARR-015 suppressed when enabled
    Next Counter
End Sub

CheckNumericArrays
CheckArrayKinds
CheckSuppression

' end of array_iteration_mutation_boundaries.bas
