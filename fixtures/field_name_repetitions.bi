' Project: fb-linter field-name fixtures
' File: field_name_repetitions.bi
' Purpose: Verify included and suppressed accepted field declarations.
' Responsibilities: Physical header sites, continued fields and suppression use.
' This file intentionally does NOT instantiate types or define routine bodies.
#Pragma Once

Type HeaderData ' EXPECT-COMMON:HeaderData
Private:
    HeaderDataValue As _ ' EXPECT-MEMBER:HeaderDataValue
        Long
    HeaderDataCount As Long ' EXPECT-MEMBER:HeaderDataCount
    HeaderDataFlags As Long ' EXPECT-MEMBER:HeaderDataFlags
End Type
Type SuppressedData ' EXPECT-COMMON-SUPPRESSED:SuppressedData; fblint: disable-line FBL-DECL-026
Private:
    SuppressedDataValue As Long ' EXPECT-MEMBER:SuppressedDataValue
    SuppressedDataCount As Long ' EXPECT-MEMBER:SuppressedDataCount
    SuppressedDataFlags As Long ' EXPECT-MEMBER-SUPPRESSED:SuppressedDataFlags; fblint: disable-line FBL-DECL-026
End Type

' end of field_name_repetitions.bi
