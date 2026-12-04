' Project: fb-linter opaque MPI request regression
' File: pointer_requests.bas
' Purpose: Exercise MPI request protocols with pointer-valued handles.
' Responsibilities: Scalars, fields, arrays, ByRef bindings and completion ranges.
' This file intentionally does NOT link or execute an MPI implementation.

Type RequestHandle As Any Ptr
Extern "C"
    Declare Function SendRequest Alias "MPI_Isend" (ByVal Buffer As Any Ptr, _
        ByVal Count As Long, ByVal Kind As Any Ptr, ByVal Peer As Long, _
        ByVal TagValue As Long, ByVal Comm As Any Ptr, ByVal Request As RequestHandle Ptr) As Long
    Declare Function WaitRequest Alias "MPI_Wait" (ByVal Request As RequestHandle Ptr, ByVal Status As Any Ptr) As Long
    Declare Function WaitRequests Alias "MPI_Waitall" (ByVal Count As Long, ByVal Requests As RequestHandle Ptr, ByVal Status As Any Ptr) As Long
    Declare Function SendByRef Alias "MPI_Isend" (ByVal Buffer As Any Ptr, _
        ByVal Count As Long, ByVal Kind As Any Ptr, ByVal Peer As Long, _
        ByVal TagValue As Long, ByVal Comm As Any Ptr, ByRef Request As RequestHandle) As Long
End Extern

Sub ReusedScalar(ByVal Buffer As Any Ptr, ByVal Kind As Any Ptr, ByVal Comm As Any Ptr)
    Dim As RequestHandle Request
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @Request)
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @Request) ' EXPECT: FBL-PAIR-008*2
End Sub

Sub BalancedScalar(ByVal Buffer As Any Ptr, ByVal Kind As Any Ptr, ByVal Comm As Any Ptr)
    Dim As RequestHandle Request
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @Request)
    WaitRequest(@Request, 0)
End Sub

Sub BalancedArray(ByVal Buffer As Any Ptr, ByVal Kind As Any Ptr, ByVal Comm As Any Ptr)
    Dim Requests(3 To 4) As RequestHandle
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @Requests(3))
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @Requests(4))
    WaitRequests(2, @Requests(3), 0)
End Sub

Sub PartlyWaitedArray(ByVal Buffer As Any Ptr, ByVal Kind As Any Ptr, ByVal Comm As Any Ptr)
    Dim Requests(3 To 4) As RequestHandle
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @Requests(3))
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @Requests(4)) ' EXPECT: FBL-PAIR-008
    WaitRequests(1, @Requests(3), 0)
End Sub

Type RequestOwner
    Request As RequestHandle
End Type

Sub ReusedField(ByRef Owner As RequestOwner, ByVal Buffer As Any Ptr, ByVal Kind As Any Ptr, ByVal Comm As Any Ptr)
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @Owner.Request)
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @Owner.Request) ' EXPECT: FBL-PAIR-008
    WaitRequest(@Owner.Request, 0)
End Sub

Sub BalancedByRef(ByVal Buffer As Any Ptr, ByVal Kind As Any Ptr, ByVal Comm As Any Ptr)
    Dim As RequestHandle Request
    SendByRef(Buffer, 1, Kind, 0, 0, Comm, Request)
    WaitRequest(@Request, 0)
End Sub

Sub BalancedMatrix(ByVal Buffer As Any Ptr, ByVal Kind As Any Ptr, ByVal Comm As Any Ptr)
    Dim Requests(-1 To 0, 5 To 6) As RequestHandle
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @Requests(-1, 5))
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @Requests(-1, 6))
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @Requests(0, 5))
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @Requests(0, 6))
    WaitRequests(4, @Requests(-1, 5), 0)
End Sub

Sub CrossRowCompletion(ByVal Buffer As Any Ptr, ByVal Kind As Any Ptr, ByVal Comm As Any Ptr)
    Dim Requests(-1 To 0, 5 To 6) As RequestHandle
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @Requests(-1, 6))
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @Requests(0, 5))
    WaitRequests(2, @Requests(-1, 6), 0)
End Sub

Sub UnmatchedMatrixWait()
    Dim Requests(-1 To 0, 5 To 6) As RequestHandle
    WaitRequest(@Requests(0, 6), 0) ' EXPECT: FBL-PAIR-008
End Sub

Sub ReusedCube(ByVal Buffer As Any Ptr, ByVal Kind As Any Ptr, ByVal Comm As Any Ptr)
    Dim Requests(1 To 2, -2 To -1, 3 To 4) As RequestHandle
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @Requests(2, -1, 4))
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @Requests(2, -1, 4)) ' EXPECT: FBL-PAIR-008*2
End Sub

Type RequestArrayOwner
    Requests(-1 To 0, 5 To 6) As RequestHandle
End Type

Sub SeparateArrayOwners(ByVal Buffer As Any Ptr, ByVal Kind As Any Ptr, ByVal Comm As Any Ptr)
    Dim As RequestArrayOwner FirstOwner, SecondOwner
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @FirstOwner.Requests(-1, 5))
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @SecondOwner.Requests(-1, 5))
    WaitRequests(1, @FirstOwner.Requests(-1, 5), 0)
    WaitRequests(1, @SecondOwner.Requests(-1, 5), 0)
End Sub

Sub ReusedArrayField(ByRef Owner As RequestArrayOwner, ByVal Buffer As Any Ptr, ByVal Kind As Any Ptr, ByVal Comm As Any Ptr)
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @Owner.Requests(0, 6))
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @Owner.Requests(0, 6)) ' EXPECT: FBL-PAIR-008
    WaitRequests(1, @Owner.Requests(0, 6), 0)
End Sub

Sub BalancedArrayField(ByVal Buffer As Any Ptr, ByVal Kind As Any Ptr, ByVal Comm As Any Ptr)
    Dim As RequestArrayOwner Owner
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @Owner.Requests(-1, 5))
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @Owner.Requests(-1, 6))
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @Owner.Requests(0, 5))
    SendRequest(Buffer, 1, Kind, 0, 0, Comm, @Owner.Requests(0, 6))
    WaitRequests(4, @Owner.Requests(-1, 5), 0)
End Sub

' end of pointer_requests.bas
