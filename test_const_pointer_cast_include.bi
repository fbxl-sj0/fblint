' Project: FBLint regression tests
' --------------------------------
'
' File: test_const_pointer_cast_include.bi
'
' Purpose:
'
'     Provide a constness discard in an included source file.
'
' Responsibilities:
'
'     - verify compiler-warning source-path filtering
'
' This file intentionally does NOT contain:
'
'     - executable test logic

#Ifndef TEST_CONST_POINTER_CAST_INCLUDE_BI
#Define TEST_CONST_POINTER_CAST_INCLUDE_BI

Dim As Const Integer IncludeValue = 3
Dim As Const Integer Ptr IncludeReadOnlyPointer = @IncludeValue
Dim As Integer Ptr IncludeWritablePointer = _
    Cast(Integer Ptr, IncludeReadOnlyPointer) ' FB-LINTER: DISABLE-LINE FBL-INC-005 -- test-only include initializer

#Endif

' end of test_const_pointer_cast_include.bi
