' Project: fblint regression fixtures
' File: constant_body.bi
' Purpose: Verify header findings retain their own physical coordinates.
' Responsibilities: Included comparison, continued condition and suppression.
' This file intentionally does NOT declare external APIs.
#pragma once
Private Function HeaderConstant(ByVal incoming As Long) As Long
    If (2 _
        < 3) Then incoming += 1
    incoming = (3 = 3) ' fblint: disable-line FBL-BOOL-027
    Return (4 = 4)
End Function
' end of constant_body.bi
