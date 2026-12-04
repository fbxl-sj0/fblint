' Project: fb-linter descriptor API fixtures
' File: test_cloexec_api.bi
' Purpose: Supply real C ABI declarations for descriptor creation tests.
' Responsibilities: Aliases, fixed C integer widths and pointer parameters.
' This file intentionally does NOT provide executable implementations.
#Ifndef TEST_CLOEXEC_API_BI
#Define TEST_CLOEXEC_API_BI
Extern "C"
Declare Function open_ Cdecl Alias "open" (ByVal FileText As Const ZString Ptr, ByVal Flags As Long, ...) As Long
Declare Function open64 Cdecl (ByVal FileText As Const ZString Ptr, ByVal Flags As Long, ...) As Long
Declare Function openat Cdecl (ByVal Directory As Long, ByVal FileText As Const ZString Ptr, ByVal Flags As Long, ...) As Long
Declare Function openat64 Cdecl (ByVal Directory As Long, ByVal FileText As Const ZString Ptr, ByVal Flags As Long, ...) As Long
Declare Function creat Cdecl (ByVal FileText As Const ZString Ptr, ByVal Mode As ULong) As Long
Declare Function creat64 Cdecl (ByVal FileText As Const ZString Ptr, ByVal Mode As ULong) As Long
Declare Function dup Cdecl (ByVal Descriptor As Long) As Long
Declare Function accept Cdecl (ByVal Descriptor As Long, ByVal Address As Any Ptr, ByVal AddressLength As ULong Ptr) As Long
Declare Function accept4 Cdecl (ByVal Descriptor As Long, ByVal Address As Any Ptr, ByVal AddressLength As ULong Ptr, ByVal Flags As Long) As Long
Declare Function fopen Cdecl (ByVal FileText As Const ZString Ptr, ByVal Mode As Const ZString Ptr) As Any Ptr
Declare Function fopen64 Cdecl (ByVal FileText As Const ZString Ptr, ByVal Mode As Const ZString Ptr) As Any Ptr
Declare Function epoll_create Cdecl (ByVal SizeHint As Long) As Long
Declare Function epoll_create1 Cdecl (ByVal Flags As Long) As Long
Declare Function inotify_init Cdecl () As Long
Declare Function inotify_init1 Cdecl (ByVal Flags As Long) As Long
Declare Function memfd_create Cdecl (ByVal LabelText As Const ZString Ptr, ByVal Flags As ULong) As Long
Declare Function pipe_ Cdecl Alias "pipe" (ByVal Descriptors As Long Ptr) As Long
Declare Function pipe2 Cdecl (ByVal Descriptors As Long Ptr, ByVal Flags As Long) As Long
Declare Function socket_ Cdecl Alias "socket" (ByVal Domain As Long, ByVal Kind As Long, ByVal Protocol As Long) As Long
End Extern
#EndIf
' end of test_cloexec_api.bi
