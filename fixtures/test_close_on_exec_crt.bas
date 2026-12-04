' Project: fb-linter native CRT fixtures
' File: test_close_on_exec_crt.bas
' Purpose: Verify descriptor policies against installed FreeBASIC CRT declarations.
' Responsibilities: Real header aliases, mode_t, FILE pointers and flag arguments.
' This file intentionally does NOT run or link the external calls.
#lang "fb"
#Include Once "crt/fcntl.bi"
#Include Once "crt/unistd.bi"
#Include Once "crt/stdio.bi"
#Include Once "crt/sys/socket.bi"
Dim As Long Descriptor, Pair(0 To 1)
Dim As FILE Ptr Stream
Descriptor = open_("input", 0) ' CLOEXEC:open_:1
Descriptor = openat(0, "input", 0) ' CLOEXEC:openat:1
Descriptor = creat("output", 0) ' CLOEXEC:creat:1
Descriptor = dup(Descriptor) ' CLOEXEC:dup:1
Descriptor = pipe_(@Pair(0)) ' CLOEXEC:pipe_:1
Descriptor = socket_(2, SOCK_STREAM, 0) ' CLOEXEC:socket_:1
Stream = fopen("input", "r") ' CLOEXEC:fopen:1
Descriptor = open_("safe", O_CLOEXEC)
Stream = fopen("safe", "re")
' end of test_close_on_exec_crt.bas
