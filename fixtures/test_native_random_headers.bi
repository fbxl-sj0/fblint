' Project: fb-linter native random policy fixtures
' File: test_native_random_headers.bi
' Purpose: Declare the native C rand surface under unrelated BASIC spellings.
' Responsibilities: Included C linkage and a named CRT algorithm constant.
' This file intentionally does NOT implement or execute a random generator.
#Pragma Once
Declare Function LibraryDraw Cdecl Alias "rand" () As Long
Const As Long CrtAlgorithm = 1
' end of test_native_random_headers.bi
