' Project: fb-linter source-layout fixtures
' File: test_blank_lines.bas
' Purpose: Separate physical blank runs from comment and continuation contents.
' Responsibilities: Exact excessive-run sites and quiet native boundaries.
' This file intentionally does NOT execute application behavior.

Dim As Integer Value



Value = 1 ' BLANK: 3,2


    Value = 2 ' BLANK: 2,1


/' BLANK: 2,2 (quiet)
    Block prose deliberately retains its blank lines.



    /' Nested prose.


    '/
'/ 



' BLANK: 3,2
Value = _
    1 + _
    1 + _
    1 + _
    3



Rem BLANK: 3,2
Value = 4


    ' BLANK: 2,1
Value = 5


' Two blanks before this unindented line are allowed.

    Value = 6

' end of test_blank_lines.bas
