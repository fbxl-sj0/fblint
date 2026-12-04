' Project: fb-linter integer identity tests
' File: test_integer_identity_endpoints.bas
' Purpose: Exercise signed and unsigned native remainder endpoints.
' Responsibilities: Avoid signed-minimum Abs and retain exact native values.
' This file intentionally does NOT execute overflow-prone division.
#lang "fb"
Print CInt(-9223372036854775807) Mod CInt(-9223372036854775808) ' EXPECT-IDENTITY@34
Print CUInt(&h8000000000000000) Mod CUInt(&hffffffffffffffff) ' EXPECT-IDENTITY@33
' end of test_integer_identity_endpoints.bas
