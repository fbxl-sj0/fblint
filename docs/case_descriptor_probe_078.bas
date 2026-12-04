' Project: fb-linter backend diagnosis
' File: case_descriptor_probe_078.bas
' Purpose: Isolate fixed managed-array descriptors passed through functions.
' Responsibilities: Compare native backends without linter or semantic state.
' This file intentionally does NOT allocate unbounded scratch or use globals.
Type ProbeInterval
    lowKey As String
    highKey As String
    lowInfinite As Integer
    highInfinite As Integer
    lowOpen As Integer
    highOpen As Integer
    nextIndex As LongInt
End Type
Type ProbeFrame
    nameText As String
    domainLow As ULongInt
    domainHigh As ULongInt
End Type
Sub AddBound(bounds() As ProbeInterval, ByRef count As Integer)
    Print "sink bounds"; LBound(bounds); UBound(bounds)
    bounds(count).lowKey = "low"
    bounds(count).highKey = "high"
    count += 1
End Sub
Function Numeric(ByRef frame As ProbeFrame, ByVal fact As LongInt, ByRef operation As String, _
    bounds() As ProbeInterval, ByRef count As Integer, ByVal inverse As Integer, ByRef nan As Integer) As Integer
    AddBound bounds(), count
    Return -1
End Function
Function Predicate(ByRef frame As ProbeFrame, ByVal fact As LongInt, ByRef operation As String, _
    bounds() As ProbeInterval, ByRef count As Integer, ByVal inverse As Integer, ByRef nan As Integer) As Integer
    Return Numeric(frame, fact, operation, bounds(), count, inverse, nan)
End Function
Sub Alternative(ByRef frame As ProbeFrame)
    Dim As LongInt fact = 1, rangePosition = 0
    Dim As String operation = "="
    Dim As Integer count, highCount, nan
    Dim As ProbeInterval bounds(0 To 3), highBounds(0 To 3), newBounds(0 To 15)
    Print "caller bounds"; LBound(bounds); UBound(bounds)
    If Predicate(frame, fact, IIf(rangePosition > 0, ">=", operation), bounds(), count, _
        IIf(rangePosition > 0, -1, 0), nan) = 0 Then End 1
    If count <> 1 OrElse bounds(0).lowKey <> "low" Then End 2
End Sub
Dim As ProbeFrame frame
Alternative frame
Print "descriptor control passed"
' end of case_descriptor_probe_078.bas
