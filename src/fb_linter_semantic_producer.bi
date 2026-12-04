' Project: fb-linter compiler compatibility
' File: fb_linter_semantic_producer.bi
' Purpose: Accept compiler releases with the same qualified private semantic codes.
' Responsibilities: Share producer policy across models, diagnostics and caches.
' Targets: Native FreeBASIC host builds; lint subjects retain their target options.
' Module API: FblintSemanticProducerSupported().
' This file intentionally does NOT parse artifacts or accept unreviewed releases.
#Ifndef FB_LINTER_SEMANTIC_PRODUCER_BI
#Define FB_LINTER_SEMANTIC_PRODUCER_BI

' The 1.20.5 release retains the prior identities. Version 1.20.6 adds native
' datatype IDs, so the semantic launcher requests its stable-v1 datatype ABI.
' Future compiler releases still require a compatibility review.
Private Function FblintSemanticProducerSupported(ByRef VersionText As Const String) As Integer
    Select Case VersionText
    Case "1.20.4", "1.20.5", "1.20.6"
        Return -1
    End Select
    Return 0
End Function

#Endif
' end of fb_linter_semantic_producer.bi
