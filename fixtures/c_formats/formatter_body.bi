' Project: fb-linter regression fixtures
' File: formatter_body.bi
' Purpose: Locate formatter findings in compiled included procedure bodies.
' Responsibilities: Direct, qualified, continued and suppressed calls.
' This file intentionally does NOT provide a replacement CRT declaration.

#Include Once "crt/stdio.bi"

Sub InspectIncludedFormats()
    Dim As Double includedValue = 2.5
    printf("%d", includedValue) ' EXPECT: FBL-FMT-007
    .printf("%d", includedValue) ' EXPECT: FBL-FMT-007
    printf( _
        "%d", _
        includedValue) ' EXPECT-CALL-LINE: FBL-FMT-007
End Sub

' end of formatter_body.bi
