' Project: FBLint security regression fixture
' -----------------------------------------
'
' File: test_sec_bind_all_unsafe.bas
'
' Purpose:
'
'     Verify the direct wildcard IPv4 address subset of FBL-SEC-035.
'
' Responsibilities:
'
'     - check inet_addr with a literal wildcard address assigned to sin_addr
'     - keep the test independent of an external socket library
'
' This file intentionally does NOT contain:
'
'     - cross-statement address-flow expectations
'     - an actual network socket

#lang "fb"

Type SockAddrIn
    sin_addr As UInteger
End Type

Declare Function InetAddr Cdecl Alias "inet_addr" (ByRef AddressText As Const ZString) As ULong

Dim As SockAddrIn ServerAddress
ServerAddress.sin_addr = InetAddr("0.0.0.0") ' EXPECT: FBL-SEC-035

' end of test_sec_bind_all_unsafe.bas
