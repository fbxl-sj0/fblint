''
'' Project: fb-linter regression fixtures
'' --------------------------------------
''
'' File: taint_storage_flow.bas
''
'' Purpose:
''
''     Exercise compiler-proven taint flow through aggregate storage and
''     bounded direct procedure summaries.
''
'' Responsibilities:
''
''     * retain exact positive sites for FBL-SEC-024 through FBL-SEC-026
''     * cover record fields, fixed arrays, direct aliases and calls
''     * keep guarded, overwritten and opaque neighbors quiet
''
'' This file intentionally does NOT contain:
''
''     * calls to the private test procedures
''     * dynamic-array, union, bit-field or indirect-call expectations
''     * automatic-fix expectations
''
#Lang "fb"

Extern "C"
    Declare Function c_getenv Alias "getenv" _
        (ByVal variable_name As Const ZString Ptr) As ZString Ptr
    Declare Function c_system Alias "system" _
        (ByVal command_text As Const ZString Ptr) As Long
    Declare Function c_getchar Cdecl Alias "getchar" () As Long
    Declare Function c_memset Alias "memset" _
        (ByVal destination As Any Ptr, ByVal fill_value As Long, _
         ByVal byte_count As UInteger) As Any Ptr
End Extern

Type TaintRecord
    command_pointer As ZString Ptr
    divisor_value As Integer
    extent_value As Integer
End Type

Private Function TaintedNumber() As Integer
    Return c_getchar()
End Function

Private Function IdentityNumber(ByVal value As Integer) As Integer
    Return value
End Function

Private Sub FillTainted(ByRef value As Integer)
    value = c_getchar()
End Sub

Private Sub FillClean(ByRef value As Integer)
    value = 11
End Sub

Private Sub MaybeFillTainted(ByRef value As Integer, _
    ByVal choose_input As Integer)
    If choose_input Then value = c_getchar()
End Sub

Private Function MaybeTainted(ByVal choose_input As Integer) As Integer
    If choose_input Then Return c_getchar()
    Return 13
End Function

Private Sub RecordCommandSink()
    Dim value As TaintRecord
    Dim status_code As Long

    value.command_pointer = c_getenv(@"FBLINT_TAINT_STORAGE")
    status_code = c_system(value.command_pointer) '' EXPECT: FBL-SEC-024
End Sub

Private Sub PointerArraySink()
    Dim values(0 To 1) As ZString Ptr
    Dim status_code As Long

    values(1) = c_getenv(@"FBLINT_TAINT_STORAGE")
    status_code = c_system(values(1)) '' EXPECT: FBL-SEC-024
End Sub

Private Sub RecordNumericSinks()
    Dim value As TaintRecord
    Dim allocation As Any Ptr
    Dim result_value As Integer

    value.extent_value = c_getchar()
    allocation = Allocate(value.extent_value) '' EXPECT: FBL-SEC-025
    If allocation <> 0 Then Deallocate(allocation)

    value.divisor_value = c_getchar()
    result_value = 100 \ value.divisor_value '' EXPECT: FBL-SEC-026
End Sub

Private Sub NumericArraySinks()
    Dim values(0 To 2) As Integer
    Dim allocation As Any Ptr
    Dim result_value As Integer

    values(1) = c_getchar()
    allocation = Allocate(values(1)) '' EXPECT: FBL-SEC-025
    If allocation <> 0 Then Deallocate(allocation)

    values(2) = c_getchar()
    result_value = 100 Mod values(2) '' EXPECT: FBL-SEC-026
End Sub

Private Sub AliasSinks()
    Dim value As TaintRecord
    Dim ByRef extent_alias As Integer = value.extent_value
    Dim ByRef divisor_alias As Integer = value.divisor_value
    Dim allocation As Any Ptr
    Dim result_value As Integer

    extent_alias = c_getchar()
    allocation = Allocate(value.extent_value) '' EXPECT: FBL-SEC-025
    If allocation <> 0 Then Deallocate(allocation)

    divisor_alias = c_getchar()
    result_value = 100 \ value.divisor_value '' EXPECT: FBL-SEC-026
End Sub

Private Sub DirectCallSinks()
    Dim value As TaintRecord
    Dim allocation As Any Ptr
    Dim result_value As Integer

    value.extent_value = TaintedNumber()
    allocation = Allocate(value.extent_value) '' EXPECT: FBL-SEC-025
    If allocation <> 0 Then Deallocate(allocation)

    value.divisor_value = c_getchar()
    result_value = 100 \ IdentityNumber(value.divisor_value) '' EXPECT: FBL-SEC-026

    FillTainted(value.divisor_value)
    result_value = 100 \ value.divisor_value '' EXPECT: FBL-SEC-026

    value.divisor_value = MaybeTainted(1)
    result_value = 100 Mod value.divisor_value '' EXPECT: FBL-SEC-026
End Sub

Private Sub RuntimeOutputSink()
    Dim value As TaintRecord
    Dim allocation As Any Ptr

    Input value.extent_value
    allocation = Allocate(value.extent_value) '' EXPECT: FBL-SEC-025
    If allocation <> 0 Then Deallocate(allocation)
End Sub

Private Sub BranchAndLoopSinks(ByVal choose_input As Integer)
    Dim value As TaintRecord
    Dim result_value As Integer

    value.divisor_value = 7
    If choose_input Then
        value.divisor_value = c_getchar()
    Else
        value.divisor_value = 3
    End If
    result_value = 100 \ value.divisor_value '' EXPECT: FBL-SEC-026

    For index_value As Integer = 0 To 2
        If index_value = 1 Then value.divisor_value = c_getchar()
    Next index_value
    result_value = 100 Mod value.divisor_value '' EXPECT: FBL-SEC-026
End Sub

Private Sub GuardedAndKilledControls()
    Dim value As TaintRecord
    Dim allocation As Any Ptr
    Dim result_value As Integer

    value.divisor_value = c_getchar()
    If value.divisor_value <> 0 Then
        result_value = 100 \ value.divisor_value
    End If

    value.extent_value = c_getchar()
    If value.extent_value >= 0 Then
        If value.extent_value <= 1024 Then
            allocation = Allocate(value.extent_value)
            If allocation <> 0 Then Deallocate(allocation)
        End If
    End If

    value.command_pointer = c_getenv(@"FBLINT_TAINT_STORAGE")
    value.command_pointer = @"reviewed"
    result_value = c_system(value.command_pointer)
End Sub

Private Sub StorageIsolationControls()
    Dim value As TaintRecord
    Dim values(0 To 2) As Integer
    Dim allocation As Any Ptr
    Dim result_value As Integer

    value.extent_value = c_getchar()
    value.divisor_value = 5
    result_value = 100 \ value.divisor_value

    value.divisor_value = c_getchar()
    value.extent_value = 16
    allocation = Allocate(value.extent_value)
    If allocation <> 0 Then Deallocate(allocation)

    values(0) = c_getchar()
    values(1) = 7
    result_value = 100 Mod values(1)

    values(2) = c_getchar()
    values(0) = 32
    allocation = Allocate(values(0))
    If allocation <> 0 Then Deallocate(allocation)

    value.divisor_value = c_getchar()
    c_memset(@value, 0, SizeOf(value))
    result_value = 100 \ value.divisor_value

    value.divisor_value = c_getchar()
    FillClean(value.divisor_value)
    result_value = 100 \ value.divisor_value

    value.divisor_value = 17
    MaybeFillTainted(value.divisor_value, 1)
    result_value = 100 \ value.divisor_value
End Sub

Private Sub OpaqueMutation(ByRef value As TaintRecord)
    value.divisor_value = c_getchar()
End Sub

Private Sub DynamicIndexControl(ByVal index_value As Integer)
    Dim values(0 To 2) As Integer
    Dim result_value As Integer

    values(index_value) = c_getchar()
    result_value = 100 \ values(0)
End Sub

Private Sub OpaqueControl()
    Dim value As TaintRecord
    Dim result_value As Integer

    OpaqueMutation(value)
    result_value = 100 \ value.divisor_value
End Sub

'' end of taint_storage_flow.bas
