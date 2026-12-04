' Project: fb-linter regression fixtures
' File: test_string_append_semantics.bas
' Purpose: Exercise native append and exact repeat proofs without running them.
' Responsibilities: Bound values, macros, reset chains and conditional writes.
' This file intentionally does NOT execute the counter-boundary example.
#lang "fb"
Type RepeatCounter As Long
Const RepeatedCount As Long = 2 + 2
#define AppendMark(destination) destination &= "m"

Sub RepeatAlias(ByRef destination As String)
    For position As RepeatCounter = 1 To RepeatedCount
        destination &= !"\x78" ' EXPECT: FBL-STR-015
    Next
End Sub

Sub RepeatMacro(ByRef destination As String)
    For position As Long = 1 To 4
        AppendMark(destination) ' EXPECT: FBL-STR-015
    Next
End Sub

Sub ConditionalReset(ByRef destination As String, ByVal resetValue As Boolean)
    For position As Long = 1 To 4
        If resetValue Then destination = ""
        destination &= "xy" ' EXPECT: FBL-STR-008
    Next
End Sub

Sub FreshRecord()
    Dim As String destination
    For position As Long = 1 To 4
        destination = Str(position)
        destination &= " ready"
        destination &= " now"
    Next
End Sub

Sub InclusiveBoundary(ByRef destination As String)
    For position As UByte = 1 To 255
        destination &= "x" ' EXPECT: FBL-STR-008
    Next
End Sub

Sub WhileAppend(ByRef destination As String, ByVal keepGoing As Boolean)
    While keepGoing
        destination = destination & "x" ' EXPECT: FBL-STR-008
        destination &= "y" ' EXPECT: FBL-STR-008
        Exit While
    Wend
End Sub

Sub InlineAppend(ByRef destination As String, ByVal addValue As Boolean)
    For position As Long = 1 To 4
        If addValue Then destination &= "x" ' EXPECT: FBL-STR-008
    Next
End Sub

Sub OutsideLoop(ByRef destination As String)
    destination &= "x"
End Sub
' end of test_string_append_semantics.bas
