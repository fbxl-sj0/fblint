' Project: fb-linter regression tests
' File: test_array_random_range_semantics.bas
' Purpose: Verify selected Rnd index ranges and dominant local assignments.
' Responsibilities: Floor, truncation, offsets, macros, fields and quiet controls.
' This file intentionally does NOT execute unsafe array accesses.
#lang "fb"

#define RANDOM_SLOT Int(Rnd * 52)
Const deckSize = 52
Sub ChangeIndex(ByRef slotValue As Integer)
    slotValue = 1
End Sub

Sub RandomRanges()
    Dim deck(1 To 52) As Integer
    Dim zeroDeck(0 To 51) As Integer
    Print deck(Int(Rnd * 52)) ' EXPECT: FBL-ARR-012
    Print deck(Fix(Rnd() * 53) + 1) ' EXPECT: FBL-ARR-012
    Print deck(Int(Rnd * 52) - 1) ' EXPECT: FBL-ARR-012
    Print deck(Int(Rnd * deckSize)) ' EXPECT: FBL-ARR-012
    Print deck(RANDOM_SLOT) ' EXPECT: FBL-ARR-012
    Print deck(CInt(Int(Rnd * 52))) ' EXPECT: FBL-ARR-012
    Print deck(Int(52 * Rnd)) ' EXPECT: FBL-ARR-012
    Print deck(Int(Rnd * 52) + 1)
    Print zeroDeck(Int(Rnd * 52))
    Print deck(Int(Rnd * 51) + 2)
    Print SizeOf(deck(Int(Rnd * 52)))
    Print Len(deck(Int(Rnd * 52)))
    Dim slotIndex As Integer = Int(Rnd * 52)
    Print deck(slotIndex) ' EXPECT: FBL-ARR-012
    Dim As Integer assignedIndex
    assignedIndex = Int(Rnd * 52)
    Print deck(assignedIndex) ' EXPECT: FBL-ARR-012
    Dim changedIndex As Integer = Int(Rnd * 52)
    changedIndex = 1
    Print deck(changedIndex)
    Dim escapedIndex As Integer = Int(Rnd * 52)
    ChangeIndex(escapedIndex)
    Print deck(escapedIndex)
    Dim guardedIndex As Integer = Int(Rnd * 52)
    If guardedIndex >= 1 Then Print deck(guardedIndex)
    Dim conditionalIndex As Integer
    If Rnd > 0.5 Then conditionalIndex = Int(Rnd * 52)
    Print deck(conditionalIndex)
    Dim narrowedIndex As UByte = Int(Rnd * 500)
    Dim bytes(0 To 255) As Integer
    Print bytes(narrowedIndex)
End Sub

Type RandomBox
    deck(1 To 52) As Integer
End Type
Sub RandomFields()
    Dim box As RandomBox
    Print box.deck(Int(Rnd * 52)) ' EXPECT: FBL-ARR-012
End Sub

Namespace UserRandom
    Function Rnd() As Double
        Return 0.5
    End Function
    Sub OtherProducer()
        Dim deck(1 To 52) As Integer
        Print deck(Int(Rnd() * 52))
    End Sub
End Namespace

' end of test_array_random_range_semantics.bas
