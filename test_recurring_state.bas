'
' Project: fb-linter recurring state fixtures
' --------------------------------------------
'
' File: test_recurring_state.bas
'
' Purpose:
'     Exercise stateful rules whose findings depend on an earlier acquisition.
'
' Responsibilities:
'     - provide unsafe and safe directory enumeration sessions
'     - provide unsafe and safe dynamic string borrows
'     - provide known ReDim Preserve shape transitions
'
' This file intentionally does NOT contain:
'     - executable fixture calls or intentionally dangling runtime accesses
'

#lang "fb"

#Include Once "dir.bi"

' -------------------------------------------------------------------------
' Directory enumeration sessions
' -------------------------------------------------------------------------

Sub DirReplacementUnsafe()
    Dim entryText As String = Dir("assets/*.dat")

    Do While entryText <> ""
        Dim probeText As String = Dir("settings.ini")
        Print probeText
        entryText = Dir() ' EXPECT: FBL-IO-018
    Loop
End Sub

Sub DirAttributesSafe()
    Dim entryText As String = Dir("assets/*.dat")
    Dim attributes As Integer

    Do While entryText <> ""
        entryText = Dir(attributes)
    Loop
End Sub

Sub EmptyPatternContinuationSafe()
    Dim entryText As String = Dir("assets/*.dat")

    Do While entryText <> ""
        entryText = Dir("")
    Loop
End Sub

Sub RenamedDirReplacementUnsafe()
    Dim fileItem As String = dir("maps/*.map")

    Do While fileItem <> ""
        Dim metadataProbe As String = dir("metadata.ini")
        Print metadataProbe
        fileItem = dir() ' EXPECT: FBL-IO-018
    Loop
End Sub

Sub SuppressedDirReplacement()
    Dim fileItem As String = Dir("maps/*.map")

    Do While fileItem <> ""
        Dim metadataProbe As String = Dir("metadata.ini")
        Print metadataProbe
        fileItem = Dir() ' FB-LINTER: DISABLE-LINE FBL-IO-018
    Loop
End Sub

Sub DirReplacementConsumedSafely()
    Dim entryText As String = Dir("assets/*.dat")

    Do While entryText <> ""
        Dim probeText As String = Dir("settings/*.ini")
        probeText = Dir()
        Print probeText
        Exit Do
    Loop
End Sub

' -------------------------------------------------------------------------
' Dynamic string borrows
' -------------------------------------------------------------------------

Sub StringBorrowUnsafe()
    Dim ownerText As String = "before"
    Dim dataPointer As ZString Ptr = StrPtr(ownerText)

    ownerText &= " after"
    Print *dataPointer ' EXPECT: FBL-PTR-017
End Sub

Sub StringBorrowReacquiredSafely()
    Dim ownerText As String = "before"
    Dim dataPointer As ZString Ptr = StrPtr(ownerText)

    ownerText &= " after"
    dataPointer = StrPtr(ownerText)
    Print *dataPointer
End Sub

Sub RenamedStringBorrowUnsafe()
    Dim messageText As String = "before"
    Dim rawCharacters As ZString Ptr = StrPtr(messageText)

    messageText = messageText & " after"
    Print *rawCharacters ' EXPECT: FBL-PTR-017
End Sub

Sub SuppressedStringBorrow()
    Dim messageText As String = "before"
    Dim rawCharacters As ZString Ptr = StrPtr(messageText)

    messageText &= " after"
    Print *rawCharacters ' FB-LINTER: DISABLE-LINE FBL-PTR-017
End Sub

Sub MutationWithoutLaterUseSafe()
    Dim ownerText As String = "before"
    Dim dataPointer As ZString Ptr = StrPtr(ownerText) ' FB-LINTER: DISABLE-LINE FBL311 -- intentionally unused after invalidation

    ownerText &= " after"
End Sub

Sub FixedStringStorageSafe()
    Dim ownerText As String * 32 = "before"
    Dim dataPointer As ZString Ptr = StrPtr(ownerText)

    LSet ownerText, "after"
    Print *dataPointer
End Sub

Sub UnrelatedStringMutationSafe()
    Dim ownerText As String = "stable"
    Dim otherText As String = "before"
    Dim dataPointer As ZString Ptr = StrPtr(ownerText)

    otherText &= " after"
    Print *dataPointer
End Sub

' -------------------------------------------------------------------------
' ReDim Preserve shapes
' -------------------------------------------------------------------------

Sub LowerBoundChangeUnsafe()
    Dim values() As Integer

    ReDim values(5 To 8)
    ReDim Preserve values(6 To 10) ' EXPECT: FBL-ARR-002
End Sub

Sub StableLowerBoundSafe()
    Dim values() As Integer

    ReDim values(5 To 8)
    ReDim Preserve values(5 To 10)
End Sub

Sub LowerOrderDimensionChangeUnsafe()
    Dim grid() As Integer

    ReDim grid(1 To 2, 1 To 2)
    ReDim Preserve grid(1 To 3, 1 To 3) ' EXPECT: FBL-ARR-003
End Sub

Sub FirstDimensionGrowthSafe()
    Dim grid() As Integer

    ReDim grid(1 To 2, 1 To 2)
    ReDim Preserve grid(1 To 3, 1 To 2)
End Sub

Sub FirstDimensionShrinkSafe()
    Dim grid() As Integer

    ReDim grid(1 To 3, 1 To 2)
    ReDim Preserve grid(1 To 2, 1 To 2)
End Sub

' end of test_recurring_state.bas
