''
'' Project: fb-linter C string semantic probes
'' ---------------------------------------------
''
'' File: test_c_string_include.bi
''
'' Purpose:
''
''     Provide physical include-file C string call sites.
''
'' Responsibilities:
''
''     * retain include source identity for null and byte-read diagnostics
''     * exercise a call whose declaration is owned by the including root
''
'' This file intentionally does NOT contain:
''
''     * standalone declarations
''     * runtime execution
''     * shared linter configuration
''
#Ifndef TEST_C_STRING_INCLUDE_BI
#Define TEST_C_STRING_INCLUDE_BI

Sub IncludedCStringRead()
    Dim DestinationBytes(0 To 3) As UByte
    Dim SourceBytes(0 To 3) As UByte = Any
    Dim As Any Ptr ResultPointer
    ResultPointer = IncludeMemcpy(@DestinationBytes(0), @SourceBytes(0), 1)
    ResultPointer = IncludeMemcpy(0, @SourceBytes(0), 1)
End Sub

#EndIf
'' end of test_c_string_include.bi
