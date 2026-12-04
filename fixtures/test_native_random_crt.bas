' Project: fb-linter native random policy fixtures
' File: test_native_random_crt.bas
' Purpose: Verify real CRT and FreeBASIC random generator declarations.
' Responsibilities: Actual header aliases, CRT mode and a different-generator control.
' This file intentionally does NOT execute or certify cryptographic randomness.
#Lang "fb"
#Include Once "crt/stdlib.bi"
#Include Once "fbprng.bi"
Dim As Long SampleValue = rand() ' RANDOM:rand:1
Randomize 123, FB.FB_RND_CRT ' RANDOM:Randomize:1
Randomize 123, FB.FB_RND_MTWIST
' end of test_native_random_crt.bas
