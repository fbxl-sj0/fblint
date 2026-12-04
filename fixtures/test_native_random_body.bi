' Project: fb-linter native random policy fixtures
' File: test_native_random_body.bi
' Purpose: Exercise physical locations in included executable BASIC.
' Responsibilities: C calls and runtime selections owned by this include file.
' This file intentionally does NOT declare imported APIs.
SampleValue = LibraryDraw() ' RANDOM:LibraryDraw:1
Randomize , 1 ' RANDOM:Randomize:1
' end of test_native_random_body.bi
