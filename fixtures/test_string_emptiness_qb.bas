' Project: fb-linter native string emptiness tests
' File: test_string_emptiness_qb.bas
' Purpose: Exercise actual QB LEN and INTEGER width selection.
' Responsibilities: Dynamic content lengths and fixed-string controls.
' This file intentionally does NOT rely on modern QB-incompatible declarations.
#Lang "qb"
Dim TextValue As String
Dim FixedText As String * 20
Print Len(TextValue) = 0 ' EXPECT-LEN:=:1
Print Len(TextValue) <> 0 ' EXPECT-LEN:<>:1
Print Len(TextValue) < 1 ' EXPECT-LEN:<:1
Print 0 < Len(TextValue) ' EXPECT-LEN:<:1
Print Len(FixedText) = 0
Print CInt(Len(TextValue)) = 0
' end of test_string_emptiness_qb.bas
