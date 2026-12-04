' Project: fb-linter facade policy fixtures
' File: test_facade_api.bi
' Purpose: Supply imported API content that the facade itself does not define.
' Responsibilities: Namespace, type and procedure definitions in a separate file.
' This file intentionally does NOT execute the fixture subjects.
#pragma once
Namespace ImportedApi
    Type ApiRecord
        value As Long
    End Type
    Function ApiResult() As Long
        Return 1
    End Function
End Namespace
' end of test_facade_api.bi
