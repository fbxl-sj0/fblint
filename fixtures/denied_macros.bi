' Project: fb-linter configured macro tests
' File: denied_macros.bi
' Purpose: Give a policy a real included definition and physical uses.
' Responsibilities: Header sites, duplicate includes and narrow suppression.
' This file intentionally does NOT implement a macro parser.
#Pragma Once

#Define HeaderDenied 4
#Define NeverInvoked 9
Function MacroHeaderUse() As Integer
    Return HeaderDenied ' EXPECT-MACRO:HeaderDenied/HEADERDENIED
End Function
Function MacroHeaderSuppressed() As Integer
    ' fblint: disable-next-line FBL-PP-004
    Return HeaderDenied ' EXPECT-MACRO-SUPPRESSED:HeaderDenied/HEADERDENIED
End Function
' end of denied_macros.bi
