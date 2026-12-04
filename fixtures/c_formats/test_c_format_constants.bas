' Project: fb-linter regression fixtures
' File: test_c_format_constants.bas
' Purpose: Verify compiler-decoded bytes and physical continued call sites.
' Responsibilities: Named and folded formats, NUL termination and grammar.
' This file intentionally does NOT execute invalid or truncated formats.

#Lang "fb"
#Include Once "crt/stdio.bi"

Sub InspectConstantFormats()
    Dim As Long valueCount = 7
    Dim As Double realCount = 3.5
    Const NamedFormat = "%d %s"
    Const InvalidFormat = "%Q"
    Const TruncatedFormat = "prefix %"
    printf(NamedFormat, valueCount) ' EXPECT: FBL-FMT-004
    printf("%d " + "%s", valueCount) ' EXPECT: FBL-FMT-004
    printf(!"\37d %s", valueCount) ' EXPECT: FBL-FMT-004
    printf($"literal ""quote"" %d %s", valueCount) ' EXPECT: FBL-FMT-004
    printf( _
        NamedFormat, _
        valueCount) ' EXPECT-CALL-LINE: FBL-FMT-004
    printf(InvalidFormat) ' EXPECT: FBL-FMT-006
    printf("%hhf", realCount) ' EXPECT: FBL-FMT-006
    printf("%lp", @valueCount) ' EXPECT: FBL-FMT-006
    printf("%0$d", valueCount) ' EXPECT: FBL-FMT-006
    printf(TruncatedFormat) ' EXPECT: FBL-FMT-005
    printf(!"prefix \37") ' EXPECT: FBL-FMT-005
    printf("%Q %") ' EXPECT: FBL-FMT-006,FBL-FMT-005
    printf("%d", realCount) : printf("%d", realCount) ' EXPECT: FBL-FMT-007,FBL-FMT-007
    printf("%d", /' outer /' inner '/ comment '/ realCount) ' EXPECT: FBL-FMT-007
    printf "%d", realCount ' EXPECT: FBL-FMT-007
    printf "commas, %%", valueCount

    printf(!"%d\0%Q %", valueCount)
    printf("%%d", realCount)
    printf(!"escaped quote \" and %%", realCount)
    printf("%d", (valueCount))
    printf("%d", valueCount + Clng(1))
    Dim As String runtimeFormat = "%Q"
    printf(runtimeFormat, realCount)
#If 0
    printf("%Q", realCount)
#EndIf
End Sub

' end of test_c_format_constants.bas
