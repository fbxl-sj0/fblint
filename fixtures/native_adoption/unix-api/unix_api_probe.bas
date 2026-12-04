''
'' Project: fb-linter Unix allocation portability qualification
'' File: unix_api_probe.bas
'' Purpose: Exercise zero-byte allocation calls and conservative controls.
'' Responsibilities: Native allocators, body-free C allocators and value flow.
'' This file intentionally does NOT execute the allocation calls.
''

#Lang "fb"

#Include Once "crt/stdlib.bi"

Extern "C"
    Declare Function reallocf CDecl Alias "reallocf" ( _
        ByVal Value As Any Ptr, ByVal Bytes As Size_T) As Any Ptr
    Declare Function stack_alloca CDecl Alias "alloca" ( _
        ByVal Bytes As Size_T) As Any Ptr
    Declare Function builtin_alloca CDecl Alias "__builtin_alloca" ( _
        ByVal Bytes As Size_T) As Any Ptr
    Declare Function builtin_aligned_alloca CDecl _
        Alias "__builtin_alloca_with_align" ( _
        ByVal Bytes As Size_T, ByVal AlignmentBits As Size_T) As Any Ptr
    Declare Function page_valloc CDecl Alias "valloc" ( _
        ByVal Bytes As Size_T) As Any Ptr
End Extern

Sub LiteralCases()
    Dim As Any Ptr Value

    Value = MAlloc(0)                         '' UNIX-API: malloc
    Value = CAlloc(0, 8)                      '' UNIX-API: calloc-count
    Value = CAlloc(4, 0)                      '' UNIX-API: calloc-size
    Value = ReAlloc(Value, 0)                 '' UNIX-API: realloc
    Value = reallocf(Value, 0)                '' UNIX-API: reallocf
    Value = stack_alloca(0)                   '' UNIX-API: alloca
    Value = builtin_alloca(0)                 '' UNIX-API: builtin-alloca
    Value = builtin_aligned_alloca(0, 128)    '' UNIX-API: aligned-alloca
    Value = page_valloc(0)                    '' UNIX-API: valloc

    Value = Allocate(0)                       '' UNIX-API: native-allocate
    Value = CAllocate(0, 8)                   '' UNIX-API: native-callocate-count
    Value = CAllocate(4, 0)                   '' UNIX-API: native-callocate-size

    '' FreeBASIC defines this form as release, and existing ownership rules
    '' deliberately rely on that contract.
    Value = ReAllocate(Value, 0)

    Value = MAlloc(1)
    Value = CAlloc(1, 8)
    Value = CAlloc(4, 1)
    Value = ReAlloc(Value, 1)
    Value = reallocf(Value, 1)
    Value = stack_alloca(1)
    Value = builtin_alloca(1)
    Value = builtin_aligned_alloca(1, 128)
    Value = page_valloc(1)
    Value = Allocate(1)
    Value = CAllocate(1, 8)
    Value = CAllocate(4, 1)
End Sub

Sub FlowCases(ByVal UnknownSize As Size_T)
    Dim As Any Ptr Value
    Dim As Size_T Bytes = 8

    Bytes = 0
    Value = MAlloc(Bytes)                      '' UNIX-API: flow-malloc
    Bytes = 8
    Value = MAlloc(Bytes)

    If UnknownSize > 10 Then
        Bytes = 0
    Else
        Bytes = 0
    End If
    Value = CAlloc(4, Bytes)                  '' UNIX-API: joined-calloc

    If UnknownSize > 10 Then
        Bytes = 0
    Else
        Bytes = 8
    End If
    Value = MAlloc(Bytes)

    Value = MAlloc(UnknownSize)
    Value = CAlloc(UnknownSize, 8)

    If UnknownSize = 0 Then
        Value = MAlloc(UnknownSize)             '' UNIX-API: guarded-malloc
        Value = CAlloc(4, UnknownSize)          '' UNIX-API: guarded-calloc
    End If
    If UnknownSize <> 0 Then
        Value = MAlloc(UnknownSize)
    End If
    Value = MAlloc(UnknownSize And 0)           '' UNIX-API: known-bits-malloc
End Sub

'' Same spelling and signature with a source body is not the external API.
Function LocalMalloc CDecl Alias "local_malloc" ( _
    ByVal Bytes As Size_T) As Any Ptr
    Return 0
End Function

Sub IdentityControls()
    Dim As Any Ptr Value
    Value = LocalMalloc(0)
End Sub

'' end of unix_api_probe.bas
