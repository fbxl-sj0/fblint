'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_tcp_timeout_scope.bas
'
' Purpose:
'
'     Verify that FBL704 ties timeout evidence to the matching TCP handle.
'
' Responsibilities:
'
'     - accept direct and simple constant-backed positive timeouts
'     - report missing, zero, out-of-range, and unproven timeout values
'     - keep server handles and unrelated timeout-looking names separate
'
' This file intentionally does NOT contain:
'
'     - live network activity
'     - project-specific timeout policy
'

#Lang "fb"

Const SOCKET_TIMEOUT_MS = "5000"

Sub CheckTcpTimeoutAssociation()
    Dim As String PacketData
    Dim As String InputText
    Dim As Integer TimeoutMilliseconds = 1000
    Dim As Integer TcpHandle1
    Dim As Integer TcpHandle2
    Dim As Integer TcpHandle3
    Dim As Integer TcpHandle4
    Dim As Integer TcpHandle5
    Dim As Integer TcpHandle6
    Dim As Integer TcpServerHandle

    If OPEN TCP("host=127.0.0.1,port=8080,timeout=" & SOCKET_TIMEOUT_MS As #TcpHandle1) <> 0 Then Exit Sub
    Get #TcpHandle1, , PacketData
    Close #TcpHandle1

    If OPEN TCP("host=127.0.0.1,port=8080" As #TcpHandle2) <> 0 Then Exit Sub
    Get #TcpHandle2, , PacketData ' EXPECT: FBL704
    Close #TcpHandle2

    If OPEN TCP("host=127.0.0.1,port=8080,timeout=0" As #TcpHandle3) <> 0 Then Exit Sub
    Get #TcpHandle3, , PacketData ' EXPECT: FBL704
    Close #TcpHandle3

    If OPEN TCP("host=127.0.0.1,port=8080,timeout=4294967296" As #TcpHandle4) <> 0 Then Exit Sub
    Input #TcpHandle4, InputText ' EXPECT: FBL704
    Close #TcpHandle4

    If OPEN TCP("host=127.0.0.1,port=8080,timeout=5000" As #TcpHandle5) <> 0 Then Exit Sub
    Get #TcpHandle5, , PacketData
    Close #TcpHandle5

    If OPEN TCP("host=127.0.0.1,port=8080" As #TcpHandle5) <> 0 Then Exit Sub
    Get #TcpHandle5, , PacketData ' EXPECT: FBL704
    Close #TcpHandle5

    If OPEN TCP("host=127.0.0.1,port=8080,timeout=" & Str(TimeoutMilliseconds) As #TcpHandle6) <> 0 Then Exit Sub
    Get #TcpHandle6, , PacketData
    Close #TcpHandle6

    If OPEN TCP SERVER("host=127.0.0.1,port=8080,timeout=5000" As #TcpServerHandle) <> 0 Then Exit Sub
    Close #TcpServerHandle
End Sub

Namespace ZeroTimeoutNamespace
    Const SOCKET_TIMEOUT_MS = "0"

    Sub CheckNamespacedTimeoutConstant()
        Dim As String PacketData
        Dim As Integer TcpHandle

        If OPEN TCP("host=127.0.0.1,port=8080,timeout=" & SOCKET_TIMEOUT_MS As #TcpHandle) <> 0 Then Exit Sub
        Get #TcpHandle, , PacketData ' EXPECT: FBL704
        Close #TcpHandle
    End Sub
End Namespace

' end of test_tcp_timeout_scope.bas
