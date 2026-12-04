''
'' Project: fb-linter regression tests
'' -----------------------------------
''
'' File: test_pointer_index_unsafe.bas
''
'' Purpose:
''
''     Keep bounded pointer indexing separate from the FBL525 stack policy.
''     Its two-element allocation permits the selected index of one.
''
'' Responsibilities:
''
''     - create a bounded allocation
''     - exercise an independently cast pointer index
''
'' This file intentionally does NOT contain:
''
''     - large automatic arrays or aggregate stack frames
''     - unchecked allocation ownership
''

#lang "fb"

Dim As Integer Ptr Values = New Integer[2]

Print CPtr(Integer Ptr, Values)[1]

Delete[] Values

'' end of test_pointer_index_unsafe.bas
