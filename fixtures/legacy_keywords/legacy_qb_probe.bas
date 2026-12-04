' Project: fb-linter legacy statement audit
' File: legacy_qb_probe.bas
' Purpose: Observe numeric labels before accepted legacy statements.
' Responsibilities: Real QB parser ownership, not a source-prefix guess.
' This file intentionally does NOT execute a process-termination API.
#Lang "qb"
DefInt A-Z ' EXPECT-LEGACY:FBL-DECL-017:DefInt
Dim Item As Integer
10 Let Item = 1 ' EXPECT-LEGACY:FBL-COMP-007:Let
20 Let Item = _ ' EXPECT-LEGACY:FBL-COMP-007:Let
    2
30 DefDbl A-C ' EXPECT-LEGACY:FBL-DECL-017:DefDbl
End 0
' end of legacy_qb_probe.bas
