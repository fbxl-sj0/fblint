' Project: fb-linter native text policy options
' File: fb_linter_option_unicode.bi
' Purpose: Preserve Unicode option text without changing legacy path handling.
' Responsibilities: Windows wide arguments, UTF-8 conversion and allocation ownership.
' This file intentionally does NOT replace general argument or filename parsing.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_OPTION_UNICODE_BI
#Define FB_LINTER_OPTION_UNICODE_BI
#Ifdef __FB_WIN32__
#Include Once "win/shellapi.bi"
#EndIf

Function PolicyOptionUtf8Value(ByVal ArgumentIndex As Integer, ByRef NativeValue As String) As String
#Ifdef __FB_WIN32__
    ' The runtime Command() returns the Windows ANSI argument. That loses
    ' policy characters outside the active code page before regex parsing.
    ' Shell32 supplies independently owned UTF-16 argv, which must be freed
    ' with LocalFree, not a FreeBASIC allocator. Only text policy values use
    ' this view; changing existing path encoding would be a separate contract.
    Dim As Long WideArgumentCount
    Dim As WString Ptr Ptr WideArguments = CommandLineToArgvW(GetCommandLineW(), @WideArgumentCount)
    If WideArguments = 0 Then
        Print "fb-linter: could not read Unicode policy arguments": End 2
    End If
    Dim As String Utf8Value, ErrorText
    If ArgumentIndex < 1 OrElse ArgumentIndex >= WideArgumentCount OrElse WideArguments[ArgumentIndex] = 0 Then
        ErrorText = "invalid Unicode policy argument index"
    Else
        Dim As UShort Ptr Units = Cast(UShort Ptr, WideArguments[ArgumentIndex])
        Dim As Integer UnitCount = Len(*WideArguments[ArgumentIndex]), Position
        ' Windows command lines are bounded to 32767 UTF-16 units. Retain
        ' that native bound before walking the independently allocated argv.
        If UnitCount > 32767 Then
            ErrorText = "oversized Unicode policy argument"
        Else
            Do While Position < UnitCount
                Dim As ULong CodePoint = Units[Position]
                Position += 1
                If CodePoint >= &HD800 AndAlso CodePoint <= &HDBFF Then
                    If Position >= UnitCount Then ErrorText = "truncated Unicode policy surrogate": Exit Do
                    Dim As ULong LowSurrogate = Units[Position]
                    If LowSurrogate < &HDC00 OrElse LowSurrogate > &HDFFF Then ErrorText = "invalid Unicode policy surrogate": Exit Do
                    CodePoint = &H10000 + (CodePoint - &HD800) * &H400 + LowSurrogate - &HDC00
                    Position += 1
                ElseIf CodePoint >= &HDC00 AndAlso CodePoint <= &HDFFF Then
                    ErrorText = "unpaired Unicode policy surrogate": Exit Do
                End If
                Utf8Value += SourceUnicodeScalarText(CodePoint)
            Loop
        End If
    End If
    LocalFree Cast(HLOCAL, WideArguments)
    If Len(ErrorText) > 0 Then Print "fb-linter: "; ErrorText: End 2
    Return Utf8Value
#Else
    ' Native non-Windows argv bytes already carry the supplied UTF-8 text.
    Return NativeValue
#EndIf
End Function

#EndIf
' end of fb_linter_option_unicode.bi
