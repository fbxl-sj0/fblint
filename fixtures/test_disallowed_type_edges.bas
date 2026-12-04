' Project: fb-linter configured type policy
' File: test_disallowed_type_edges.bas
' Purpose: Check allocation, explicit construction and namespace separation.
' Responsibilities: Native named type uses outside ordinary AS declarations.
' This file intentionally does NOT execute allocations or constructors.
#lang "fb"
Namespace Forbidden
    Type RecordType
        value As Long
        Declare Constructor(ByVal payload As Long = 0)
    End Type
End Namespace
Namespace Allowed
    Type RecordType
        value As Long
    End Type
End Namespace
Constructor Forbidden.RecordType(ByVal payload As Long) ' TYPE: RecordType,1
    value = payload
End Constructor
Dim created As Forbidden.RecordType = Forbidden.RecordType(4) ' TYPE: RecordType,1;RecordType,2
Dim allocated As Any Ptr = New Forbidden.RecordType() ' TYPE: RecordType,1
Dim queried As UInteger = SizeOf(Forbidden.RecordType) ' TYPE: RecordType,1
Dim casted As Any Ptr = CPtr(Forbidden.RecordType Ptr, 0) ' TYPE: RecordType,1
Dim allowed_value As Allowed.RecordType
' end of test_disallowed_type_edges.bas
