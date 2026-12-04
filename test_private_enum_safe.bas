/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_private_enum_safe.bas

    Purpose:

        Verify that access modifiers do not hide enum members from the
        project symbol index.

    Responsibilities:

        - cover private and public enum declarations
        - use enum members from a routine

    This file intentionally does NOT contain:

        - undeclared identifiers
        - production compiler logic
'/

#Lang "fb"

Private Enum LocalAction
    LOCAL_ACTION_CONTINUE
    LOCAL_ACTION_STOP
End Enum

Public Enum ExportedAction
    EXPORTED_ACTION_CONTINUE
    EXPORTED_ACTION_STOP
End Enum

Private Function SelectAction(ByVal StopNow As Integer) As LocalAction
    If StopNow Then Return LOCAL_ACTION_STOP
    Return LOCAL_ACTION_CONTINUE
End Function

Dim As ExportedAction SelectedAction = EXPORTED_ACTION_CONTINUE

' end of test_private_enum_safe.bas
