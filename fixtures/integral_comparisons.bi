' Project: fb-linter integer comparison tests
' File: integral_comparisons.bi
' Purpose: Keep physical and generated reporting sites inside an include.
' Responsibilities: Include ownership and macro invocation attribution.
' This file intentionally does NOT duplicate the root's declarations.
Print CLng(Payload.Count) > FoldedLimit ' EXPECT:043=F
Print OctetValue <= 255 ' EXPECT:020=T
Print BeyondOctet(Payload.Count) ' EXPECT:043=F; ANCHOR:BeyondOctet
' end of integral_comparisons.bi
