' Project: fb-linter regression tests
' ----------------------------------
'
' File: test_android_cloexec_safe.bas
'
' Purpose:
'
'     Exercise protected POSIX descriptor calls and conservative skip cases.
'
' Responsibilities:
'
'     - cover visible close-on-exec flags and literal fopen modes
'     - verify opaque expressions do not produce speculative findings
'
' This file intentionally does NOT contain:
'
'     - declarations or linkage for the POSIX APIs
'     - a runnable Android application entry point

#lang "fb"

Const O_RDONLY As Long = 0
Const O_CLOEXEC As Long = 524288
Const O_NONBLOCK As Long = 2048
Const SOCK_STREAM As Long = 1
Const SOCK_CLOEXEC As Long = 524288
Const EPOLL_CLOEXEC As Long = 524288
Const IN_NONBLOCK As Long = 2048
Const IN_CLOEXEC As Long = 524288
Const MFD_ALLOW_SEALING As Long = 2
Const MFD_CLOEXEC As Long = 1

Sub CheckSafeCalls(ByVal runtimeFlags As Long, ByVal runtimeMode As String)
' File descriptors use the POSIX C int width. FB-LINTER: DISABLE-NEXT-LINE FBL423
    Dim As Long fd
' The pipe array contains two POSIX C int descriptors. FB-LINTER: DISABLE-NEXT-LINE FBL423
    Dim As Long descriptors(0 To 1)
    Dim As Any Ptr stream

    fd = open_("input.dat", O_RDONLY Or O_CLOEXEC)
    fd = open64("input.dat", O_RDONLY Or O_CLOEXEC)
    fd = openat(0, "input.dat", O_RDONLY Or O_CLOEXEC)
    fd = openat64(0, "input.dat", O_RDONLY Or O_CLOEXEC)
    fd = accept4(fd, 0, 0, SOCK_CLOEXEC)
    stream = fopen("input.dat", "re")
    fd = epoll_create1(EPOLL_CLOEXEC)
    fd = inotify_init1(IN_NONBLOCK Or IN_CLOEXEC)
    fd = memfd_create("scratch", MFD_ALLOW_SEALING Or MFD_CLOEXEC)
    fd = pipe2(descriptors(), O_NONBLOCK Or O_CLOEXEC)
    fd = socket_(2, SOCK_STREAM Or SOCK_CLOEXEC, 0)

    fd = open_("runtime.dat", runtimeFlags)
    fd = open_("runtime-or.dat", runtimeFlags Or O_CLOEXEC)
    stream = fopen("runtime.dat", runtimeMode)
End Sub ' Lint fixture, not an Android entry point. FB-LINTER: DISABLE-LINE FBL780

' end of test_android_cloexec_safe.bas
