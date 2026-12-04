' Project: fb-linter bidirectional context fixtures
' File: test_bidi_values.bas
' Purpose: Exercise compiler-decoded strings without raw hidden characters.
' Responsibilities: Escapes, folding, wide values and literal boundaries.
' This file intentionally does NOT calculate expected values in the linter.
#Lang "fb"

Print !"\u202eunsafe"                 ' EXPECT: FBL-SEC-015@7
Print !"\u202esafe\u202c"
Print !"\u2067\u202eisolated\u2069"
Print !"\u2067\u202ewrong closer\u202c" ' EXPECT: FBL-SEC-015@7
Print !"\u202e" "adjacent"             ' EXPECT: FBL-SEC-015@7
Print !"\u202e" + "joined"             ' EXPECT: FBL-SEC-015@7
Print !"\u202e\0after nul"              ' EXPECT: FBL-SEC-015@7
Print !"\u202e\nafter newline"
Print WStr(!"\u202eunsafe wide")        ' EXPECT: FBL-SEC-015@12
Print WStr(!"\u202esafe wide\u202c")
Print $"\u202eliteral backslash"
Const AliasedText = !"\u202ealias"       ' EXPECT: FBL-SEC-015@21
Print AliasedText
Print Chr(226, 128, 174) + "folded"
Print !"\u202e" + !"\u202c"             ' EXPECT: FBL-SEC-015@7
Print !"\u202c\u2069extra closers"
Print !"\&hE2\&h80\&hAE" "narrow adjacent" ' EXPECT: FBL-SEC-015@7
' end of test_bidi_values.bas
