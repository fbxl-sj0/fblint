' Project: fb-linter environment key casing fixtures
' File: test_environment_casing.bas
' Purpose: Distinguish actual environment keys from values and function names.
' Responsibilities: Native queries/setters, C aliases, constants and exceptions.
' This file intentionally does NOT execute or change the process environment.
#lang "fb"
Extern "C"
    Declare Function read_key Alias "getenv" (ByVal As Const ZString Ptr) As ZString Ptr
    Declare Function read_secure Alias "secure_getenv" (ByVal As Const ZString Ptr) As ZString Ptr
    Declare Function write_key Alias "setenv" (ByVal As Const ZString Ptr, ByVal As Const ZString Ptr, ByVal As Long) As Long
    Declare Function remove_key Alias "unsetenv" (ByVal As Const ZString Ptr) As Long
    Declare Function write_pair Alias "putenv" (ByVal As ZString Ptr) As Long
    Declare Function read_default Alias "getenv" (ByRef As Const ZString = "default_lower") As ZString Ptr
    Declare Function wrong_return Alias "getenv" (ByVal As Const ZString Ptr) As Long
    Declare Function wrong_alias Alias "GETENV" (ByVal As Const ZString Ptr) As ZString Ptr
    #If Defined(__FB_WIN32__) OrElse Defined(__FB_WIN64__)
        Declare Function read_wide Alias "_wgetenv" (ByVal As Const WString Ptr) As WString Ptr
        Declare Function write_crt Alias "_putenv" (ByVal As Const ZString Ptr) As Long
        Declare Function write_secure Alias "_putenv_s" (ByVal As Const ZString Ptr, ByVal As Const ZString Ptr) As Long
        Declare Function write_wide Alias "_wputenv" (ByVal As Const WString Ptr) As Long
        Declare Function write_wide_secure Alias "_wputenv_s" (ByVal As Const WString Ptr, ByVal As Const WString Ptr) As Long
    #EndIf
End Extern
Const LowerKey = "lower_key"
#Define MacroKey "macro_key"
#Define KeyIdentity(x) (x)
#Macro ReadExpandedKey()
    text_value = Environ("expanded_key")
#EndMacro

Namespace LocalCode
    Function getenv(ByVal KeyText As Const ZString Ptr) As ZString Ptr
        Return 0
    End Function
End Namespace

Sub CheckKeys(ByRef runtime_key As String)
    Dim As String text_value
    Dim As Long status
    Dim As ZString Ptr pointer_value
    text_value = Environ("path") ' KEY: "path"
    text_value = Environ(("Mixed_Key")) ' KEY: ("Mixed_Key")
    text_value = Environ(LowerKey) ' KEY: LowerKey
    text_value = Environ("prefix" & "_key") ' KEY: "prefix" & "_key"
    text_value = Environ(MacroKey) ' KEY: MacroKey
    text_value = Environ(KeyIdentity("inner_key")) ' KEY: KeyIdentity("inner_key")
    text_value = Environ(Chr(108, 111, 119)) ' KEY: Chr(108, 111, 119)
    text_value = Environ(!"PATH\0ignored_lowercase")
    text_value = Environ(!"lower\0IGNORED") ' KEY: !"lower\0IGNORED"
    text_value = Environ("PATH")
    text_value = Environ("123_456")
    text_value = Environ("")
    text_value = Environ("http_proxy")
    text_value = Environ("https_proxy")
    text_value = Environ("no_proxy")
    text_value = Environ("Http_proxy") ' KEY: "Http_proxy"
    text_value = Environ(runtime_key)
    status = SetEnviron("lower=value") ' KEY: "lower=value"
    status = SetEnviron("UPPER=lower_value")
    status = SetEnviron("remove_lower") ' KEY: "remove_lower"
    status = SetEnviron("http_proxy=http://example.invalid")
    pointer_value = read_key("c_lower") ' KEY: "c_lower"
    pointer_value = read_secure("secure_lower") ' KEY: "secure_lower"
    pointer_value = read_key("C_UPPER")
    pointer_value = read_default() ' KEY: read_default()
    status = wrong_return("unrelated_lower")
    pointer_value = wrong_alias("unrelated_lower")
    status = write_key("set_lower", "value", 1) ' KEY: "set_lower"
    status = write_key("SET_UPPER", "lower_value", 1)
    status = remove_key("remove_lower") ' KEY: "remove_lower"
    status = write_pair("pair_lower=value") ' KEY: "pair_lower=value"
    status = write_pair("PAIR_UPPER=lower_value")
    pointer_value = LocalCode.getenv("unrelated_lower")
    ReadExpandedKey() ' KEY: ReadExpandedKey()
    text_value = Environ( _
        "continued_lower") ' KEY: "continued_lower"
    #If Defined(__FB_WIN32__) OrElse Defined(__FB_WIN64__)
        Dim As WString Ptr wide_value
        wide_value = read_wide(WStr("wide_lower")) ' WINDOWS-KEY: WStr("wide_lower")
        wide_value = read_wide(WStr("UPPER"))
        wide_value = read_wide(WStr("http_proxy"))
        status = write_crt("crt_lower=value") ' WINDOWS-KEY: "crt_lower=value"
        status = write_secure("secure_lower", "value") ' WINDOWS-KEY: "secure_lower"
        status = write_wide(WStr("wide_lower=value")) ' WINDOWS-KEY: WStr("wide_lower=value")
        status = write_wide_secure(WStr("wide_lower"), WStr("value")) ' WINDOWS-KEY: WStr("wide_lower")
        status = write_wide(WStr("UPPER=lower_value"))
        status = write_wide_secure(WStr("UPPER"), WStr("lower_value"))
    #EndIf
End Sub
' end of test_environment_casing.bas
