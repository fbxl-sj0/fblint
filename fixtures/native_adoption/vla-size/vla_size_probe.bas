'' Project: fb-linter VLA-size qualification
'' File: vla_size_probe.bas
'' Purpose: Exercise compiler-selected runtime dynamic-array bounds.
'' Responsibilities: Cover exact flow, joins, overflow and conservative gaps.
'' This file intentionally does NOT execute the intentionally invalid allocations.

Private Type Element
    Value As Long
    Declare Constructor()
    Declare Destructor()
End Type

Private Constructor Element()
    Value = 0
End Constructor

Private Destructor Element()
End Destructor

Private Sub ReplaceBound(ByRef Value As LongInt, ByVal Replacement As LongInt)
    Value = Replacement
End Sub

Private Sub Probe(ByVal Flag As Long, ByVal RuntimeBound As LongInt)
    Dim Values() As Long
    Dim Objects() As Element
    Dim Bytes() As UByte
    Dim Matrix() As Long
    Dim LowerBound As LongInt
    Dim UpperBound As LongInt

    LowerBound = 5
    UpperBound = 4
    ReDim Values(LowerBound To UpperBound) '' VLA: reversed-propagated

    LowerBound = -10
    UpperBound = -1
    ReDim Values(LowerBound To UpperBound)

    ReDim Values(8 To 7) '' VLA: reversed-literal
    ReDim Preserve Values(3 To 2) '' VLA: reversed-preserve
    ReDim Objects(11 To 10) '' VLA: reversed-object
    ReDim Values(0 To RuntimeBound)
    ReDim Values(0 To 0)

    LowerBound = 20
    UpperBound = 19
    LowerBound = -4
    UpperBound = 6
    ReDim Values(LowerBound To UpperBound)

    If Flag Then
        LowerBound = 30
    Else
        LowerBound = 30
    End If
    UpperBound = 29
    ReDim Values(LowerBound To UpperBound) '' VLA: reversed-join

    If Flag Then
        LowerBound = 40
    Else
        LowerBound = -40
    End If
    UpperBound = 39
    ReDim Values(LowerBound To UpperBound)

    LowerBound = 50
    ReplaceBound LowerBound, RuntimeBound
    UpperBound = 49
    ReDim Values(LowerBound To UpperBound)

    LowerBound = 60
    ReDim Values(LowerBound To LowerBound - 1) '' VLA: reversed-arithmetic
    ReDim Matrix(0 To 3, 9 To 8) '' VLA: reversed-dimension-2

    Dim Huge As LongInt = &h7fffffffffffffffll
    ReDim Values(0 To Huge) '' VLA: byte-size-overflow

    Dim Span As LongInt = 4294967295ll
    ReDim Matrix(0 To Span, 0 To Span) '' VLA: product-overflow

    Dim Minimum As LongInt = CLngInt(&h8000000000000000ull)
    ReDim Bytes(Minimum To Huge) '' VLA: element-count-overflow
End Sub

Probe 1, 12

'' end of vla_size_probe.bas
