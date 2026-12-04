' Project: fb-linter semantic storage tests
' File: test_semantic_io.bas
' Purpose: Exercise the production portable streams, hashes and cache lease.
' Responsibilities: Exact bytes, bounded reads, truncation and file ownership.
' This file intentionally does NOT require a compiler semantic model.
#lang "fb"
#Include Once "src/fb_linter_semantic_io.bi"

Dim Shared As String StablePath, ScratchPath, ExpectedDigest, Payload
Dim Shared As Integer WorkerFailed

Sub CheckCacheWorker(ByVal Unused As Any Ptr)
    For Iteration As Integer = 1 To 256
        Dim As String DataText
        If FblintCacheWriteBytes(ScratchPath, Payload) = 0 OrElse _
           FblintCacheReadBytes(ScratchPath, DataText, Len(Payload)) = 0 OrElse _
           DataText <> Payload OrElse FblintStreamDigest(StablePath) <> ExpectedDigest Then
            WorkerFailed = -1
            Exit Sub
        End If
    Next
End Sub

StablePath = Command(1)
ExpectedDigest = Command(2)
Dim As String DirectoryPath = Command(3)
If Len(StablePath) = 0 OrElse Len(ExpectedDigest) <> 64 OrElse Len(DirectoryPath) = 0 Then End 2
ScratchPath = DirectoryPath + "/io.tmp"
Payload = String(4096, 65)

Dim As FILE Ptr Lease = FblintCacheLock(DirectoryPath)
If Lease = 0 Then End 3
If Command(4) = "hold" Then
    Print "SEMANTIC_CACHE_LEASE_HELD"
    fflush stdout
    Sleep 30000, 1
    End 4
End If
If FblintCacheLock(DirectoryPath) <> 0 Then End 5
FblintCacheUnlock Lease
Lease = FblintCacheLock(DirectoryPath)
If Lease = 0 Then End 6
FblintCacheUnlock Lease
If Command(4) = "probe" Then Print "SEMANTIC_CACHE_LEASE_PASS": End 0

' SHA-256 standard vectors also check the padding path for an empty stream.
Dim As String TextValue, DataText
If FblintCacheWriteBytes(ScratchPath, TextValue) = 0 Then End 7
If FblintStreamDigest(ScratchPath) <> _
    "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855" Then End 8
TextValue = "abc"
If FblintCacheWriteBytes(ScratchPath, TextValue) = 0 Then End 9
If FblintStreamDigest(ScratchPath) <> _
    "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" Then End 10

' Cross stream and SHA block boundaries with embedded NULs, including both
' sides of the final padding boundary. Compare with the independent text API.
For Bytes As Integer = 65520 To 65610
    TextValue = String(Bytes, Chr(0))
    TextValue[Bytes - 1] = 255
    If FblintCacheWriteBytes(ScratchPath, TextValue) = 0 OrElse _
       FblintStreamDigest(ScratchPath) <> SourceRevisionDigestPortable(TextValue) Then End 11
    If FblintCacheReadBytes(ScratchPath, DataText, Bytes - 1) <> 0 OrElse Len(DataText) <> 0 Then End 12
    If FblintCacheReadBytes(ScratchPath, DataText, Bytes) = 0 OrElse DataText <> TextValue Then End 13
Next

Dim As Integer MainFailed
#If __FB_MT__ <> 0
Dim As Any Ptr Worker = ThreadCreate(@CheckCacheWorker)
If Worker = 0 Then End 14
For Iteration As Integer = 1 To 1024
    Dim As Integer FileNumber = FreeFile
    If Open(StablePath For Binary Access Read As #FileNumber) <> 0 Then MainFailed = -1: Exit For
    DataText = Space(Lof(FileNumber))
    If Get(#FileNumber, , DataText) <> 0 OrElse DataText <> Payload Then MainFailed = -1
    Close #FileNumber
Next
ThreadWait Worker
#Else
CheckCacheWorker 0
#EndIf
If MainFailed OrElse WorkerFailed Then End 15
TextValue = "short"
If FblintCacheWriteBytes(ScratchPath, TextValue) = 0 OrElse _
   FblintCacheReadBytes(ScratchPath, DataText, Len(TextValue)) = 0 OrElse DataText <> TextValue Then End 16
Kill ScratchPath
Print "SEMANTIC_CACHE_PORTABLE_IO_PASS"
End 0
' end of test_semantic_io.bas
