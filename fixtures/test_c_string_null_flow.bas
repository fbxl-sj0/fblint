''
'' Project: fb-linter C string semantic probes
'' ---------------------------------------------
''
'' File: test_c_string_null_flow.bas
''
'' Purpose:
''
''     Exercise path-sensitive null arguments to compiler-selected C APIs.
''
'' Responsibilities:
''
''     * distinguish unconstrained parameters from concrete null paths
''     * verify equality and inequality guard refinement
''     * verify branch joins, reassignment and zero-count exemptions
''
'' This file intentionally does NOT contain:
''
''     * raw-memory bounds or lifetime probes
''     * calls selected only by their source spelling
''     * runtime assertions
''
#Lang "fb"

'' -------------------------------------------------------------------------
'' Bodyless C declaration
'' -------------------------------------------------------------------------

Extern "C"
    Declare Function NullFlowMemcpy Alias "memcpy" ( _
        ByVal Destination As Any Ptr, ByVal Source As Any Ptr, _
        ByVal ByteCount As UInteger) As Any Ptr
End Extern

'' -------------------------------------------------------------------------
'' Parameter and guard states
'' -------------------------------------------------------------------------

Sub UnknownInput(ByVal SourcePointer As Any Ptr)
    Dim DestinationBytes(0 To 3) As UByte
    Dim As Any Ptr ResultPointer
    ResultPointer = NullFlowMemcpy(@DestinationBytes(0), SourcePointer, 1)
End Sub

Sub EqualityNullPath(ByVal SourcePointer As Any Ptr)
    Dim DestinationBytes(0 To 3) As UByte
    Dim As Any Ptr ResultPointer
    If SourcePointer = 0 Then
        ResultPointer = NullFlowMemcpy(@DestinationBytes(0), SourcePointer, 1)
    End If
End Sub

Sub InequalityNonNullPath(ByVal SourcePointer As Any Ptr)
    Dim DestinationBytes(0 To 3) As UByte
    Dim As Any Ptr ResultPointer
    If SourcePointer <> 0 Then
        ResultPointer = NullFlowMemcpy(@DestinationBytes(0), SourcePointer, 1)
    End If
End Sub

'' -------------------------------------------------------------------------
'' Assignments and control-flow joins
'' -------------------------------------------------------------------------

Sub ExplicitNull()
    Dim DestinationBytes(0 To 3) As UByte
    Dim As Any Ptr SourcePointer = 0
    Dim As Any Ptr ResultPointer
    ResultPointer = NullFlowMemcpy(@DestinationBytes(0), SourcePointer, 1)
End Sub

Sub ExplicitNullMerge(ByVal ChooseNull As Integer)
    Dim DestinationBytes(0 To 3) As UByte
    Dim SourceBytes(0 To 3) As UByte = {1, 2, 3, 4}
    Dim As Any Ptr SourcePointer = @SourceBytes(0)
    Dim As Any Ptr ResultPointer
    If ChooseNull Then SourcePointer = 0
    ResultPointer = NullFlowMemcpy(@DestinationBytes(0), SourcePointer, 1)
End Sub

Sub MergeThenGuard(ByVal ChooseNull As Integer)
    Dim DestinationBytes(0 To 3) As UByte
    Dim SourceBytes(0 To 3) As UByte = {1, 2, 3, 4}
    Dim As Any Ptr SourcePointer = @SourceBytes(0)
    Dim As Any Ptr ResultPointer
    If ChooseNull Then SourcePointer = 0
    If SourcePointer <> 0 Then
        ResultPointer = NullFlowMemcpy(@DestinationBytes(0), SourcePointer, 1)
    End If
End Sub

Sub ReassignedNonNull()
    Dim DestinationBytes(0 To 3) As UByte
    Dim SourceBytes(0 To 3) As UByte = {1, 2, 3, 4}
    Dim As Any Ptr SourcePointer = 0
    Dim As Any Ptr ResultPointer
    SourcePointer = @SourceBytes(0)
    ResultPointer = NullFlowMemcpy(@DestinationBytes(0), SourcePointer, 1)
End Sub

Sub ZeroCountExemption()
    Dim DestinationBytes(0 To 3) As UByte
    Dim As Any Ptr SourcePointer = 0
    Dim As Any Ptr ResultPointer
    ResultPointer = NullFlowMemcpy(@DestinationBytes(0), SourcePointer, 0)
End Sub

'' -------------------------------------------------------------------------
'' Initialization and terminating guards
'' -------------------------------------------------------------------------

Sub ImmutableNullAlias()
    Dim DestinationBytes(0 To 3) As UByte
    Dim As Any Ptr NullBase = 0
    Dim As Any Ptr SourcePointer = NullBase
    Dim As Any Ptr ResultPointer
    ResultPointer = NullFlowMemcpy(@DestinationBytes(0), SourcePointer, 1)
End Sub

Sub ImmutableAddressAlias()
    Dim DestinationBytes(0 To 3) As UByte
    Dim SourceBytes(0 To 3) As UByte = {1, 2, 3, 4}
    Dim As Any Ptr AddressBase = @SourceBytes(0)
    Dim As Any Ptr SourcePointer = AddressBase
    Dim As Any Ptr ResultPointer
    ResultPointer = NullFlowMemcpy(@DestinationBytes(0), SourcePointer, 1)
End Sub

Sub DefaultNullInitialization()
    Dim DestinationBytes(0 To 3) As UByte
    Dim As Any Ptr SourcePointer
    Dim As Any Ptr ResultPointer
    ResultPointer = NullFlowMemcpy(@DestinationBytes(0), SourcePointer, 1)
End Sub

Sub DeliberatelyUninitialized()
    Dim DestinationBytes(0 To 3) As UByte
    Dim As Any Ptr SourcePointer = Any
    Dim As Any Ptr ResultPointer
    ResultPointer = NullFlowMemcpy(@DestinationBytes(0), SourcePointer, 1)
End Sub

Sub NullPathTerminates(ByVal SourcePointer As Any Ptr)
    Dim DestinationBytes(0 To 3) As UByte
    Dim As Any Ptr ResultPointer
    If SourcePointer = 0 Then Exit Sub
    ResultPointer = NullFlowMemcpy(@DestinationBytes(0), SourcePointer, 1)
End Sub

Sub NonNullPathTerminates(ByVal SourcePointer As Any Ptr)
    Dim DestinationBytes(0 To 3) As UByte
    Dim As Any Ptr ResultPointer
    If SourcePointer <> 0 Then Exit Sub
    ResultPointer = NullFlowMemcpy(@DestinationBytes(0), SourcePointer, 1)
End Sub

Sub BothArmsAssign(ByVal ChooseNull As Integer)
    Dim DestinationBytes(0 To 3) As UByte
    Dim SourceBytes(0 To 3) As UByte = {1, 2, 3, 4}
    Dim As Any Ptr SourcePointer = Any
    Dim As Any Ptr ResultPointer
    If ChooseNull Then
        SourcePointer = 0
    Else
        SourcePointer = @SourceBytes(0)
    End If
    ResultPointer = NullFlowMemcpy(@DestinationBytes(0), SourcePointer, 1)
End Sub

'' end of test_c_string_null_flow.bas
