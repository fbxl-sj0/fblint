''
'' Project: fb-linter C string semantic probes
'' ---------------------------------------------
''
'' File: test_c_string_include_root.bas
''
'' Purpose:
''
''     Compile the physical include-file C string call sites.
''
'' Responsibilities:
''
''     * declare the selected bodyless C API
''     * establish one semantic root for test_c_string_include.bi
''
'' This file intentionally does NOT contain:
''
''     * duplicate call-site expectations
''     * runtime execution
''     * source-name-only API selection
''
#Lang "fb"

Extern "C"
    Declare Function IncludeMemcpy Alias "memcpy" ( _
        ByVal Destination As Any Ptr, ByVal Source As Any Ptr, _
        ByVal ByteCount As UInteger) As Any Ptr
End Extern

#Include Once "test_c_string_include.bi"

'' end of test_c_string_include_root.bas
