' Project: fb-linter semantic storage
' File: fb_linter_semantic_io.bi
' Purpose: Own portable streams, byte hashing and cache leases.
' Responsibilities: Bound private C streams and release advisory locks on close.
' This file intentionally does NOT interpret models or choose cache policy.
'
' C stdio streams are independent objects on Windows, POSIX and DOS. They do
' not borrow FreeBASIC's process-wide numbered-file slots. A short in-process
' gate protects POSIX process-scoped locks from a second thread's close.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_IO_BI
#Define FB_LINTER_SEMANTIC_IO_BI
#Include Once "crt/stdio.bi"
#Include Once "crt/sys/types.bi"
#Include Once "file.bi"
#Include Once "fbthread.bi"
#Include Once "fb_linter_source_digest.bi"
#Include Once "fb_linter_native_paths.bi"

#Ifdef __FB_WIN32__
Declare Function FblintStreamDescriptor Cdecl Alias "_fileno" (ByVal Stream As FILE Ptr) As Long
Declare Function FblintStreamLock Cdecl Alias "_locking" (ByVal Descriptor As Long, _
    ByVal Operation As Long, ByVal Bytes As Long) As Long
#ElseIf Defined(__FB_UNIX__) Or Defined(__FB_DOS__)
Declare Function FblintStreamDescriptor Cdecl Alias "fileno" (ByVal Stream As FILE Ptr) As Long
Declare Function FblintStreamLock Cdecl Alias "lockf" (ByVal Descriptor As Long, _
    ByVal Operation As Long, ByVal Bytes As off_t) As Long
Extern FblintEnvironment Alias "environ" As ZString Ptr Ptr
#EndIf

#Ifdef __FB_WIN32__
Declare Function FblintNativeProcessId Cdecl Alias "_getpid" () As Long
#Else
Declare Function FblintNativeProcessId Cdecl Alias "getpid" () As Long
#EndIf

#Ifdef __FB_WIN32__
Declare Function FblintWideStreamOpen Cdecl Alias "_wfopen" (ByVal FileName As UShort Ptr, ByVal ModeText As UShort Ptr) As FILE Ptr
#EndIf

Function FblintStreamOpen(ByRef FilePath As String, ByRef ModeText As Const String) As FILE Ptr
    If Len(FilePath) = 0 OrElse InStr(FilePath, Chr(0)) OrElse InStr(ModeText, Chr(0)) Then Return 0
#Ifdef __FB_WIN32__
    Dim As UShort PathUnits(Any), ModeUnits(0 To 7)
    If FblintPathWindowsUnits(FilePath, PathUnits()) = 0 OrElse Len(ModeText) < 1 OrElse Len(ModeText) > 7 Then Return 0
    ' CRT modes here are short ASCII constants (rb, wb, ab+). The returned
    ' FILE belongs to the same CRT as fread/fclose and preserves existing
    ' descriptor locking. No numbered FreeBASIC file slot is borrowed.
    For Position As Integer = 0 To Len(ModeText) - 1
        If Asc(ModeText, Position + 1) > 127 Then Return 0
        ModeUnits(Position) = Asc(ModeText, Position + 1)
    Next Position
    ModeUnits(Len(ModeText)) = 0
    Return FblintWideStreamOpen(@PathUnits(0), @ModeUnits(0))
#Else
    Return fopen(StrPtr(FilePath), StrPtr(ModeText))
#EndIf
End Function

Function FblintCacheEnvironment() As String
#Ifdef __FB_WIN32__
    Dim As UByte Ptr Block = Cast(UByte Ptr, GetEnvironmentStringsA())
    If Block = 0 Then Return ""
    Dim As Integer Used
    Do While Used < 1024 * 1024
        If Block[Used] = 0 AndAlso Block[Used + 1] = 0 Then Exit Do
        Used += 1
    Loop
    Dim As String ResultText
    If Used < 1024 * 1024 Then
        ResultText = Space(Used + 1)
        For Index As Integer = 0 To Used
            ResultText[Index] = Block[Index]
        Next
    End If
    FreeEnvironmentStringsA Cast(ZString Ptr, Block)
    Return ResultText
#ElseIf Defined(__FB_UNIX__) Or Defined(__FB_DOS__)
    If FblintEnvironment = 0 Then Return Chr(0)
    Dim As String ResultText
    For Index As Integer = 0 To 65535
        Dim As ZString Ptr Entry = FblintEnvironment[Index]
        If Entry = 0 Then Return ResultText + Chr(0)
        Dim As String ValueText = *Entry
        If Len(ValueText) > 1024 * 1024 - Len(ResultText) - 1 Then Return ""
        ResultText += ValueText + Chr(0)
    Next
#EndIf
    Return ""
End Function

' One process-lifetime object owns the gate. Its constructor runs on the main
' thread before any compiler worker; destruction follows the joined workers.
Type FblintSemanticIoState
    Gate As Any Ptr
    LeaseBusy As Integer
    Declare Constructor()
    Declare Destructor()
End Type

Constructor FblintSemanticIoState()
    Gate = 0
    LeaseBusy = 0
#If __FB_MT__ <> 0
    Gate = MutexCreate()
#EndIf
End Constructor

Destructor FblintSemanticIoState()
#If __FB_MT__ <> 0
    If Gate <> 0 Then MutexDestroy Gate
#EndIf
End Destructor

Dim Shared SemanticIo As FblintSemanticIoState

Sub FblintIncrementCacheCounter(ByRef Counter As Long)
#If __FB_MT__ <> 0
    If SemanticIo.Gate = 0 Then Exit Sub
    MutexLock SemanticIo.Gate
#EndIf
    Counter += 1
#If __FB_MT__ <> 0
    MutexUnlock SemanticIo.Gate
#EndIf
End Sub

Function FblintCacheReadBytes(ByRef FilePath As String, ByRef BytesText As String, _
    ByVal MaximumBytes As LongInt) As Integer
    BytesText = ""
    Dim As FILE Ptr Stream = FblintStreamOpen(FilePath, "rb")
    If Stream = 0 Then Return 0
    Dim As Integer Valid = (fseek(Stream, 0, SEEK_END) = 0)
    Dim As LongInt Bytes = ftell(Stream)
    If Bytes < 0 OrElse Bytes > MaximumBytes OrElse Bytes > &h7fffffffLL Then Valid = 0
    If Valid Then Valid = (fseek(Stream, 0, SEEK_SET) = 0)
    If Valid Then
        BytesText = Space(Bytes)
        If Bytes Then Valid = (fread(StrPtr(BytesText), 1, Bytes, Stream) = CULngInt(Bytes))
        If fgetc(Stream) <> EOF_ OrElse ferror(Stream) Then Valid = 0
    End If
    If fclose(Stream) <> 0 Then Valid = 0
    If Valid = 0 Then BytesText = ""
    Return Valid
End Function

Function FblintCacheWriteBytes(ByRef FilePath As String, ByRef BytesText As String, _
    ByVal NewFile As Integer = 0) As Integer
    ' NewFile is used only inside a directory this caller just created with
    ' MKDIR. Other cache owners cannot publish its marker in that directory.
    If NewFile AndAlso FileExists(FilePath) Then Return 0
    Dim As FILE Ptr Stream = FblintStreamOpen(FilePath, "wb")
    If Stream = 0 Then Return 0
    Dim As Integer Valid = -1
    If Len(BytesText) Then Valid = (fwrite(StrPtr(BytesText), 1, Len(BytesText), Stream) = CULngInt(Len(BytesText)))
    If fclose(Stream) <> 0 Then Valid = 0
    Return Valid
End Function

Function FblintCacheCopyFile(ByRef SourcePath As String, ByRef DestinationPath As String, _
    ByVal NewFile As Integer = 0) As Integer
    If NewFile AndAlso FileExists(DestinationPath) Then Return 0
    Dim As FILE Ptr SourceStream = FblintStreamOpen(SourcePath, "rb")
    If SourceStream = 0 Then Return 0
    Dim As FILE Ptr DestinationStream = FblintStreamOpen(DestinationPath, "wb")
    If DestinationStream = 0 Then fclose(SourceStream): Return 0
    Const COPY_BUFFER_BYTES As Integer = 64 * 1024
    Dim As UByte Buffer(0 To COPY_BUFFER_BYTES - 1)
    Dim As ULongInt TotalBytes
    Dim As Integer Valid = -1
    Do
        Dim As ULongInt ReadCount = fread(@Buffer(0), 1, COPY_BUFFER_BYTES, SourceStream)
        TotalBytes += ReadCount
        If TotalBytes > 1024ULL * 1024 * 1024 Then Valid = 0: Exit Do
        If ReadCount Then
            If fwrite(@Buffer(0), 1, ReadCount, DestinationStream) <> ReadCount Then Valid = 0: Exit Do
        End If
        If ReadCount < COPY_BUFFER_BYTES Then
            If ferror(SourceStream) Then Valid = 0
            Exit Do
        End If
    Loop
    If fclose(SourceStream) <> 0 Then Valid = 0
    If fclose(DestinationStream) <> 0 Then Valid = 0
    Return Valid
End Function

Function FblintStreamDigest(ByRef FilePath As String) As String
    Dim As FILE Ptr Stream = FblintStreamOpen(FilePath, "rb")
    If Stream = 0 Then Return ""
    Dim As SourceDigestStream State
    SourceDigestStart State
    Const HASH_BUFFER_BYTES As Integer = 64 * 1024
    Dim As UByte Buffer(0 To HASH_BUFFER_BYTES - 1)
    Dim As Integer Valid = -1
    Do
        Dim As ULongInt ReadCount = fread(@Buffer(0), 1, HASH_BUFFER_BYTES, Stream)
        If SourceDigestUpdate(State, @Buffer(0), ReadCount) = 0 Then Valid = 0: Exit Do
        If ReadCount < HASH_BUFFER_BYTES Then
            If ferror(Stream) Then Valid = 0
            Exit Do
        End If
    Loop
    If fclose(Stream) <> 0 Then Valid = 0
    If Valid = 0 Then Return ""
    Return SourceDigestFinish(State)
End Function

Sub FblintReleaseCacheGate()
#If __FB_MT__ <> 0
    MutexLock SemanticIo.Gate
#EndIf
    SemanticIo.LeaseBusy = 0
#If __FB_MT__ <> 0
    MutexUnlock SemanticIo.Gate
#EndIf
End Sub

Function FblintCacheLock(ByRef DirectoryPath As String) As FILE Ptr
#If Defined(__FB_WIN32__) Or Defined(__FB_UNIX__) Or Defined(__FB_DOS__)
#If __FB_MT__ <> 0
    If SemanticIo.Gate = 0 Then Return 0
    MutexLock SemanticIo.Gate
#EndIf
    Dim As Integer Busy = SemanticIo.LeaseBusy
    If Busy = 0 Then SemanticIo.LeaseBusy = -1
#If __FB_MT__ <> 0
    MutexUnlock SemanticIo.Gate
#EndIf
    If Busy Then Return 0
#Ifdef __FB_DOS__
    Dim As String LockPath = DirectoryPath + "/cache.lck"
#Else
    Dim As String LockPath = DirectoryPath + "/.lock"
#EndIf
    Dim As FILE Ptr Stream = FblintStreamOpen(LockPath, "ab+")
    If Stream <> 0 Then
        ' CRT nonblocking lock operation: _LK_NBLCK on Windows, F_TLOCK on
        ' POSIX and DJGPP. Both unlock operations have value zero.
        If fseek(Stream, 0, SEEK_SET) = 0 AndAlso _
           FblintStreamLock(FblintStreamDescriptor(Stream), 2, 1) = 0 Then Return Stream
        fclose Stream
    End If
    FblintReleaseCacheGate
#EndIf
    Return 0
End Function

Sub FblintCacheUnlock(ByVal Lease As FILE Ptr)
    If Lease = 0 Then Exit Sub
#If Defined(__FB_WIN32__) Or Defined(__FB_UNIX__) Or Defined(__FB_DOS__)
    FblintStreamLock FblintStreamDescriptor(Lease), 0, 1
#EndIf
    fclose Lease
    FblintReleaseCacheGate
End Sub

#EndIf
' end of fb_linter_semantic_io.bi
