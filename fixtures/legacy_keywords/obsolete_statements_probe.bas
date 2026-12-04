' Project: fb-linter legacy statement audit
' File: obsolete_statements_probe.bas
' Purpose: Observe parser-owned legacy keyword and configuration evidence.
' Responsibilities: Inline, continued, expanded and included statement probes.
' This file intentionally does NOT prescribe a rewrite or execute these calls.
#Lang "fblite"
#Include Once "obsolete_statements_probe.bi"
#Define LegacyInvoke Call Receive(1)
#Define LegacyAssign Let Item = 4
#Macro LegacyBoth
    Let Item = 5
    Call Receive(2)
#EndMacro
Sub NeverRun()
    Dim Item As Long
    Let Item = 1 ' EXPECT-LEGACY:FBL-COMP-007:Let
    If Item = 0 Then Let Item = 2 Else Call Receive(3) ' EXPECT-LEGACY:FBL-COMP-007:Let; EXPECT-LEGACY:FBL-COMP-008:Call
    Let Item = _ ' EXPECT-LEGACY:FBL-COMP-007:Let
        3
    Call Receive( _ ' EXPECT-LEGACY:FBL-COMP-008:Call
        4)
    LegacyInvoke ' EXPECT-LEGACY:FBL-COMP-008:LegacyInvoke
    LegacyAssign ' EXPECT-LEGACY:FBL-COMP-007:LegacyAssign
    LegacyBoth ' EXPECT-LEGACY:FBL-COMP-007:LegacyBoth; EXPECT-LEGACY:FBL-COMP-008:LegacyBoth
    ' FB-LINTER: DISABLE-NEXT-LINE FBL-COMP-007
    Let Item = 7 ' EXPECT-LEGACY-SUPPRESSED:FBL-COMP-007:Let
    Item = 6
    Receive(5)
End Sub
#If 0
Let UndeclaredItem = 10
Call UndeclaredProcedure()
#EndIf
End 0
' end of obsolete_statements_probe.bas
