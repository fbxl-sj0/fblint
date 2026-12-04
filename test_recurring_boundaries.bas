'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_recurring_boundaries.bas
'
' Purpose:
'
'     Protect statement tracking from stale facts and ambiguous source forms.
'
' Responsibilities:
'
'     - exercise random index temporaries and reassignment
'     - stop assumptions at user calls and lexical scope boundaries
'     - retain disabled, suppressed, and boundary source as lint-only input
'
' This file intentionally does NOT contain:
'
'     - a runnable program or definitions for the hypothetical helper APIs
'
#lang "fb"

Declare Sub ReopenForOutput(ByVal fileNumber As Integer)
Declare Sub ResizeDeck(values() As Integer)
Declare Sub LimitIndex(ByRef value As Integer)

Sub RandomTemporaries()
    Dim deck(1 To 52) As Integer
    Dim As Integer slotIndex
    ' FBL-ARR-012 leaves locals unknown when their procedure writes them more than once.
    slotIndex = Int(Rnd * 52)
    Print deck(slotIndex)
    slotIndex = 1
    Print deck(slotIndex)
    slotIndex = Int(Rnd * 52) + 1
    Print deck(slotIndex)
    Dim secondIndex As Integer = Int(Rnd * 52)
    Print deck(secondIndex)
    secondIndex += 1
    Print deck(secondIndex)
End Sub

Sub NarrowedTemporary()
    Dim deck(0 To 255) As Integer
    Dim slotIndex As UByte = Int(Rnd * 500)
    Print deck(slotIndex)
End Sub

Sub InputReplacesTemporary()
    Dim deck(1 To 52) As Integer
    Dim As Integer slotIndex = Int(Rnd * 52)
    Input slotIndex
    Print deck(slotIndex)
End Sub

Sub HelperCanReplaceHandle()
    Dim As Integer h = FreeFile
    Open "fixture.txt" For Input As #h
    ReopenForOutput(h)
    Write #h, "valid after helper"
End Sub

Sub HelperCanResizeArray()
    ReDim deck(1 To 52) As Integer
    ResizeDeck deck()
    Print deck(Int(Rnd * 52))
End Sub

Sub HelperCanChangeCounter()
    Dim deck(0 To 3) As Integer
    For i As Integer = 0 To 4
        LimitIndex i
        Print deck(i)
    Next i
End Sub

Sub InlineConditional(ByVal condition As Integer)
    Dim As Integer h = FreeFile
    If condition Then Open "fixture.txt" For Input As #h
    Write #h, "unknown branch"
    If condition Then Open "fixture.txt" For Input As #h Else Write #h, "other branch"
End Sub

Sub EndScopeAndLabels()
    Dim As Integer h = FreeFile
    Scope
        Open "fixture.txt" For Input As #h
    End Scope
    Write #h, "unknown ownership" ' EXPECT: FBL-IO-015
    Open "fixture.txt" For Input As #h
destination:
    Write #h, "unknown jump path" ' EXPECT: FBL-IO-015
End Sub

Sub CompoundNext()
    Dim deck(0 To 3) As Integer
    Dim As Integer i, j
    For i = 0 To 4
        For j = 0 To 4
        Next j, i
    Print deck(i), deck(j)
End Sub

Sub FileUnitContinuation()
    Dim As Integer h = FreeFile
    Open "fixture.txt" For Input As #h
    Write _
        #h, "bad direction" ' EXPECT-PREVIOUS: FBL-IO-015
End Sub

Sub TextOnlyDeclarations()
    Dim As String PendingFreeFile, OtherText
End Sub

#if 0
    Sub DisabledCode()
        Dim deck(1 To 52) As Integer
        Print deck(Int(Rnd * 52))
        #if 1
            On Error Resume Next
        #endif
    End Sub
#else
    Sub ActiveElse()
        Dim deck(1 To 52) As Integer
        Print deck(Int(Rnd * 52)) ' EXPECT: FBL-ARR-012
    End Sub
#endif

Type IndexAlias As Integer
Sub AfterTypeAlias()
    Dim deck(1 To 52) As IndexAlias
    Print deck(Int(Rnd * 52)) ' EXPECT: FBL-ARR-012
End Sub

' end of test_recurring_boundaries.bas
