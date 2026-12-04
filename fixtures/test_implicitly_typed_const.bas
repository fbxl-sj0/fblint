' Project: fb-linter regression fixtures
' ---------------------------------------
'
' File: test_implicitly_typed_const.bas
'
' Purpose:
'
'     Verify the opt-in inferred-Const-type check only reports compiler-
'     confirmed declarations without an explicit type.
'
' Responsibilities:
'
'     - cover inferred and explicitly typed constant declarations
'     - preserve continuations and grouped or colon-separated declarations
'
' This file intentionally does NOT contain:
'
'     - runtime behavior beyond keeping the declared symbols used
'     - compiler or linter implementation logic
'
#lang "fb"

Const inferred_integer = 7 ' EXPECT: FBL-DECL-018
Const inferred_string = "alpha, beta; AS Integer" ' EXPECT: FBL-DECL-018
Const inferred_expression = (7 + (2 * 3)) ' EXPECT: FBL-DECL-018
Const continued_inferred = _ ' EXPECT: FBL-DECL-018
    (11 + 12)
Const explicitly_typed As Integer = 3
Const AS Integer prefix_typed_value = 5
' In modern fb, suffixes are ignored and do not give these constants a type.
Const suffix_integer% = 6 ' EXPECT: FBL-DECL-018
Const suffix_string$ = "typed by suffix" ' EXPECT: FBL-DECL-018
Const suffix_long& = 7 ' EXPECT: FBL-DECL-018
Const suffix_single! = 2.5 ' EXPECT: FBL-DECL-018
Const suffix_double# = 3.5 ' EXPECT: FBL-DECL-018
Const multiple_first = 8, multiple_second = 9 ' EXPECT: FBL-DECL-018 x2
Const colon_statement = 10: Print colon_statement ' EXPECT: FBL-DECL-018

Print inferred_integer, inferred_string, inferred_expression
Print continued_inferred
Print explicitly_typed, prefix_typed_value
Print suffix_integer, suffix_string, suffix_long, suffix_single, suffix_double
Print multiple_first, multiple_second

' end of test_implicitly_typed_const.bas
