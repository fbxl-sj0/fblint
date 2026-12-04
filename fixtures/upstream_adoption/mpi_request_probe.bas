' Project: fb-linter MPI request lifecycle qualification
' File: mpi_request_probe.bas
' Purpose: Measure compiler facts for MPI nonblocking and wait operations.
' Responsibilities: Expose scalar, field, array, branch and lifetime cases.
' This file intentionally does NOT link or execute an MPI implementation.

Type MpiRequest As Long

Declare Function MPI_Isend Cdecl Alias "MPI_Isend" ( _
    ByVal BufferValue As Const Any Ptr, ByVal CountValue As Long, _
    ByVal DataTypeValue As Any Ptr, ByVal Destination As Long, _
    ByVal TagValue As Long, ByVal Communicator As Any Ptr, _
    ByRef RequestValue As MpiRequest) As Long
Declare Function MPI_Irecv Cdecl Alias "MPI_Irecv" ( _
    ByVal BufferValue As Any Ptr, ByVal CountValue As Long, _
    ByVal DataTypeValue As Any Ptr, ByVal SourceRank As Long, _
    ByVal TagValue As Long, ByVal Communicator As Any Ptr, _
    ByRef RequestValue As MpiRequest) As Long
Declare Function MPI_Ibarrier Cdecl Alias "MPI_Ibarrier" ( _
    ByVal Communicator As Any Ptr, _
    ByRef RequestValue As MpiRequest) As Long
Declare Function MPI_Wait Cdecl Alias "MPI_Wait" ( _
    ByRef RequestValue As MpiRequest, ByVal StatusValue As Any Ptr) As Long
Declare Function MPI_Waitall Cdecl Alias "MPI_Waitall" ( _
    ByVal CountValue As Long, ByVal RequestValues As MpiRequest Ptr, _
    ByVal StatusValues As Any Ptr) As Long

Type RequestHolder
    RequestValue As MpiRequest
End Type

Sub MatchedRequest()
    Dim RequestValue As MpiRequest
    MPI_Isend 0, 0, 0, 0, 0, 0, RequestValue
    MPI_Wait RequestValue, 0
End Sub

Sub DoubleNonblocking()
    Dim RequestValue As MpiRequest
    MPI_Isend 0, 0, 0, 0, 0, 0, RequestValue
    MPI_Irecv 0, 0, 0, 0, 0, 0, RequestValue
    MPI_Wait RequestValue, 0
End Sub

Sub UnmatchedWait()
    Dim RequestValue As MpiRequest
    MPI_Wait RequestValue, 0
End Sub

Sub MissingWait()
    Dim RequestValue As MpiRequest
    MPI_Ibarrier 0, RequestValue
End Sub

Sub BranchMissingWait(ByVal CompleteRequest As Integer)
    Dim RequestValue As MpiRequest
    MPI_Ibarrier 0, RequestValue
    If CompleteRequest Then MPI_Wait RequestValue, 0
End Sub

Sub ReusedAfterWait()
    Dim RequestValue As MpiRequest
    MPI_Ibarrier 0, RequestValue
    MPI_Wait RequestValue, 0
    MPI_Ibarrier 0, RequestValue
    MPI_Wait RequestValue, 0
End Sub

Sub FieldRequest()
    Dim Holder As RequestHolder
    MPI_Ibarrier 0, Holder.RequestValue
    MPI_Ibarrier 0, Holder.RequestValue
End Sub

Sub ArrayRequests()
    Dim Requests(0 To 1) As MpiRequest
    MPI_Ibarrier 0, Requests(0)
    MPI_Waitall 2, @Requests(0), 0
End Sub

Sub UnknownIndex(ByVal IndexValue As Integer)
    Dim Requests(0 To 1) As MpiRequest
    MPI_Ibarrier 0, Requests(IndexValue)
    MPI_Waitall 2, @Requests(0), 0
End Sub

' end of mpi_request_probe.bas
