' Project: fb-linter easily-swappable parameter qualification
' File: easily_swappable_boundaries.bas
' Purpose: Exercise FBL-API-001 type, range, name and body-use boundaries.
' Responsibilities: Positive findings and conservative suppression controls.
' This file intentionally does NOT contain:
'     - implementation-specific model edits
' Targets: FreeBASIC dialect on Win64, Win32 and Linux semantic targets.
' Module API: Private qualification fixture; no reusable interface.

#Lang "fb"

Type BoundaryPoint
    Value As Integer
    Declare Function ReadValue() As Integer
End Type

Function BoundaryPoint.ReadValue() As Integer
    Return Value
End Function

Private Sub Consume(ByVal Value As Integer, ByVal Tag As Integer)
    Dim As Integer CombinedValue = Value + Tag
    Print CombinedValue
End Sub

Private Sub ExactPair(ByVal SourceCount As Integer, ByVal DestinationCount As Integer) ' EXPECT: FBL-API-001
End Sub

Private Sub OrdinalPair(ByVal Arg1 As Integer, ByVal Arg2 As Integer) ' EXPECT: FBL-API-001
End Sub

Private Sub ConvertiblePair(ByVal CountValue As Integer, ByVal LimitValue As LongInt) ' EXPECT: FBL-API-001
End Sub

Private Sub ThreeValueRange(ByVal RedValue As Integer, ByVal GreenValue As Integer, _ ' EXPECT: FBL-API-001
    ByVal BlueValue As Integer)
End Sub

Private Sub PointerPair(ByVal ReadPointer As Integer Ptr, ByVal WritePointer As Integer Ptr) ' EXPECT: FBL-API-001
End Sub

Private Sub AggregatePair(ByVal StartPoint As BoundaryPoint, ByVal FinishPoint As BoundaryPoint) ' EXPECT: FBL-API-001
End Sub

Private Sub MultilinePair( _
    ByVal BeforeValue As Integer, _ ' EXPECT: FBL-API-001
    ByVal AfterValue As Integer _
)
End Sub

Private Function SameExpression(ByVal Horizontal As Integer, ByVal Vertical As Integer) As Integer
    Return Horizontal * Vertical
End Function

Private Sub SameCalleeSlot(ByVal OriginalValue As Integer, ByVal ReplacementValue As Integer)
    Consume OriginalValue, 1
    Consume ReplacementValue, 2
End Sub

Private Sub SameField(ByVal LeftPoint As BoundaryPoint, ByVal RightPoint As BoundaryPoint)
    Dim As Integer LeftValue = LeftPoint.Value
    Dim As Integer RightValue = RightPoint.Value
    Print LeftValue; RightValue
End Sub

Private Sub SameMethod(ByRef LeftPoint As BoundaryPoint, ByRef RightPoint As BoundaryPoint)
    Dim As Integer LeftValue = LeftPoint.ReadValue()
    Dim As Integer RightValue = RightPoint.ReadValue()
    Print LeftValue; RightValue
End Sub

Private Function SeparateReturns(ByVal PreferredValue As Integer, ByVal FallbackValue As Integer, _
    ByVal UsePreferred As Boolean) As Integer
    If UsePreferred Then Return PreferredValue
    Return FallbackValue
End Function

Private Sub OrderedNames(ByVal Text1 As Integer, ByVal Text2 As Integer)
End Sub

Private Sub ConventionalPair(ByVal Lhs As Integer, ByVal Rhs As Integer)
End Sub

Private Sub BooleanPair(ByVal EnableRead As Boolean, ByVal EnableWrite As Boolean)
End Sub

Private Sub DistinctAliases(ByRef SmallValue As Integer, ByRef LargeValue As LongInt)
End Sub

Private Sub IncompatiblePair(ByVal TextValue As String, ByVal NumericValue As Integer)
End Sub

Private Sub ArrayPair(FirstArray() As Integer, SecondArray() As Integer)
End Sub

Private Sub OpaqueBody(ByVal NorthValue As Integer, ByVal SouthValue As Integer)
    Asm nop
End Sub

Declare Sub PrototypeOnly(ByVal AlphaValue As Integer, ByVal OmegaValue As Integer)

' end of easily_swappable_boundaries.bas
