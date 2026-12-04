/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_multiline_type_members.bas

    Purpose:

        Verify that the project index preserves type fields declared with
        FreeBASIC's multiline continuation syntax.

    Responsibilities:

        - declare grouped multiline type fields
        - access those fields from a type method
        - prevent false undeclared-member diagnostics

    This file intentionally does NOT contain:

        - undeclared identifiers
        - production compiler logic
'/

#Lang "fb"

Const MULTILINE_TYPE_MEMBER_LIMIT As Integer = 10

Type _
    MultilineTypeMembers

    Declare Sub _
        Reset()

    As String _
        _text
    As Integer _
        _count, _
        _limit
    As Integer _
        _initialized = Any
    _tabbed	As Integer = Any
End Type

Sub _
    MultilineTypeMembers.Reset()

    _text = ""
    _count = 0
    _limit = MULTILINE_TYPE_MEMBER_LIMIT
    _initialized = 0
    _tabbed = 0
End Sub

' end of test_multiline_type_members.bas
