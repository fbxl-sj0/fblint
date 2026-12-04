' Project: fb-linter semantic integration tests
' File: test_semantic_temp_reservations.bas
' Purpose: Verify the actual temporary-name helper retains its reservation.
' Responsibilities: Check uniqueness, output ownership and complete cleanup.
' This file intentionally does NOT launch compilers or alter unrelated files.

#lang "fb"
#include once "windows.bi"

Sub TraceLog(ByRef messageText As String)
    Print messageText
End Sub

#include once "src/fb_linter_semantic_temp.bi"

' A batch exceeds the simultaneous compiler count while leaving all names
' live together. Checking file existence catches the old race deterministically.
Const reservationCount As Integer = 64
Dim As String basePaths(0 To reservationCount - 1)
Dim As String modelPaths(0 To reservationCount - 1)
Dim As String outputPaths(0 To reservationCount - 1)
Dim As String expressionPath
Dim As Integer acquiredCount
Dim As Integer testResult
Dim As Integer reservationIndex
Dim As Integer earlierIndex

For reservationIndex = 0 To reservationCount - 1
    If FblintCreateSemanticPaths(basePaths(reservationIndex), _
       modelPaths(reservationIndex), outputPaths(reservationIndex)) = 0 Then
        Print "Could not reserve a semantic output name."
        testResult = 1
        Exit For
    End If
    acquiredCount += 1
    If GetFileAttributesA(StrPtr(basePaths(reservationIndex))) = _
       INVALID_FILE_ATTRIBUTES Then
        Print "Semantic name reservation was removed before compiler use."
        testResult = 1
        Exit For
    End If
    If modelPaths(reservationIndex) <> basePaths(reservationIndex) + ".fbcsem" _
       OrElse outputPaths(reservationIndex) <> basePaths(reservationIndex) + ".o" Then
        Print "Semantic outputs do not share their owned reservation."
        testResult = 1
        Exit For
    End If
    For earlierIndex = 0 To reservationIndex - 1
        If basePaths(earlierIndex) = basePaths(reservationIndex) Then
            Print "Two active compiler invocations share an output name."
            testResult = 1
        End If
    Next earlierIndex
    If testResult <> 0 Then Exit For
Next reservationIndex

For reservationIndex = 0 To acquiredCount - 1
    expressionPath = basePaths(reservationIndex) + ".fbcexpr"
    FblintDeleteSemanticTemps basePaths(reservationIndex), _
        modelPaths(reservationIndex), expressionPath, outputPaths(reservationIndex)
    If GetFileAttributesA(StrPtr(basePaths(reservationIndex))) <> _
       INVALID_FILE_ATTRIBUTES Then
        Print "Semantic name reservation was left behind after cleanup."
        testResult = 1
    End If
    Dim As String ownedDirectory = Left(basePaths(reservationIndex), Len(basePaths(reservationIndex)) - 7)
    If GetFileAttributesA(StrPtr(ownedDirectory)) <> INVALID_FILE_ATTRIBUTES Then
        Print "Semantic output directory was left behind after cleanup."
        testResult = 1
    End If
Next reservationIndex

If testResult = 0 Then Print "Semantic reservation tests passed (64 live unique names)."
End testResult

' end of test_semantic_temp_reservations.bas

' end of test_semantic_temp_reservations.bas
