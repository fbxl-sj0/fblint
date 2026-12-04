' Project: fb-linter facade policy fixtures
' File: test_facade_header.bi
' Purpose: Distinguish aggregation from the facade's own active code.
' Responsibilities: Direct imports, native definitions, nested and generated code.
' This file intentionally does NOT claim imports or CPP metadata are pure.
#pragma once
#include "test_facade_api.bi" ' STRICT: "test_facade_api.bi"
Using ImportedApi ' STRICT: Using
#define FACADE_METADATA_VALUE 1
Const OwnValue As Long = 1 ' NORMAL: Const
Sub OwnRoutine() ' NORMAL: Sub
    #include "test_facade_nested.bi"
    Print "body is represented by its owning definition"
End Sub
Namespace OwnArea ' NORMAL: Namespace
    Dim own_storage As Long
End Namespace
#macro GenerateFacadeCode()
    Print "generated own content"
#endmacro
GenerateFacadeCode() ' NORMAL: GenerateFacadeCode
#if 0
    Print "inactive content"
#endif
' end of test_facade_header.bi
