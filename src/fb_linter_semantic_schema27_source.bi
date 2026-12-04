' Project: fb-linter
' File: fb_linter_semantic_schema27_source.bi
' Purpose: Check schema-27 source observations in their recorded order.
' Responsibilities: Contexts, declarations, preprocessing and parser nesting.
' This file intentionally does NOT infer active source from token spelling.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_SCHEMA27_SOURCE_BI
#Define FB_LINTER_SEMANTIC_SCHEMA27_SOURCE_BI

' Active identities are linked through the recorded parent fields. This avoids
' an extra unbounded stack and lets closures check the actual parser ordering.
Dim Shared As String Schema27StatementTop, Schema27ConstructTop, Schema27ConditionalTop

Function Schema27Primitive(ByRef NameText As String) As Integer
    For I As Integer = 0 To 28
        If NameText = Schema20PrimitiveName(I) Then Return -1
    Next I
    Return 0
End Function

Function Schema27ValidateSourceRecord(Fields() As String, ByVal ModuleOrdinal As LongInt) As Integer
    Dim As String TagText = Fields(0)
    Dim As LongInt RowIndex, ParentIndex, SourceIndex, FileIndex, GroupIndex
    Dim As LongInt NumberValue, SecondValue, ThirdValue, LastValue
    Select Case TagText
    Case "FBCSEM"
        Schema27StatementTop = "0"
        Schema27ConstructTop = "0"
        Schema27ConditionalTop = "0"
    Case "M", "END"
        If Schema27StatementTop <> "0" OrElse Schema27ConstructTop <> "0" OrElse _
           Schema27ConditionalTop <> "0" Then Return 0
    Case "FILE"
        If Schema20Decimal(Fields(1), 0) = 0 OrElse Fields(1) = "0" OrElse Len(Fields(2)) = 0 OrElse _
           Schema20Decimal(Fields(3), 0) = 0 OrElse Schema20Choice(Fields(5), _
               "|unmarked-bytes|utf-8-bom|utf-16le|utf-16be|utf-32le|utf-32be|unknown|") = 0 Then Return 0
        If Fields(6) = "regular" Then
            If Len(Fields(4)) <> 64 OrElse Fields(4) <> LCase(Fields(4)) OrElse Schema20Hex(UCase(Fields(4)), 2) = 0 Then Return 0
        ElseIf Fields(6) <> "stream" OrElse Fields(3) <> "0" OrElse Len(Fields(4)) <> 0 Then
            Return 0
        End If
    Case "SRC"
        For I As Integer = 1 To 6
            If I <> 5 AndAlso Schema20Decimal(Fields(I), 0) = 0 Then Return 0
        Next I
        If Fields(1) = "0" OrElse Schema27Find("FILE", Fields(3)) = 0 OrElse _
           Fields(4) <> LTrim(Str(ModuleOrdinal)) OrElse _
           Schema20Choice(Fields(5), "|module|include|preinclude|") = 0 OrElse _
           Schema27Location(Fields(), 9, -1) = 0 Then Return 0
        FblintParseSemanticInteger Fields(6), NumberValue
        If NumberValue > 16 Then Return 0
        If Fields(2) = "0" Then
            If Fields(5) <> "module" OrElse NumberValue <> 0 Then Return 0
        Else
            ParentIndex = Schema27Find("SRC", Fields(2))
            If Schema27LiveSource(Fields(2), ModuleOrdinal) = 0 OrElse _
               NumberValue <> Schema27Number(ParentIndex, 6) + 1 OrElse Fields(5) = "module" Then Return 0
        End If
    Case "SRE"
        SourceIndex = Schema27Find("SRC", Fields(1))
        If SourceIndex = 0 OrElse Schema20Choice(Fields(2), "|verified|unverified-stream|") = 0 Then Return 0
        FileIndex = Schema27Find("FILE", Schema27Value(SourceIndex, 3))
        If (Fields(2) = "verified") <> (Schema27Value(FileIndex, 6) = "regular") Then Return 0
    Case "INC"
        If Schema20Decimal(Fields(1), 0) = 0 OrElse Fields(1) = "0" OrElse _
           Schema27LiveSource(Fields(2), ModuleOrdinal) = 0 OrElse Len(Fields(3)) = 0 OrElse _
           Schema20Choice(Fields(5), "|opened|include-once|pragma-once|not-found|open-failed|depth-limit|") = 0 OrElse _
           Schema27Location(Fields(), 7, -1) = 0 Then Return 0
        If Schema20Choice(Fields(5), "|opened|include-once|pragma-once|open-failed|") <> 0 AndAlso Len(Fields(4)) = 0 Then Return 0
    Case "MAP"
        If Schema27LiveSource(Fields(1), ModuleOrdinal) = 0 OrElse _
           Schema20Decimal(Fields(2), 0) = 0 OrElse Len(Fields(3)) = 0 OrElse _
           Schema20Decimal(Fields(10), 0) = 0 OrElse Fields(10) = "0" OrElse Schema27Location(Fields(), 5) = 0 Then Return 0
    Case "DCL"
        If Schema20Decimal(Fields(1), 0) = 0 OrElse Fields(1) = "0" OrElse _
           Schema20Choice(Fields(3), "|parameter-prototype|parameter-definition|procedure-prototype|procedure-definition|implicit-variable|") = 0 OrElse _
           Schema27Location(Fields(), 6) = 0 OrElse Fields(11) <> LTrim(Str(ModuleOrdinal)) OrElse _
           Schema20Decimal(Fields(12), 0) = 0 Then Return 0
    Case "CTX"
        If Schema20Decimal(Fields(1), 0) = 0 OrElse Fields(1) = "0" OrElse Fields(2) <> LTrim(Str(ModuleOrdinal)) Then Return 0
    Case "COM"
        If Schema20Decimal(Fields(1), 0) = 0 OrElse Fields(1) = "0" OrElse _
           Schema27Configuration(Fields(2), ModuleOrdinal) = 0 OrElse _
           Schema20Choice(Fields(3), "|apostrophe|rem|") = 0 Then Return 0
    Case "OPT"
        If Schema27Configuration(Fields(1), ModuleOrdinal) = 0 OrElse Len(Fields(3)) = 0 OrElse _
           Schema20Choice(Fields(2), "|compiler|language-default|language-policy|") = 0 OrElse _
           Schema20Decimal(Fields(4), -1) = 0 Then Return 0
    Case "USE"
        If Schema20Choice(Fields(1), "|symbol|node|expression|declaration|") = 0 OrElse _
           Schema20Decimal(Fields(2), 0) = 0 OrElse Fields(2) = "0" OrElse _
           Schema27Configuration(Fields(3), ModuleOrdinal) = 0 Then Return 0
    Case "ORIG", "OWN"
        If Schema20Choice(Fields(1), "|node|declaration|expression|binding|") = 0 OrElse _
           Schema20Decimal(Fields(2), 0) = 0 OrElse Fields(2) = "0" Then Return 0
        If TagText = "ORIG" Then
            If Schema27Find("SRC", Fields(3)) = 0 Then Return 0
        Else
            If Schema27Find("ST", Fields(3)) = 0 OrElse _
               (Fields(1) <> "node" AndAlso Fields(3) <> Schema27StatementTop) Then Return 0
        End If
    Case "ST"
        For I As Integer = 1 To 10
            If Schema20Decimal(Fields(I), 0) = 0 Then Return 0
        Next I
        If Fields(1) = "0" OrElse Fields(2) <> Schema27StatementTop OrElse _
           Fields(3) <> Schema27ConstructTop OrElse Fields(7) <> LTrim(Str(ModuleOrdinal)) OrElse _
           Schema27LiveSource(Fields(5), ModuleOrdinal) = 0 OrElse _
           Schema27Configuration(Fields(6), ModuleOrdinal) = 0 OrElse Schema27Location(Fields(), 12) = 0 Then Return 0
        Schema27StatementTop = Fields(1)
    Case "STE"
        RowIndex = Schema27Find("ST", Fields(1))
        If RowIndex = 0 OrElse Fields(1) <> Schema27StatementTop OrElse _
           Schema20Choice(Fields(2), "|declaration|compound|call-or-assignment|intrinsic|assembly|pointer-or-assignment|label|aggregate-member|enumerator|assembly-line|unmatched|") = 0 OrElse _
           Schema20Choice(Fields(3), "|parsed|recovered|unmatched|") = 0 OrElse _
           ((Fields(2) = "unmatched") <> (Fields(3) = "unmatched")) OrElse Schema27Location(Fields(), 5) = 0 Then Return 0
        Schema27StatementTop = Schema27Value(RowIndex, 2)
    Case "BLK"
        For I As Integer = 1 To 4
            If Schema20Decimal(Fields(I), 0) = 0 Then Return 0
        Next I
        If Fields(1) = "0" OrElse Fields(2) <> Schema27ConstructTop OrElse _
           Fields(3) <> Schema27StatementTop OrElse Fields(3) = "0" OrElse _
           Schema20Choice(Fields(5), "|if|for|do|while|select|with|scope|namespace|extern|procedure|type|union|enum|assembly|") = 0 OrElse _
           Schema27LiveSource(Fields(6), ModuleOrdinal) = 0 OrElse _
           Schema27Configuration(Fields(7), ModuleOrdinal) = 0 OrElse Schema27Location(Fields(), 9) = 0 Then Return 0
        Schema27ConstructTop = Fields(1)
    Case "BEND"
        RowIndex = Schema27Find("BLK", Fields(1))
        If RowIndex = 0 OrElse Fields(1) <> Schema27ConstructTop OrElse _
           Fields(2) <> Schema27StatementTop OrElse Schema27Location(Fields(), 4) = 0 Then Return 0
        Schema27ConstructTop = Schema27Value(RowIndex, 2)
    Case "PPB"
        For I As Integer = 1 To 6
            If Schema20Decimal(Fields(I), 0) = 0 Then Return 0
        Next I
        If Fields(1) = "0" OrElse Schema27LiveSource(Fields(4), ModuleOrdinal) = 0 OrElse _
           Schema27Configuration(Fields(5), ModuleOrdinal) = 0 OrElse _
           Schema20Choice(Fields(7), "|if|ifdef|ifndef|elseif|elseifdef|elseifndef|else|") = 0 OrElse _
           Schema27Location(Fields(), 9) = 0 Then Return 0
        If Fields(6) = "0" Then
            If Fields(3) <> Fields(1) OrElse Fields(2) <> Schema27ConditionalTop OrElse _
               Schema20Choice(Fields(7), "|if|ifdef|ifndef|") = 0 Then Return 0
        Else
            RowIndex = Schema27Find("PPB", Schema27ConditionalTop)
            If RowIndex = 0 OrElse Fields(3) <> Schema27Value(RowIndex, 3) OrElse _
               Fields(2) <> Schema27Value(RowIndex, 2) OrElse _
               Schema20Choice(Fields(7), "|if|ifdef|ifndef|") <> 0 Then Return 0
            FblintParseSemanticInteger Fields(6), NumberValue
            If NumberValue <> Schema27Number(RowIndex, 6) + 1 Then Return 0
            If Schema27Value(RowIndex, 7) = "else" Then
                ' The inactive scanner accepts otherwise invalid successor
                ' syntax without evaluating it. Preserve that observed rule.
                ParentIndex = Schema27Find("PPD", Schema27ConditionalTop)
                If Schema27Value(ParentIndex, 2) <> "parent-inactive" Then Return 0
            End If
        End If
        Schema27ConditionalTop = Fields(1)
    Case "PPD"
        RowIndex = Schema27Find("PPB", Fields(1))
        If RowIndex = 0 OrElse Schema20Choice(Fields(2), "|evaluated|invalid|parent-inactive|unconditional|") = 0 OrElse _
           Schema20Flag(Fields(4)) = 0 OrElse Schema27Location(Fields(), 6) = 0 Then Return 0
        If Fields(2) = "evaluated" Then
            If Schema20Flag(Fields(3)) = 0 Then Return 0
        ElseIf Len(Fields(3)) > 0 Then
            Return 0
        End If
        If Schema20Choice(Fields(2), "|invalid|parent-inactive|") <> 0 AndAlso Fields(4) <> "0" Then Return 0
        If Fields(2) <> "parent-inactive" AndAlso _
           ((Fields(2) = "unconditional") <> (Schema27Value(RowIndex, 7) = "else")) Then Return 0
    Case "PPE"
        RowIndex = Schema27Find("PPB", Schema27ConditionalTop)
        GroupIndex = Schema27Find("PPB", Fields(1))
        If RowIndex = 0 OrElse GroupIndex = 0 OrElse Schema27Value(RowIndex, 3) <> Fields(1) OrElse _
           Schema27LiveSource(Fields(2), ModuleOrdinal) = 0 OrElse Schema27Location(Fields(), 4) = 0 Then Return 0
        Schema27ConditionalTop = Schema27Value(GroupIndex, 2)
    Case "PPT"
        For I As Integer = 1 To 4
            If Schema20Decimal(Fields(I), 0) = 0 Then Return 0
        Next I
        If Fields(1) = "0" OrElse Fields(2) <> Schema27ConditionalTop OrElse _
           Schema27LiveSource(Fields(3), ModuleOrdinal) = 0 OrElse Schema20Flag(Fields(6)) = 0 OrElse _
           ((Fields(6) = "0") <> (Fields(4) = "0")) OrElse Schema27Location(Fields(), 8) = 0 Then Return 0
    Case "PPS"
        RowIndex = Schema27Find("PPB", Fields(2))
        If Schema20Decimal(Fields(1), 0) = 0 OrElse Fields(1) = "0" OrElse RowIndex = 0 OrElse _
           Schema27LiveSource(Fields(3), ModuleOrdinal) = 0 OrElse Schema27Location(Fields(), 5) = 0 Then Return 0
        Dim As String ActiveBranch = Schema27ConditionalTop
        Do While ActiveBranch <> "0" AndAlso ActiveBranch <> Fields(2)
            ParentIndex = Schema27Find("PPB", Schema27Value(Schema27Find("PPB", ActiveBranch), 3))
            ActiveBranch = Schema27Value(ParentIndex, 2)
            If Len(ActiveBranch) = 0 Then Return 0
        Loop
        If ActiveBranch <> Fields(2) Then Return 0
    Case "MD"
        For I As Integer = 1 To 4
            If Schema20Decimal(Fields(I), 0) = 0 Then Return 0
        Next I
        If Fields(1) = "0" OrElse Fields(2) = "0" OrElse Fields(3) <> LTrim(Str(ModuleOrdinal)) OrElse _
           Schema27Configuration(Fields(4), ModuleOrdinal) = 0 OrElse Len(Fields(5)) = 0 OrElse _
           Schema20Choice(Fields(6), "|text|tokens|define-callback|macro-callback|") = 0 OrElse _
           FblintParseSemanticInteger(Fields(7), NumberValue) = 0 OrElse NumberValue > 32 OrElse _
           FblintParseSemanticInteger(Fields(8), NumberValue) = 0 OrElse NumberValue > 15 OrElse Schema20Flag(Fields(9)) = 0 Then Return 0
    Case "MT"
        If Schema27Find("MD", Fields(1)) = 0 OrElse Schema20Decimal(Fields(2), 0) = 0 OrElse _
           Schema20Choice(Fields(3), "|parameter|text|wide-text|parameter-reference|stringify-reference|") = 0 OrElse Schema20Flag(Fields(5)) = 0 Then Return 0
        If Schema20Choice(Fields(3), "|parameter-reference|stringify-reference|") <> 0 AndAlso Schema20Decimal(Fields(4), 0) = 0 Then Return 0
        If Fields(3) = "wide-text" AndAlso Schema20Hex(Fields(4), 8) = 0 Then Return 0
    Case "MI"
        For I As Integer = 1 To 6
            If Schema20Decimal(Fields(I), 0) = 0 Then Return 0
        Next I
        If Fields(1) = "0" OrElse Schema27Find("MD", Fields(3)) = 0 OrElse _
           (Fields(2) <> "0" AndAlso Schema27Find("MI", Fields(2)) = 0) OrElse _
           Schema27LiveSource(Fields(4), ModuleOrdinal) = 0 OrElse Schema27Configuration(Fields(5), ModuleOrdinal) = 0 OrElse _
           (Fields(6) <> "0" AndAlso Schema27Find("PPB", Fields(6)) = 0) OrElse _
           Schema20Choice(Fields(7), "|normal|inactive|evaluation|") = 0 OrElse _
           Schema20Choice(Fields(8), "|root|replacement|argument|callback|") = 0 OrElse _
           ((Fields(2) = "0") <> (Fields(8) = "root")) OrElse Schema27Location(Fields(), 10) = 0 Then Return 0
    Case "MA"
        If Schema27Find("MI", Fields(1)) = 0 OrElse Schema20Decimal(Fields(2), 0) = 0 OrElse _
           Schema27Units(Fields(3), Fields(4)) < 0 OrElse Schema20Flag(Fields(5)) = 0 OrElse Schema20Flag(Fields(6)) = 0 Then Return 0
        If Fields(5) = "1" Then
            If Schema27Location(Fields(), 7) = 0 Then Return 0
        ElseIf Schema27Location(Fields(), 7, -1) = 0 OrElse Len(Fields(7)) > 0 Then
            Return 0
        End If
    Case "MS"
        If Schema27Find("MI", Fields(1)) = 0 Then Return 0
        For I As Integer = 2 To 7
            If I <> 5 Then
                If Schema20Decimal(Fields(I), -1) = 0 OrElse FblintParseSemanticSignedInteger(Fields(I), NumberValue) = 0 Then Return 0
                If NumberValue < IIf(I = 3 OrElse I = 4, -1, 0) Then Return 0
            End If
        Next I
        If Schema20Choice(Fields(5), "|text|parameter|stringify|callback|definition-text|restored-delimiter|") = 0 Then Return 0
    Case "MC"
        If Schema27Find("MI", Fields(1)) = 0 OrElse Schema20Decimal(Fields(3), 0) = 0 OrElse Schema27Units(Fields(2), Fields(4)) < 0 Then Return 0
    Case "ME"
        If Schema27Find("MI", Fields(1)) = 0 OrElse Schema20Choice(Fields(2), "|expanded|not-invoked|") = 0 OrElse _
           FblintParseSemanticInteger(Fields(4), NumberValue) = 0 OrElse NumberValue <> Schema27Units(Fields(3), Fields(5)) OrElse _
           Schema20Decimal(Fields(6), 0) = 0 OrElse Schema27Location(Fields(), 8) = 0 Then Return 0
    Case "ML"
        If Schema20Decimal(Fields(1), 0) = 0 OrElse Fields(1) = "0" OrElse _
           Schema20Decimal(Fields(2), 0) = 0 OrElse (Fields(2) <> "0" AndAlso Schema27Find("MD", Fields(2)) = 0) OrElse _
           Schema20Choice(Fields(3), "|define|identical|definition-rejected|undef|undef-missing|") = 0 OrElse _
           Schema27LiveSource(Fields(4), ModuleOrdinal) = 0 OrElse Schema27Configuration(Fields(5), ModuleOrdinal, -1) = 0 OrElse _
           Len(Fields(6)) = 0 OrElse Schema27Location(Fields(), 8) = 0 Then Return 0
        If Schema20Choice(Fields(3), "|define|identical|undef|") <> 0 AndAlso Fields(2) = "0" Then Return 0
        If Fields(3) = "undef-missing" AndAlso Fields(2) <> "0" Then Return 0
    Case "MR"
        If Schema27Find("MI", Fields(3)) = 0 OrElse Len(Fields(4)) = 0 OrElse _
           Schema20Choice(Fields(1), "|expression|binding|declaration|symbol|conditional|defined-probe|macro-argument|statement|construct|") = 0 Then Return 0
    Case "CAP"
        If Fields(1) <> LTrim(Str(ModuleOrdinal)) OrElse Len(Fields(2)) = 0 OrElse _
           Schema20Choice(Fields(3), "|available|partial|unavailable|") = 0 Then Return 0
    Case "ACC"
        If Schema20Choice(Fields(2), "|read|write|read-write|address|byref|callee|") = 0 Then Return 0
    Case "SOP"
        If Schema27Find("ST", Fields(1)) = 0 OrElse _
           Schema20Choice(Fields(2), "|file-open|file-close|file-seek|file-get|file-put|file-lock|file-unlock|file-rename|line-input|namespace-import|goto|gosub|gosub-return|gosub-return-label|procedure-return|function-result-return|function-result-assignment|procedure-explicit-exit|on-goto|on-gosub|on-error-set|on-error-clear|") = 0 Then Return 0
    Case "NT"
        If Schema20Choice(Fields(1), "|symbol|node|expression|") = 0 OrElse Fields(3) <> "value" OrElse _
           Schema27Primitive(Fields(4)) = 0 OrElse Schema20Decimal(Fields(5), 0) = 0 OrElse _
           FblintParseSemanticInteger(Fields(6), NumberValue) = 0 OrElse NumberValue > SCHEMA27_NATIVE_POINTER_DEPTH_LIMIT OrElse _
           Schema20Flag(Fields(7)) = 0 OrElse Len(Fields(8)) <> NumberValue + 1 Then Return 0
        For I As Integer = 1 To Len(Fields(8))
            If Schema20Flag(Mid(Fields(8), I, 1)) = 0 Then Return 0
        Next I
        If Len(Fields(9)) > 0 Then
            If FblintParseSemanticInteger(Fields(9), SecondValue) = 0 OrElse SecondValue = 0 Then Return 0
        ElseIf NumberValue > 0 Then
            Return 0
        End If
        If Len(Fields(10)) > 0 AndAlso Schema27Primitive(Fields(10)) = 0 Then Return 0
    Case "ASM"
        If Schema20Decimal(Fields(2), 0) = 0 OrElse Schema20Choice(Fields(3), "|text|symbol|") = 0 OrElse _
           Schema20Decimal(Fields(4), 0) = 0 Then Return 0
        If Fields(3) = "text" AndAlso Fields(4) <> "0" Then Return 0
        If Fields(3) = "symbol" AndAlso (Fields(4) = "0" OrElse Len(Fields(5)) > 0) Then Return 0
    Case "DI"
        If Schema20Decimal(Fields(1), 0) = 0 OrElse Fields(1) = "0" OrElse _
           Schema20Choice(Fields(2), "|error|warning|") = 0 OrElse Schema20Decimal(Fields(3), 0) = 0 OrElse _
           Schema20Decimal(Fields(8), -1) = 0 OrElse Schema20Decimal(Fields(9), 0) = 0 OrElse Schema20Decimal(Fields(10), 0) = 0 Then Return 0
        If Fields(9) <> "0" AndAlso Schema27LiveSource(Fields(9), ModuleOrdinal) = 0 Then Return 0
        If Fields(10) <> "0" Then
            RowIndex = Schema27Find("ST", Fields(10))
            If RowIndex = 0 OrElse Schema27Rows(RowIndex).ModuleOrdinal <> ModuleOrdinal Then Return 0
        End If
    End Select
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_schema27_source.bi
