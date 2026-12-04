' Project: fb-linter regression tests
' ----------------------------------
'
' File: test_android_cloexec_unsafe.bas
'
' Purpose:
'
'     Exercise direct POSIX descriptor calls that omit close-on-exec flags.
'
' Responsibilities:
'
'     - cover supported calls, FreeBASIC CRT spellings, and comments
'     - provide expected FBL-SEC-008 findings for Linux and Android targets
'
' This file intentionally does NOT contain:
'
'     - declarations or linkage for the POSIX APIs
'     - a runnable Android application entry point

#lang "fb"

Const O_RDONLY As Long = 0
Const O_NONBLOCK As Long = 2048
Const SOCK_STREAM As Long = 1
Const EPOLL_CLOEXEC As Long = 524288
Const IN_NONBLOCK As Long = 2048
Const MFD_ALLOW_SEALING As Long = 2

Sub CheckUnsafeCalls()
' File descriptors use the POSIX C int width. FB-LINTER: DISABLE-NEXT-LINE FBL423
    Dim As Long fd
' The pipe array contains two POSIX C int descriptors. FB-LINTER: DISABLE-NEXT-LINE FBL423
    Dim As Long descriptors(0 To 1)
    Dim As Any Ptr stream

    fd = open_("input.dat", O_RDONLY)
    fd = open64("input.dat", O_RDONLY)
    fd = openat(0, "input.dat", O_RDONLY)
    fd = openat64(0, "input.dat", O_RDONLY)
    fd = creat("output.dat", 438)
    fd = creat64("output.dat", 438)
    fd = dup(fd)
    fd = accept(fd, 0, 0)
    fd = accept4(fd, 0, 0, 0)
    stream = fopen("input.dat", "r")
    fd = epoll_create(8)
    fd = epoll_create1(0)
    fd = inotify_init()
    fd = inotify_init1(IN_NONBLOCK)
    fd = memfd_create("scratch", MFD_ALLOW_SEALING)
    fd = pipe_(descriptors())
    fd = pipe2(descriptors(), O_NONBLOCK)
    fd = socket_(2, SOCK_STREAM, 0)

    Print "open_(not a call)"
    Rem open_("not a call", O_RDONLY)
    ' socket_(2, SOCK_STREAM, 0)
End Sub ' Lint fixture, not an Android entry point. FB-LINTER: DISABLE-LINE FBL780

' end of test_android_cloexec_unsafe.bas
