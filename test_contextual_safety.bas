/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_contextual_safety.bas

    Purpose:

        Exercise safe forms that require nearby declaration or control-flow
        context to distinguish them from genuine lifetime and bounds defects.

    Responsibilities:

        - cover static and shared string-pointer ownership
        - cover guarded dynamic-array bounds
        - cover immediate Err checks after direct file I/O
        - cover exact-width Mid assignments and generated temporary names

    This file intentionally does NOT contain:

        - positive warning cases
        - production compiler logic
'/

#Lang "fb"

Type StableOwner
    Filename As String
End Type

' A generic in-memory record is not evidence of a serialized layout.
Type RecordType
    Value As Integer
End Type

' The caller owns the record addressed through this parameter.
Type CallerOwnedRecord
    Value As Integer
End Type

' Module boundary: this fixture owns the stable storage returned below.
Dim Shared As StableOwner SharedOwner
ReDim Shared IndexedOwners() As StableOwner
Dim Shared GlobalLoopIndex As Integer

Function SharedFilename() As ZString Ptr
    Return StrPtr(SharedOwner.Filename)
End Function

Function IndexedSharedFilename(ByVal OwnerIndex As Integer) As ZString Ptr
    Return StrPtr(IndexedOwners(OwnerIndex).Filename)
End Function

Sub ReuseGlobalLoopIndex()
    For GlobalLoopIndex = 0 To 1
        SharedOwner.Filename = Str(GlobalLoopIndex)
    Next
End Sub

Function DereferenceAddressCast(ByVal Value As Single) As Single
    Dim Bits As Long = *Cast(Long Ptr, @Value)
    Return Value - *Cast(Single Ptr, @Bits)
End Function

Function StaticOrdinal(ByVal Number As Integer) As ZString Ptr
    Static As String Text

    Text = Str(Number)
    Return StrPtr(Text)
End Function

Function CallerOwnedValue(ByVal RecordPtr As CallerOwnedRecord Ptr) As Integer Ptr
    Return @RecordPtr->Value
End Function

Sub ReadDirectFile(ByVal FileNumber As Integer, ByRef Buffer As String)
    Get #FileNumber, , Buffer
    If Err() <> 0 Then Exit Sub

    Put #FileNumber, , Buffer
    If Err() <> 0 Then Exit Sub
End Sub

Sub InspectBounds()
    Dim Values() As Integer
    Dim OneBasedValues() As Integer
    Dim As Integer FirstIndex
    Dim As Integer LastIndex

    ReDim Values(0 To 3)
    ReDim OneBasedValues(1 To 2)
    ReDim Preserve OneBasedValues(1 To 4)

    If UBound(Values) < LBound(Values) Then Exit Sub

    FirstIndex = LBound(Values)
    LastIndex = UBound(Values)
End Sub

Sub ClearPayload(ByVal Payload As Any Ptr, ByVal PayloadBytes As Integer)
    Type PayloadPrefix
        NextItem As Any Ptr
    End Type

    Clear(ByVal Payload, 0, PayloadBytes - Len(PayloadPrefix))
End Sub

Sub FillText(ByRef SourceText As String)
    Dim As String ResultText = Space(Len(SourceText))
    Dim As Integer CopyLength = Len(SourceText)

    Mid(ResultText, 1, Len( SourceText )) = SourceText
    Mid(ResultText, 1, 1) = LCase(Chr(Asc("A")))
    Mid(ResultText, 1, 1) = Left(SourceText, 1)
    Mid(ResultText, 1, CopyLength) = Left(SourceText, CopyLength)

    If Len(SourceText) > 0 AndAlso _
       Mid(SourceText, 1, 1) = "A" Then
        ResultText = SourceText
    End If

    If Len(SourceText) > 0 AndAlso _
       Mid(SourceText, 1, 1) = _
           "A" Then
        ResultText = SourceText
    End If
End Sub

Function GeneratedTempName() As String
    Return "ldopt" + HGetTempFileTag() + ".tmp"
End Function

Function GeneratedDosTempName() As String
    Return HGetDosTempFileStem("program.exe", "link options") + ".tmp"
End Function

' end of test_contextual_safety.bas
