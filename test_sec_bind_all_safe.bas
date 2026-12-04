' Project: FBLint security regression fixture
' -----------------------------------------
'
' File: test_sec_bind_all_safe.bas
'
' Purpose:
'
'     Protect the narrow source boundaries of FBL-SEC-035.
'
' Responsibilities:
'
'     - accept a loopback address passed to inet_addr
'     - ignore unrelated text and comment examples
'
' This file intentionally does NOT contain:
'
'     - a bind-all address assigned to sin_addr
'     - cross-statement address-flow expectations

#lang "fb"

Type SockAddrIn
    sin_addr As UInteger
End Type

Declare Function InetAddr Cdecl Alias "inet_addr" (ByRef AddressText As Const ZString) As ULong

Dim As SockAddrIn ServerAddress
ServerAddress.sin_addr = InetAddr("127.0.0.1")
Print "0.0.0.0"
' InetAddr("0.0.0.0")

' end of test_sec_bind_all_safe.bas
