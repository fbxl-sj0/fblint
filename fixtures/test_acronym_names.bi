' Project: fb-linter declaration spelling tests
' File: test_acronym_names.bi
' Purpose: Exercise included and nested type declarations with original case.
' Responsibilities: Namespace ownership, included macros and external-name controls.
' This file intentionally does NOT declare an external ABI.
#Pragma Once
Namespace NamingScope
    Private Sub IncludedControls()
        Type URI As Long ' EXPECT:URI=Uri
    End Sub
    Type PublicXML As Long ' PUBLIC-AGGRESSIVE:PublicXML=PublicXml
    Private Enum RPC Explicit ' EXPECT:RPC=Rpc
        UDP, TcpValue ' EXPECT:UDP=Udp
    End Enum
End Namespace
#Macro HeaderType()
    Type SSH
        DataValue As Long
    End Type
#EndMacro
Private Sub IncludedMacroControls()
    HeaderType() ' MACRO-EXPECT:SSH=Ssh
End Sub

' end of test_acronym_names.bi
