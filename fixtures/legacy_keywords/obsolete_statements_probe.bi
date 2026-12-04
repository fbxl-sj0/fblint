' Project: fb-linter legacy statement audit
' File: obsolete_statements_probe.bi
' Purpose: Observe included legacy statements independently of root spelling.
' Responsibilities: Callee declaration and included call/assignment ownership.
' This file intentionally does NOT execute legacy statements.
#Ifndef OBSOLETE_STATEMENTS_PROBE_BI
#Define OBSOLETE_STATEMENTS_PROBE_BI
DefInt A-C ' EXPECT-LEGACY:FBL-DECL-017:DefInt
Sub Receive(ByVal Value As Long)
End Sub
Sub IncludedNeverRun()
    Dim Item As Long
    Let Item = 2 ' EXPECT-LEGACY:FBL-COMP-007:Let
    Call Receive(1) ' EXPECT-LEGACY:FBL-COMP-008:Call
End Sub
#EndIf
' end of obsolete_statements_probe.bi
