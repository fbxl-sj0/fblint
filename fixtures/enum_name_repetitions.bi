' Project: fb-linter enum-name fixtures
' File: enum_name_repetitions.bi
' Purpose: Supply an included private enum with independent name sites.
' Responsibilities: Header ownership, continued values and suppression controls.
' This file intentionally does NOT change public API names or values.
#Pragma Once

Private Enum HeaderMode Explicit ' EXPECT-COMMON:HeaderMode; EXPECT-AFFIX:prefix=HeaderMode
    HeaderModeRead = 1, _ ' EXPECT-MEMBER:HeaderModeRead
    HeaderModeWrite = 2, _ ' EXPECT-MEMBER:HeaderModeWrite
    HeaderModeWait = 3 ' EXPECT-MEMBER:HeaderModeWait
End Enum

Private Enum SuppressedState Explicit ' EXPECT-COMMON-SUPPRESSED:SuppressedState; fblint: disable-line FBL-ENUM-006
    SuppressedStateBegin, SuppressedStateMiddle ' EXPECT-MEMBER:SuppressedStateBegin; EXPECT-MEMBER:SuppressedStateMiddle
    SuppressedStateEnd ' EXPECT-MEMBER-SUPPRESSED:SuppressedStateEnd; fblint: disable-line FBL-ENUM-006
End Enum

' end of enum_name_repetitions.bi
