' Project: fb-linter declaration spelling tests
' File: test_acronym_names.bas
' Purpose: Exercise accepted type names without confusing lookup case with spelling.
' Responsibilities: Aggregate, alias, enum, macro, visibility and naming controls.
' This file intentionally does NOT impose a project convention or rename APIs.
#Lang "fb"
#Include Once "test_acronym_names.bi"

Private Sub TypeControls()
Type HTTP ' EXPECT:HTTP=Http
    DataValue As Long
End Type
Union SQL ' EXPECT:SQL=Sql
    DataValue As Long
End Union
Type XML As Long ' EXPECT:XML=Xml
Type XML As Long ' EXPECT:XML=Xml
Type HTTPResponse ' AGGRESSIVE:HTTPResponse=HttpResponse
    DataValue As Long
End Type
Type SqlIO As Long ' AGGRESSIVE:SqlIO=SqlIo
Type _URLValue As Long ' AGGRESSIVE:_URLValue=_UrlValue
Type AB As Long ' AGGRESSIVE:AB=Ab
Type ABc As Long
Type lowerHTTP As Long
Type snake_HTTP As Long
Type Http2 As Long
Type ALL_1 As Long ' AGGRESSIVE:ALL_1=AlL_1

Enum API Explicit ' EXPECT:API=Api
    HTTP, XMLPayload, IO, MixedCase ' EXPECT:HTTP=Http; AGGRESSIVE:XMLPayload=XmlPayload; AGGRESSIVE:IO=Io
End Enum
Const OrdinaryConst As API = API.HTTP
Dim OrdinaryVariable As Long
Enum
    ANONYMOUS_CONSTANT
End Enum
End Sub

Type PublicHTTP ' PUBLIC-AGGRESSIVE:PublicHTTP=PublicHttp
    HTTP As Long
Private:
    Type RPC ' EXPECT:RPC=Rpc
        DataValue As Long
    End Type
Public:
    Type URL ' PUBLIC-EXPECT:URL=Url
        DataValue As Long
    End Type
End Type
Enum PublicAPI Explicit ' PUBLIC-AGGRESSIVE:PublicAPI=PublicApi
    XML, JsonValue ' PUBLIC-EXPECT:XML=Xml
End Enum
Private Sub LocalControl()
    Type JSON ' EXPECT:JSON=Json
        DataValue As Long
    End Type
    Type LocalHTTP As Long ' AGGRESSIVE:LocalHTTP=LocalHttp
    Dim HTTP As JSON
End Sub
Private Sub PROCEDUREControl()
End Sub

Extern "C"
    Type FOREIGN_API
        HTTP As Long
    End Type
    Enum FOREIGN_ENUM
        FOREIGN_MEMBER
    End Enum
End Extern
Private Type ABIType Alias "HTTP"
    DataValue As Long
End Type

#Macro BuildType(Token)
    Type Token
        DataValue As Long
    End Type
#EndMacro
#Macro DirectType()
    Type UDP
        DataValue As Long
    End Type
#EndMacro
#Define TypeName MQTT
Private Sub MacroControls()
BuildType(TCP) ' MACRO-EXPECT:TCP=Tcp
BuildType(HttpGenerated)
DirectType() ' MACRO-EXPECT:UDP=Udp
BuildType(TypeName) ' MACRO-EXPECT:MQTT=Mqtt
End Sub

Private Sub PhysicalControls()
' fblint: disable-next-line FBL-NAME-011
Type TLS As Long ' SUPPRESSED-EXPECT:TLS=Tls
Const UnicodeOffset = "𝄞": Type DNS As Long ' EXPECT:DNS=Dns
#Line 500 "not-a-physical-name.bas"
Type FTP As Long ' EXPECT:FTP=Ftp
End Sub

' end of test_acronym_names.bas
