' Project: fb-linter legacy statement audit
' File: legacy_def_probe.bas
' Purpose: Observe all compiler-supported initial-letter type keywords.
' Responsibilities: Exact lexer names, accepted dialects and generated directives.
' This file intentionally does NOT infer the types of undeclared identifiers.
#Lang "fblite"
#Define DefaultOnce DefInt A-C
DefByte A ' EXPECT-LEGACY:FBL-DECL-017:DefByte
DefUByte A ' EXPECT-LEGACY:FBL-DECL-017:DefUByte
DefShort A ' EXPECT-LEGACY:FBL-DECL-017:DefShort
DefUShort A ' EXPECT-LEGACY:FBL-DECL-017:DefUShort
DefInt A ' EXPECT-LEGACY:FBL-DECL-017:DefInt
DefUInt A ' EXPECT-LEGACY:FBL-DECL-017:DefUInt
DefLng A ' EXPECT-LEGACY:FBL-DECL-017:DefLng
DefULng A ' EXPECT-LEGACY:FBL-DECL-017:DefULng
DefLongInt A ' EXPECT-LEGACY:FBL-DECL-017:DefLongInt
DefULongInt A ' EXPECT-LEGACY:FBL-DECL-017:DefULongInt
DefSng A ' EXPECT-LEGACY:FBL-DECL-017:DefSng
DefDbl A ' EXPECT-LEGACY:FBL-DECL-017:DefDbl
DefStr A ' EXPECT-LEGACY:FBL-DECL-017:DefStr
#If 1
DefaultOnce ' EXPECT-LEGACY:FBL-DECL-017:DefaultOnce
#EndIf
End 0
' end of legacy_def_probe.bas
