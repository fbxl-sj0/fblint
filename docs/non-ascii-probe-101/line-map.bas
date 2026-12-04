#line 900 "logical-name.bas"
' Project: fb-linter literal source policy tests
' File: test_non_ascii_literals.bas
' Purpose: Separate non-ASCII spelling from compiler-decoded string values.
' Responsibilities: Physical literals, folding, comments and independent sites.
' This file intentionally does NOT execute its output or expand test macros.

Print "café" ' EXPECT-ASCII@7
Print !"世界" ' EXPECT-ASCII@7
Print $"€" ' EXPECT-ASCII@7
Const Greeting = "café" ' EXPECT-ASCII@18
Print Greeting
Print "plain" "é" ' EXPECT-ASCII@15
Print "é" "世界" ' EXPECT-ASCII@7 EXPECT-ASCII@11
Print ("é") ' EXPECT-ASCII@8
Print "é" + "é" ' EXPECT-ASCII@7 EXPECT-ASCII@13
Print !"\u20AC"
Print !"\U0001F642"
Print $"\u20AC"
Print "\u20AC"
Print "doubled ""é"" quote" ' EXPECT-ASCII@7
Print !"escaped \"é\" quote" ' EXPECT-ASCII@7
Print "🙂": Print "é" ' EXPECT-ASCII@7 EXPECT-ASCII@19
Print "plain" /' é in a real comment '/ "é" ' EXPECT-ASCII@41
Print "plain" _ ignored "é" is not a token
    "é" ' EXPECT-ASCII@5
Print "é" ' café, "世界" in a line comment; EXPECT-ASCII@7
/' "é" /' "世界" '/ '/
Rem "é" is comment text
#if 0
Print "é"
#endif
Print "ASCII"

' end of test_non_ascii_literals.bas
