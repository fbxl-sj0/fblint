' Project: fb-linter configured API fixtures
' File: denied_api.bi
' Purpose: Check included-source API identity and independent suppression.
' Responsibilities: Actual field declarations and resolved header uses.
' This file intentionally does NOT approximate names or rebuild the compiler.
#Pragma Once
Namespace Policy
    Type HeaderPacket
        Unsafe As Integer
    End Type
    Function HeaderRead(ByRef Item As HeaderPacket) As Integer
        Return Item.Unsafe ' EXPECT-FIELD:Unsafe
    End Function
    Function HeaderSuppressed(ByRef Item As HeaderPacket) As Integer
        ' FB-LINTER: DISABLE-NEXT-LINE FBL-API-021
        Return Item.Unsafe ' EXPECT-FIELD-SUPPRESSED:Unsafe
    End Function
End Namespace
' end of denied_api.bi
