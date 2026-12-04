' Project: fb-linter Unicode native regression
' File: test_confusable_tables.bas
' Purpose: Exercise the production lookups against separately retained oracles.
' Responsibilities: Every mapping and the complete Unicode scalar domain.
' This file intentionally does NOT replace the linter scanner or parse source.

#lang "fb"
#Include Once "fb_linter_confusable_data.bi"

Type ExpectedWordRange
    FirstPoint As ULong
    LastPoint As ULong
End Type

Sub FailLookup(ByVal CodePoint As ULong, ByRef Description As String)
    Print "Confusable lookup failed at U+"; Hex(CodePoint, 4); ": "; Description
    End 1
End Sub

Dim As Integer FileNumber = FreeFile()
Dim As String HeaderText
Dim As ULong CodePoint
Dim As ULong Representant
Dim As Integer MappingCount
If Open(Command(1) For Input As #FileNumber) <> 0 Then End 2
Line Input #FileNumber, HeaderText
Do Until Eof(FileNumber)
    Input #FileNumber, CodePoint, Representant
    If ConfusableRepresentant(CodePoint) <> Representant Then FailLookup CodePoint, "wrong representant"
    MappingCount += 1
Loop
Close #FileNumber
If MappingCount <> 1585 Then End 1
If ConfusableRepresentant(0) <> 0 OrElse ConfusableRepresentant(&H10FFFFUL) <> 0 Then End 1

ReDim ExpectedRanges(0 To 63) As ExpectedWordRange
Dim As Integer RangeCount
FileNumber = FreeFile()
If Open(Command(2) For Input As #FileNumber) <> 0 Then End 2
Line Input #FileNumber, HeaderText
Do Until Eof(FileNumber)
    If RangeCount > UBound(ExpectedRanges) Then ReDim Preserve ExpectedRanges(0 To UBound(ExpectedRanges) * 2 + 1)
    Input #FileNumber, ExpectedRanges(RangeCount).FirstPoint, ExpectedRanges(RangeCount).LastPoint
    If ExpectedRanges(RangeCount).FirstPoint > ExpectedRanges(RangeCount).LastPoint Then End 1
    RangeCount += 1
Loop
Close #FileNumber
If RangeCount <> 844 Then End 1

Dim As Integer RangeIndex
Dim As Integer ExpectedWord
For CodePoint = 0 To &H10FFFFUL
    Do While RangeIndex < RangeCount
        If CodePoint <= ExpectedRanges(RangeIndex).LastPoint Then Exit Do
        RangeIndex += 1
    Loop
    ExpectedWord = 0
    If RangeIndex < RangeCount Then
        If CodePoint >= ExpectedRanges(RangeIndex).FirstPoint Then ExpectedWord = -1
    End If
    If ConfusableWordCharacter(CodePoint) <> ExpectedWord Then FailLookup CodePoint, "wrong word category"
Next CodePoint
If ConfusableWordCharacter(&HFFFFFFFFUL) <> 0 Then End 1
Print "Native table checks passed: 1585 mappings and 1114112 Unicode code points."

' end of test_confusable_tables.bas
