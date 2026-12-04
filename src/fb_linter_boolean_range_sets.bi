' Project: fb-linter
' File: fb_linter_boolean_range_sets.bi
' Purpose: Compare selected integer and IEEE truth sets.
' Responsibilities: Bounded steps, intersection, implication and unordered values.
' This file intentionally does NOT resolve storage or parse source expressions.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BOOLEAN_RANGE_SETS_BI
#Define FB_LINTER_BOOLEAN_RANGE_SETS_BI

Type BooleanRangeConstraint
    Bounds As NumericOperandRange
    Excluded As NumericRangeValue
    HasExcluded As Integer
    IsEmpty As Integer
    ZeroHole As ULongInt
    HasUnordered As Integer
End Type

' -------------------------------------------------------------------------
' Selected integer sets
' -------------------------------------------------------------------------

' Signed magnitude keeps the most negative LongInt and the largest ULongInt
' representable. A step never crosses the selected domain or wraps a machine
' integer. Callers compare the boundary before requesting a strict step.
Private Function BooleanRangeStep(ByRef Value As NumericRangeValue, ByVal Direction As Integer, _
    ByVal ZeroHole As ULongInt = 0) As Integer
    If Value.Magnitude = 0 Then Value.NegativeValue = 0
    If (Direction > 0 AndAlso Value.NegativeValue) OrElse (Direction < 0 AndAlso Value.NegativeValue = 0) Then
        If Value.Magnitude > 0 Then
            Value.Magnitude -= 1
            If Value.Magnitude = 0 Then Value.NegativeValue = 0
        Else
            Value.Magnitude = 1: Value.NegativeValue = -1
        End If
    Else
        If Value.Magnitude = &HFFFFFFFFFFFFFFFFULL Then Return 0
        Value.Magnitude += 1
    End If
    ' Floating order keys collapse both zero encodings to positive zero.
    ' The unused negative-zero key cannot witness a nonempty interval.
    If ZeroHole > 0 AndAlso Value.NegativeValue = 0 AndAlso Value.Magnitude = ZeroHole Then
        If Direction > 0 Then
            Value.Magnitude += 1
        Else
            Value.Magnitude -= 1
        End If
    End If
    Return -1
End Function

Private Function BooleanRangeContains(ByRef Constraint As BooleanRangeConstraint, ByRef Value As NumericRangeValue) As Integer
    If Constraint.IsEmpty OrElse NumericRangeCompare(Value, Constraint.Bounds.Minimum) < 0 OrElse _
       NumericRangeCompare(Value, Constraint.Bounds.Maximum) > 0 Then Return 0
    If Constraint.HasExcluded AndAlso NumericRangeCompare(Value, Constraint.Excluded) = 0 Then Return 0
    Return -1
End Function

Private Sub BooleanRangeNormalize(ByRef Constraint As BooleanRangeConstraint)
    If NumericRangeCompare(Constraint.Bounds.Minimum, Constraint.Bounds.Maximum) > 0 Then Constraint.IsEmpty = -1
    If Constraint.IsEmpty OrElse Constraint.HasExcluded = 0 Then Exit Sub
    If NumericRangeCompare(Constraint.Excluded, Constraint.Bounds.Minimum) < 0 OrElse _
       NumericRangeCompare(Constraint.Excluded, Constraint.Bounds.Maximum) > 0 Then Constraint.HasExcluded = 0: Exit Sub
    If NumericRangeCompare(Constraint.Bounds.Minimum, Constraint.Bounds.Maximum) = 0 Then Constraint.IsEmpty = -1: Exit Sub
    If NumericRangeCompare(Constraint.Excluded, Constraint.Bounds.Minimum) = 0 Then
        If BooleanRangeStep(Constraint.Bounds.Minimum, 1, Constraint.ZeroHole) = 0 Then Constraint.IsEmpty = -1
        Constraint.HasExcluded = 0
    ElseIf NumericRangeCompare(Constraint.Excluded, Constraint.Bounds.Maximum) = 0 Then
        If BooleanRangeStep(Constraint.Bounds.Maximum, -1, Constraint.ZeroHole) = 0 Then Constraint.IsEmpty = -1
        Constraint.HasExcluded = 0
    End If
End Sub

Private Function BooleanRangeBuild(ByRef OperationText As String, ByRef Value As NumericRangeValue, _
    ByRef SelectedType As ConversionNumericType, ByRef Constraint As BooleanRangeConstraint) As Integer
    If SelectedType.IsFloating Then
        If SelectedType.BitWidth <> 32 AndAlso SelectedType.BitWidth <> 64 Then Return 0
        Dim As ULongInt SignBit = 1ull Shl (SelectedType.BitWidth - 1)
        Dim As ULongInt InfinityBits = &H7FF0000000000000ull
        If SelectedType.BitWidth = 32 Then InfinityBits = &H7F800000ull
        Constraint.ZeroHole = SignBit - 1
        Constraint.Bounds.Minimum.Magnitude = Not(SignBit Or InfinityBits) And NumericRangeMask(SelectedType.BitWidth)
        Constraint.Bounds.Maximum.Magnitude = SignBit Or InfinityBits
        If Value.NegativeValue OrElse NumericRangeCompare(Value, Constraint.Bounds.Minimum) < 0 OrElse _
           NumericRangeCompare(Value, Constraint.Bounds.Maximum) > 0 Then Return 0
        Constraint.HasUnordered = (OperationText = "not-equal")
    Else
        If ConversionIntegerFits(Value.Magnitude, Value.NegativeValue, SelectedType) = 0 Then Return 0
        NumericRangeForType SelectedType, Constraint.Bounds
    End If
    Select Case OperationText
    Case "equal": Constraint.Bounds.Minimum = Value: Constraint.Bounds.Maximum = Value
    Case "not-equal": Constraint.Excluded = Value: Constraint.HasExcluded = -1
    Case "greater-or-equal": Constraint.Bounds.Minimum = Value
    Case "less-or-equal": Constraint.Bounds.Maximum = Value
    Case "greater-than"
        If NumericRangeCompare(Value, Constraint.Bounds.Maximum) = 0 Then
            Constraint.IsEmpty = -1
        Else
            Constraint.Bounds.Minimum = Value
            If BooleanRangeStep(Constraint.Bounds.Minimum, 1, Constraint.ZeroHole) = 0 Then Return 0
        End If
    Case "less-than"
        If NumericRangeCompare(Value, Constraint.Bounds.Minimum) = 0 Then
            Constraint.IsEmpty = -1
        Else
            Constraint.Bounds.Maximum = Value
            If BooleanRangeStep(Constraint.Bounds.Maximum, -1, Constraint.ZeroHole) = 0 Then Return 0
        End If
    Case Else: Return 0
    End Select
    BooleanRangeNormalize Constraint
    Return -1
End Function

Private Function BooleanRangeIntersectionEmpty(ByRef LeftSet As BooleanRangeConstraint, _
    ByRef RightSet As BooleanRangeConstraint) As Integer
    If LeftSet.HasUnordered AndAlso RightSet.HasUnordered Then Return 0
    If LeftSet.IsEmpty OrElse RightSet.IsEmpty Then Return -1
    Dim As NumericRangeValue FirstValue = LeftSet.Bounds.Minimum
    Dim As NumericRangeValue LastValue = LeftSet.Bounds.Maximum
    If NumericRangeCompare(RightSet.Bounds.Minimum, FirstValue) > 0 Then FirstValue = RightSet.Bounds.Minimum
    If NumericRangeCompare(RightSet.Bounds.Maximum, LastValue) < 0 Then LastValue = RightSet.Bounds.Maximum
    If NumericRangeCompare(FirstValue, LastValue) > 0 Then Return -1
    ' Each predicate excludes at most one point. Three consecutive candidates
    ' suffice to prove a nonempty intersection, without counting huge ranges.
    For Candidate As Integer = 0 To 2
        If BooleanRangeContains(LeftSet, FirstValue) AndAlso BooleanRangeContains(RightSet, FirstValue) Then Return 0
        If NumericRangeCompare(FirstValue, LastValue) = 0 Then Return -1
        If BooleanRangeStep(FirstValue, 1, LeftSet.ZeroHole) = 0 Then Return 0
    Next Candidate
    Return 0
End Function

Private Function BooleanRangeImplies(ByRef SourceSet As BooleanRangeConstraint, _
    ByRef TargetSet As BooleanRangeConstraint) As Integer
    If SourceSet.IsEmpty OrElse TargetSet.IsEmpty Then Return 0
    If SourceSet.HasUnordered AndAlso TargetSet.HasUnordered = 0 Then Return 0
    If NumericRangeCompare(SourceSet.Bounds.Minimum, TargetSet.Bounds.Minimum) < 0 OrElse _
       NumericRangeCompare(SourceSet.Bounds.Maximum, TargetSet.Bounds.Maximum) > 0 Then Return 0
    If TargetSet.HasExcluded AndAlso BooleanRangeContains(SourceSet, TargetSet.Excluded) Then Return 0
    Return -1
End Function


#EndIf
' end of fb_linter_boolean_range_sets.bi
