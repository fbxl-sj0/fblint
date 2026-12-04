' Project: fb-linter native regex validation
' File: fb_linter_regex_backend.bi
' Purpose: Declare the bounded native regex parser interface.
' Responsibilities: Exact result layout and matching engine linkage.
' This file intentionally does NOT resolve source calls or infer constant values.
#Ifndef FB_LINTER_REGEX_BACKEND_BI
#Define FB_LINTER_REGEX_BACKEND_BI
#Inclib "fblint_regex_validate"
#Inclib "pcre"
#Inclib "pcre16"
#Inclib "pcre32"
#Inclib "pcre2-8"
#Inclib "pcre2-16"
#Inclib "pcre2-32"
#Inclib "pcre2-posix"
#Inclib "tre"

' regex_validate.h uses fixed 32/64-bit fields. The message begins at byte 16;
' the complete record occupies 272 bytes on both 32-bit and 64-bit hosts.
Type RegexValidationResult
    Status As Long
    EngineCode As Long
    OffsetUnits As ULongInt
    Message As ZString * 256
End Type
Extern "C"
Declare Function RegexValidateNative Alias "fblint_regex_validate" (ByVal Api As Long, _
    ByVal UnitBytes As Long, ByVal PatternMemory As Any Ptr, ByVal Units As ULongInt, _
    ByVal Flags As ULong, ByVal Result As RegexValidationResult Ptr) As Long
End Extern
#EndIf
' end of fb_linter_regex_backend.bi
