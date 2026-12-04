' Project: fb-linter unsafe function policies
' File: fb_linter_unsafe_function_sets.bi
' Purpose: Preserve LLVM's fixed unsafe API sets and replacement rationales.
' Responsibilities: Exact aliases, Annex K choices and native C++ identity.
' This file intentionally does NOT infer library availability or rewrite calls.
#Ifndef FB_LINTER_UNSAFE_FUNCTION_SETS_BI
#Define FB_LINTER_UNSAFE_FUNCTION_SETS_BI

Const UNSAFE_FUNCTIONS_ANNEX As String = _
    "|bsearch|ctime|fopen|fprintf|freopen|fscanf|fwprintf|fwscanf|getenv|gmtime|localtime|mbsrtowcs|" + _
    "mbstowcs|memcpy|memmove|memset|printf|qsort|scanf|snprintf|sprintf|sscanf|strcat|strcpy|strerror|" + _
    "strlen|strncat|strncpy|strtok|swprintf|swscanf|vfprintf|vfscanf|vfwprintf|vfwscanf|vprintf|vscanf|" + _
    "vsnprintf|vsprintf|vsscanf|vswprintf|vswscanf|vwprintf|vwscanf|wcrtomb|wcscat|wcscpy|wcslen|wcsncat|" + _
    "wcsncpy|wcsrtombs|wcstok|wcstombs|wctomb|wmemcpy|wmemmove|wprintf|wscanf|"

Const UNSAFE_FUNCTIONS_NORMAL As String = _
    "|asctime|asctime_r|gets|rewind|setbuf|std::get_temporary_buffer|"

Const UNSAFE_FUNCTIONS_ADDITIONAL As String = _
    "|bcmp|bcopy|bzero|getpw|vfork|"

Private Function UnsafeFunctionSet(ByRef AliasText As String, ByVal CppTemporary As Integer) As Integer
    If Options.UnsafeFunctionsDefaults = 0 Then Return 0
    If CppTemporary Then Return 2
    Dim As String Needle = "|" + AliasText + "|"
    If Options.UnsafeFunctionsAnnexK = "available" AndAlso InStr(UNSAFE_FUNCTIONS_ANNEX, Needle) Then Return 1
    If InStr(UNSAFE_FUNCTIONS_NORMAL, Needle) Then Return 2
    If Options.UnsafeFunctionsMore AndAlso InStr(UNSAFE_FUNCTIONS_ADDITIONAL, Needle) Then Return 3
    Return 0
End Function

Private Function UnsafeFunctionReplacement(ByRef AliasText As String, ByVal GroupCode As Integer) As String
    Dim As Integer Annex = (Options.UnsafeFunctionsAnnexK = "available")
    If GroupCode = 1 Then
        Select Case AliasText
        Case "strlen": Return "strnlen_s"
        Case "wcslen": Return "wcsnlen_s"
        End Select
        Return AliasText + "_s"
    End If
    Select Case AliasText
    Case "asctime", "asctime_r": Return IIf(Annex, "asctime_s", "strftime")
    Case "gets": Return IIf(Annex, "gets_s", "fgets")
    Case "rewind": Return "fseek"
    Case "setbuf": Return "setvbuf"
    Case "std::get_temporary_buffer": Return "operator new[]"
    Case "bcmp": Return "memcmp"
    Case "bcopy": Return IIf(Annex, "memcpy_s", "memcpy")
    Case "bzero": Return IIf(Annex, "memset_s", "memset")
    Case "getpw": Return "getpwuid"
    Case "vfork": Return "posix_spawn"
    End Select
    Return ""
End Function

Private Function UnsafeFunctionReason(ByRef AliasText As String) As String
    Select Case AliasText
    Case "asctime", "asctime_r", "ctime": Return "is not bounds-checking and non-reentrant"
    Case "bcmp", "bcopy", "bzero": Return "is deprecated"
    Case "fopen", "freopen": Return "has no exclusive access to the opened file"
    Case "gets": Return "is insecure, was deprecated and removed in C11 and C++14"
    Case "getpw": Return "is dangerous as it may overflow the provided buffer"
    Case "rewind", "setbuf": Return "has no error detection"
    Case "vfork": Return "is insecure as it can lead to denial of service situations in the parent process"
    Case "std::get_temporary_buffer": Return "returns uninitialized memory without performance advantages, was deprecated in C++17 and removed in C++20"
    End Select
    Return "is not bounds-checking"
End Function

#EndIf
' end of fb_linter_unsafe_function_sets.bi
