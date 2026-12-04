' Project: fb-linter regression fixtures
' File: test_c_format_types.bas
' Purpose: Exercise actual caller types independently of variable spelling.
' Responsibilities: Scalar widths, promotions, pointers and star parameters.
' This file intentionally does NOT execute mismatched C varargs calls.

#Lang "fb"
#Include Once "crt/stdio.bi"
#Include Once "crt/long.bi"

Sub InspectFormatterTypes()
    Dim As Integer nativeValue = 1
    Dim As Long exactValue = 2
    Dim As LongInt wideValue = 3
    Dim As Byte tinyValue = 4
    Dim As Single fractionValue = 1.5
    Dim As Double preciseValue = 2.5
    Dim As String labelValue = "hello"
    Dim As ZString * 16 narrowValue = "narrow"
    Dim As WString * 16 wideText = "wide"
    Dim As Long countValue
    Dim As Const Long frozenValue = 5
    Dim As FILE Ptr streamValue
    Dim As ZString * 80 bufferValue

    printf("%d", nativeValue) ' EXPECT: FBL-FMT-007
    printf("%d", wideValue) ' EXPECT: FBL-FMT-007
    printf("%lld", exactValue) ' EXPECT: FBL-FMT-007
    printf("%f", exactValue) ' EXPECT: FBL-FMT-007
    printf("%d", preciseValue) ' EXPECT: FBL-FMT-007
    printf("%s", exactValue) ' EXPECT: FBL-FMT-007
    printf("%s", @countValue) ' EXPECT: FBL-FMT-007
    printf("%s", wideText) ' EXPECT: FBL-FMT-007
    printf("%ls", narrowValue) ' EXPECT: FBL-FMT-007
    printf("%p", exactValue) ' EXPECT: FBL-FMT-007
    printf("%n", @wideValue) ' EXPECT: FBL-FMT-007
    printf("%n", @frozenValue) ' EXPECT: FBL-FMT-007
    printf("%*.*d", nativeValue, exactValue, exactValue) ' EXPECT: FBL-FMT-007
    printf("%*.*d", exactValue, preciseValue, exactValue) ' EXPECT: FBL-FMT-007
    printf("%d", nativeValue + 1) ' EXPECT: FBL-FMT-007
    fprintf(streamValue, "%d", wideValue) ' EXPECT: FBL-FMT-007
    sprintf(@bufferValue, "%d", wideValue) ' EXPECT: FBL-FMT-007
    snprintf(@bufferValue, 80, "%d", wideValue) ' EXPECT: FBL-FMT-007

    printf("%d", exactValue)
    printf("%lld", wideValue)
    printf("%d", tinyValue)
    printf("%f", fractionValue)
    printf("%f", preciseValue)
    printf("%s", labelValue)
    printf("%s", narrowValue)
    printf("%ls", wideText)
    printf("%p", @countValue)
    printf("%n", @countValue)
    printf("%*.*d", exactValue, exactValue, exactValue)
    printf("%ld", Cast(clong, nativeValue))
End Sub

' end of test_c_format_types.bas
