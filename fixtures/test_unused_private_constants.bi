'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_unused_private_constants.bi
'
' Purpose:
'
'     Ensure include-file uses count as references to module constants.
'
' Responsibilities:
'
'     - reference a private constant declared by the parent source module
'
' This file intentionally does NOT contain:
'
'     - module constant declarations
'     - a standalone program entry point
'
Sub ReadIncludedPrivateConstant()
    ' The parent fixture declares this constant. FB-LINTER: DISABLE-NEXT-LINE FBL310 REASON: include-only source receives its symbol from the root module.
    Print usedFromInclude
End Sub

' end of test_unused_private_constants.bi
