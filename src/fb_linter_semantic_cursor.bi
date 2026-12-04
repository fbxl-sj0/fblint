' Project: fb-linter semantic transport
' File: fb_linter_semantic_cursor.bi
' Purpose: Give legacy record consumers one bounded binary/text iterator.
' Responsibilities: Borrow an accepted index or own an independent file reader.
' This file intentionally does NOT load or validate semantic graphs.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_CURSOR_BI
#Define FB_LINTER_SEMANTIC_CURSOR_BI
#Include Once "fbc-semantic-binary.bi"
Type FblintModelCursor
    Reader As FbcSemReader Ptr
    RowIndex As Long
    UseIndex As Integer
    Failed As Integer
End Type
Declare Function FblintCursorOpen(ByRef Cursor As FblintModelCursor, ByRef ModelPath As String) As Integer
Declare Function FblintCursorNext(ByRef Cursor As FblintModelCursor, ByRef LineText As String) As Integer
Declare Sub FblintCursorClose(ByRef Cursor As FblintModelCursor)
#Endif
' end of fb_linter_semantic_cursor.bi
