' Project: fb-linter compiler linkage observations
' File: fb_linter_link_diagnostics.bi
' Purpose: Read native link outcomes independently of an accepted AST model.
' Responsibilities: Bounded records, source closure, bindings and exit agreement.
' This file intentionally does NOT resolve symbols or parse linker console text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_LINK_DIAGNOSTICS_BI
#Define FB_LINTER_LINK_DIAGNOSTICS_BI

#Include Once "fb_linter_semantic_producer.bi"

Const LINK_DIAGNOSTIC_MAX_RECORDS As LongInt = 100000
Const LINK_DIAGNOSTIC_MAX_SOURCES As LongInt = 5000
Const LINK_DIAGNOSTIC_MAX_BYTES As LongInt = 67108864
Type LinkDiagnosticModule
    SourcePath As String
    TargetText As String
    Backend As LongInt
End Type
Type LinkDiagnosticSource
    ModuleId As LongInt
    SourcePath As String
    DigestText As String
    Bytes As ULongInt
    Verified As Integer
End Type
Type LinkDiagnosticProcedure
    Identity As LongInt
    ModuleId As LongInt
    KindText As String
    RoleText As String
    Spelling As String
    ObjectState As String
    ObjectSymbol As String
    SourcePath As String
    PhysicalPoint As Integer
    PhysicalLine As LongInt
    PhysicalColumn As LongInt
    NativeAccessed As Integer
End Type
Type LinkDiagnosticCallback
    KindText As String
    SymbolText As String
End Type

' One load owns all retained strings. Rejection erases them before returning,
' so a consumer cannot publish findings from a partially accepted artifact.
Dim Shared LinkDiagnosticModules() As LinkDiagnosticModule
Dim Shared LinkDiagnosticSources() As LinkDiagnosticSource
Dim Shared LinkDiagnosticProcedures() As LinkDiagnosticProcedure
Dim Shared LinkDiagnosticCallbacks() As LinkDiagnosticCallback
Dim Shared As LongInt LinkDiagnosticModuleCount, LinkDiagnosticSourceCount
Dim Shared As LongInt LinkDiagnosticProcedureCount, LinkDiagnosticCallbackCount
Dim Shared As Integer LinkDiagnosticsComplete, LinkDiagnosticsSucceeded
Dim Shared As Integer LinkDiagnosticsAttempted, LinkDiagnosticsCompleted
Dim Shared As Integer LinkDiagnosticsVersion
Dim Shared As LongInt LinkDiagnosticsNativeExit
Dim Shared As String LinkDiagnosticsRoot, LinkDiagnosticsArguments
Dim Shared As String LinkDiagnosticsTool, LinkDiagnosticsCoverage

Sub ResetLinkDiagnostics()
    Erase LinkDiagnosticModules
    Erase LinkDiagnosticSources
    Erase LinkDiagnosticProcedures
    Erase LinkDiagnosticCallbacks
    LinkDiagnosticModuleCount = 0
    LinkDiagnosticSourceCount = 0
    LinkDiagnosticProcedureCount = 0
    LinkDiagnosticCallbackCount = 0
    LinkDiagnosticsComplete = 0
    LinkDiagnosticsSucceeded = 0
    LinkDiagnosticsAttempted = 0
    LinkDiagnosticsCompleted = 0
    LinkDiagnosticsVersion = 0
    LinkDiagnosticsNativeExit = 0
    LinkDiagnosticsRoot = ""
    LinkDiagnosticsArguments = ""
    LinkDiagnosticsTool = ""
    LinkDiagnosticsCoverage = ""
End Sub

' -------------------------------------------------------------------------
' Wire fields and bounded scalar values
' -------------------------------------------------------------------------

Private Function LinkDiagnosticFields(ByRef LineText As String, Fields() As String, ByVal Version As Integer) As Integer
    Dim As Integer Count
    Select Case FblintTsvField(LineText, 0)
    Case "FBCLNK", "SRE": Count = 3
    Case "M": Count = 5
    Case "FILE", "LINK": Count = 6
    Case "P": Count = IIf(Version = 2, 13, 12)
    Case "ARGS": Count = 2
    Case "U", "TOTAL", "END": Count = 4
    Case Else: Return 0
    End Select
    If FblintTsvFieldCount(LineText) <> Count Then Return 0
    For FieldIndex As Integer = 0 To Count - 1
        Dim As String RawText = FblintTsvField(LineText, FieldIndex)
        Dim As LongInt Position = 1
        Do While Position <= Len(RawText)
            Dim As Integer CharacterCode = Asc(RawText, Position)
            If CharacterCode < 32 OrElse CharacterCode >= 127 Then Return 0
            If CharacterCode = Asc("%") Then
                If Position + 2 > Len(RawText) OrElse Schema20Hex(Mid(RawText, Position + 1, 2), 2) = 0 Then Return 0
                Position += 3
            Else
                Position += 1
            End If
        Loop
        If FblintSemanticDecodeField(RawText, Fields(FieldIndex)) = 0 Then Return 0
    Next FieldIndex
    Return Count
End Function

Private Function LinkDiagnosticNumber(ByRef TextIn As String, ByRef ValueOut As LongInt, _
    ByVal MinimumValue As LongInt, ByVal MaximumValue As LongInt) As Integer
    If Schema20Decimal(TextIn, (MinimumValue < 0)) = 0 OrElse _
       FblintParseSemanticSignedInteger(TextIn, ValueOut) = 0 Then Return 0
    Return (ValueOut >= MinimumValue AndAlso ValueOut <= MaximumValue)
End Function

' Source lengths are native unsigned 64-bit values, independently of the
' linter's pointer size. Guard each digit before multiplication or addition.
Private Function LinkDiagnosticBytes(ByRef TextIn As String, ByRef ValueOut As ULongInt) As Integer
    Const MaximumValue As ULongInt = &hFFFFFFFFFFFFFFFFull
    If Schema20Decimal(TextIn, 0) = 0 Then Return 0
    ValueOut = 0
    For Position As Integer = 1 To Len(TextIn)
        Dim As ULongInt Digit = Asc(TextIn, Position) - Asc("0")
        If ValueOut > (MaximumValue - Digit) \ 10 Then Return 0
        ValueOut = ValueOut * 10 + Digit
    Next Position
    Return -1
End Function

Private Function LinkDiagnosticPath(ByRef PathText As String) As Integer
    Return (Len(PathText) > 0 AndAlso InStr(PathText, Chr(0)) = 0 AndAlso _
        InStr(PathText, Chr(10)) = 0 AndAlso InStr(PathText, Chr(13)) = 0)
End Function

Private Function LinkDiagnosticSymbol(ByRef SymbolText As String) As Integer
    Return (Len(SymbolText) > 0 AndAlso Len(SymbolText) <= 4096 AndAlso InStr(SymbolText, Chr(0)) = 0)
End Function

' Repeated include occurrences retain separate revision IDs. A sorted index
' of module/path pairs bounds membership lookup without collapsing receipts.
Private Function LinkDiagnosticSourcePosition(ByVal ModuleId As LongInt, ByRef PathText As String, _
    SortedIds() As LongInt, ByRef Position As LongInt) As Integer
    Dim As LongInt LowerPosition = 0, UpperPosition = LinkDiagnosticSourceCount
    Do While LowerPosition < UpperPosition
        Dim As LongInt MiddlePosition = LowerPosition + (UpperPosition - LowerPosition) \ 2
        With LinkDiagnosticSources(SortedIds(MiddlePosition))
            If .ModuleId < ModuleId OrElse (.ModuleId = ModuleId AndAlso .SourcePath < PathText) Then
                LowerPosition = MiddlePosition + 1
            Else
                UpperPosition = MiddlePosition
            End If
        End With
    Loop
    Position = LowerPosition
    If Position >= LinkDiagnosticSourceCount Then Return 0
    With LinkDiagnosticSources(SortedIds(Position))
        Return (.ModuleId = ModuleId AndAlso .SourcePath = PathText)
    End With
End Function

' -------------------------------------------------------------------------
' Complete invocation validation
' -------------------------------------------------------------------------

Private Function ReadLinkDiagnostics(ByRef ArtifactPath As String, ByRef RootPath As String, _
    ByVal CompilerExitCode As Long) As Integer
    Dim As Integer FileNumber = FreeFile
    If Open(ArtifactPath For Binary Access Read As #FileNumber) <> 0 Then Return 0
    If LOF(FileNumber) > LINK_DIAGNOSTIC_MAX_BYTES Then Close #FileNumber: Return 0
    Dim As String FileText = Space(LOF(FileNumber))
    If Len(FileText) > 0 Then
        If Get(#FileNumber, , FileText) <> 0 Then Close #FileNumber: Return 0
    End If
    If Close(FileNumber) <> 0 OrElse Right(FileText, 1) <> Chr(10) Then Return 0
    Dim As LongInt SortedSourceIds(0 To LINK_DIAGNOSTIC_MAX_SOURCES - 1)
    Dim As LongInt ClosedSources, ProcedureMaximum, ModuleCapacity, SourceCapacity, ProcedureCapacity, CallbackCapacity
    Dim As LongInt Position = 1
    Dim As Integer HeaderSeen, TotalsSeen, LinkSeen, FooterSeen, ArgumentsSeen
    Do While Position <= Len(FileText)
        Dim As LongInt EndPosition = InStr(Position, FileText, Chr(10))
        Dim As String LineText = Mid(FileText, Position, EndPosition - Position)
        If Right(LineText, 1) = Chr(13) Then LineText = Left(LineText, Len(LineText) - 1)
        Position = EndPosition + 1
        If FooterSeen OrElse Len(LineText) > 1048576 Then Return 0
        Dim As String Fields(0 To 12)
        If LinkDiagnosticFields(LineText, Fields(), LinkDiagnosticsVersion) = 0 Then Return 0
        If HeaderSeen = 0 Then
            If Fields(0) <> "FBCLNK" OrElse (Fields(1) <> "1" AndAlso Fields(1) <> "2") OrElse _
               FblintSemanticProducerSupported(Fields(2)) = 0 Then Return 0
            LinkDiagnosticsVersion = IIf(Fields(1) = "2", 2, 1)
            HeaderSeen = -1
            Continue Do
        End If
        Dim As LongInt IdentityValue, ModuleValue, NumberValue, RawLine, RawColumn, SourcePosition
        Select Case Fields(0)
        Case "M"
            If ArgumentsSeen OrElse TotalsSeen OrElse ClosedSources <> LinkDiagnosticSourceCount OrElse _
               LinkDiagnosticModuleCount >= LINK_DIAGNOSTIC_MAX_RECORDS OrElse _
               LinkDiagnosticNumber(Fields(1), IdentityValue, LinkDiagnosticModuleCount + 1, LinkDiagnosticModuleCount + 1) = 0 OrElse _
               LinkDiagnosticPath(Fields(2)) = 0 OrElse Len(Fields(3)) = 0 OrElse InStr(Fields(3), Chr(0)) OrElse _
               LinkDiagnosticNumber(Fields(4), NumberValue, 0, 4) = 0 Then Return 0
            If LinkDiagnosticModuleCount = 0 AndAlso ComparablePath(Fields(2)) <> ComparablePath(RootPath) Then Return 0
            If LinkDiagnosticModuleCount = ModuleCapacity Then
                ModuleCapacity = IIf(ModuleCapacity = 0, 32, ModuleCapacity * 2)
                ReDim Preserve LinkDiagnosticModules(1 To ModuleCapacity)
            End If
            LinkDiagnosticModuleCount += 1
            With LinkDiagnosticModules(LinkDiagnosticModuleCount)
                .SourcePath = Fields(2): .TargetText = Fields(3): .Backend = NumberValue
            End With
        Case "FILE"
            If ArgumentsSeen OrElse TotalsSeen OrElse LinkDiagnosticModuleCount = 0 OrElse _
               LinkDiagnosticSourceCount >= LINK_DIAGNOSTIC_MAX_SOURCES OrElse _
               LinkDiagnosticNumber(Fields(1), IdentityValue, LinkDiagnosticSourceCount + 1, LinkDiagnosticSourceCount + 1) = 0 OrElse _
               LinkDiagnosticNumber(Fields(2), ModuleValue, LinkDiagnosticModuleCount, LinkDiagnosticModuleCount) = 0 OrElse _
               LinkDiagnosticPath(Fields(3)) = 0 OrElse Len(Fields(4)) <> 64 Then Return 0
            For Index As Integer = 1 To 64
                Dim As Integer Code = Asc(Fields(4), Index)
                If (Code < Asc("0") OrElse Code > Asc("9")) AndAlso (Code < Asc("a") OrElse Code > Asc("f")) Then Return 0
            Next Index
            Dim As ULongInt SourceBytes
            If LinkDiagnosticBytes(Fields(5), SourceBytes) = 0 Then Return 0
            LinkDiagnosticSourcePosition ModuleValue, Fields(3), SortedSourceIds(), SourcePosition
            For Index As LongInt = LinkDiagnosticSourceCount To SourcePosition + 1 Step -1
                SortedSourceIds(Index) = SortedSourceIds(Index - 1)
            Next Index
            LinkDiagnosticSourceCount += 1
            If LinkDiagnosticSourceCount > SourceCapacity Then
                SourceCapacity = IIf(SourceCapacity = 0, 32, SourceCapacity * 2)
                ReDim Preserve LinkDiagnosticSources(1 To SourceCapacity)
            End If
            SortedSourceIds(SourcePosition) = LinkDiagnosticSourceCount
            With LinkDiagnosticSources(LinkDiagnosticSourceCount)
                .ModuleId = ModuleValue: .SourcePath = Fields(3): .DigestText = Fields(4): .Bytes = SourceBytes
            End With
        Case "SRE"
            If ArgumentsSeen OrElse TotalsSeen OrElse _
               LinkDiagnosticNumber(Fields(1), IdentityValue, 1, LinkDiagnosticSourceCount) = 0 OrElse Fields(2) <> "verified" Then Return 0
            With LinkDiagnosticSources(IdentityValue)
                If .Verified OrElse .ModuleId <> LinkDiagnosticModuleCount Then Return 0
                .Verified = -1
            End With
            ClosedSources += 1
        Case "P"
            If ArgumentsSeen OrElse TotalsSeen OrElse LinkDiagnosticModuleCount = 0 OrElse _
               LinkDiagnosticProcedureCount >= LINK_DIAGNOSTIC_MAX_RECORDS OrElse _
               LinkDiagnosticNumber(Fields(1), IdentityValue, 1, LINK_DIAGNOSTIC_MAX_RECORDS) = 0 OrElse _
               LinkDiagnosticNumber(Fields(2), ModuleValue, LinkDiagnosticModuleCount, LinkDiagnosticModuleCount) = 0 OrElse _
               (Fields(3) <> "sub" AndAlso Fields(3) <> "function" AndAlso Fields(3) <> "other") OrElse _
               (Fields(4) <> "prototype" AndAlso Fields(4) <> "definition") OrElse LinkDiagnosticSymbol(Fields(5)) = 0 OrElse _
               LinkDiagnosticPath(Fields(8)) = 0 OrElse _
               LinkDiagnosticSourcePosition(ModuleValue, Fields(8), SortedSourceIds(), SourcePosition) = 0 Then Return 0
            With LinkDiagnosticModules(ModuleValue)
                If Fields(6) <> "observed" AndAlso Fields(6) <> "unobserved" AndAlso _
                   Fields(6) <> "unsupported-backend" Then Return 0
            End With
            If Fields(6) = "observed" Then
                If LinkDiagnosticSymbol(Fields(7)) = 0 Then Return 0
            Else
                If Len(Fields(7)) Then Return 0
            End If
            If Schema20Flag(Fields(9)) = 0 OrElse _
               LinkDiagnosticNumber(Fields(10), RawLine, 0, 2147483647) = 0 OrElse _
               LinkDiagnosticNumber(Fields(11), RawColumn, 0, 2147483647) = 0 Then Return 0
            If (Fields(9) = "0" AndAlso (RawLine <> 0 OrElse RawColumn <> 0)) OrElse _
               (Fields(9) = "1" AndAlso RawLine = 0) Then Return 0
            If LinkDiagnosticsVersion = 2 AndAlso Schema20Flag(Fields(12)) = 0 Then Return 0
            If IdentityValue > ProcedureCapacity Then
                If ProcedureCapacity = 0 Then ProcedureCapacity = 128
                Do While IdentityValue > ProcedureCapacity
                    ProcedureCapacity *= 2
                Loop
                ReDim Preserve LinkDiagnosticProcedures(1 To ProcedureCapacity)
            End If
            If LinkDiagnosticProcedures(IdentityValue).Identity Then Return 0
            With LinkDiagnosticProcedures(IdentityValue)
                .Identity = IdentityValue: .ModuleId = ModuleValue
                .KindText = Fields(3): .RoleText = Fields(4): .Spelling = Fields(5)
                .ObjectState = Fields(6): .ObjectSymbol = Fields(7): .SourcePath = Fields(8)
                .PhysicalPoint = (Fields(9) = "1"): .PhysicalLine = RawLine: .PhysicalColumn = RawColumn
                .NativeAccessed = (Fields(12) = "1")
            End With
            If IdentityValue > ProcedureMaximum Then ProcedureMaximum = IdentityValue
            LinkDiagnosticProcedureCount += 1
        Case "ARGS"
            If ArgumentsSeen OrElse TotalsSeen OrElse ClosedSources <> LinkDiagnosticSourceCount OrElse _
               Len(Fields(1)) = 0 OrElse InStr(Fields(1), Chr(0)) Then Return 0
            LinkDiagnosticsArguments = Fields(1)
            ArgumentsSeen = -1
        Case "U"
            If ArgumentsSeen = 0 OrElse TotalsSeen OrElse LinkDiagnosticCallbackCount >= LINK_DIAGNOSTIC_MAX_RECORDS OrElse _
               LinkDiagnosticNumber(Fields(1), IdentityValue, LinkDiagnosticCallbackCount + 1, LinkDiagnosticCallbackCount + 1) = 0 OrElse _
               (Fields(2) <> "undefined-symbol" AndAlso Fields(2) <> "missing-lib") OrElse LinkDiagnosticSymbol(Fields(3)) = 0 Then Return 0
            If LinkDiagnosticCallbackCount = CallbackCapacity Then
                CallbackCapacity = IIf(CallbackCapacity = 0, 32, CallbackCapacity * 2)
                ReDim Preserve LinkDiagnosticCallbacks(1 To CallbackCapacity)
            End If
            LinkDiagnosticCallbackCount += 1
            With LinkDiagnosticCallbacks(LinkDiagnosticCallbackCount)
                .KindText = Fields(2): .SymbolText = Fields(3)
            End With
        Case "TOTAL"
            If TotalsSeen OrElse ClosedSources <> LinkDiagnosticSourceCount OrElse ProcedureMaximum <> LinkDiagnosticProcedureCount OrElse _
               LinkDiagnosticNumber(Fields(1), NumberValue, LinkDiagnosticModuleCount, LinkDiagnosticModuleCount) = 0 OrElse _
               LinkDiagnosticNumber(Fields(2), NumberValue, LinkDiagnosticSourceCount, LinkDiagnosticSourceCount) = 0 OrElse _
               LinkDiagnosticNumber(Fields(3), NumberValue, LinkDiagnosticProcedureCount, LinkDiagnosticProcedureCount) = 0 Then Return 0
            TotalsSeen = -1
        Case "LINK"
            If TotalsSeen = 0 OrElse LinkSeen OrElse Schema20Flag(Fields(1)) = 0 OrElse Schema20Flag(Fields(2)) = 0 OrElse _
               LinkDiagnosticNumber(Fields(3), NumberValue, -2147483648ll, 2147483647) = 0 OrElse _
               (Fields(4) <> "available" AndAlso Fields(4) <> "unavailable") Then Return 0
            If Fields(1) = "0" Then
                If Fields(2) <> "0" OrElse NumberValue <> 0 OrElse Fields(4) <> "unavailable" OrElse _
                   Len(Fields(5)) OrElse ArgumentsSeen OrElse LinkDiagnosticCallbackCount Then Return 0
            Else
                If Fields(2) <> "1" OrElse ArgumentsSeen = 0 OrElse Len(Fields(5)) = 0 OrElse InStr(Fields(5), Chr(0)) Then Return 0
                If LinkDiagnosticCallbackCount AndAlso (Fields(4) <> "available" OrElse NumberValue <= 0) Then Return 0
            End If
            LinkDiagnosticsAttempted = (Fields(1) = "1"): LinkDiagnosticsCompleted = (Fields(2) = "1")
            LinkDiagnosticsNativeExit = NumberValue: LinkDiagnosticsCoverage = Fields(4): LinkDiagnosticsTool = Fields(5)
            LinkSeen = -1
        Case "END"
            If LinkSeen = 0 OrElse Fields(1) <> LTrim(Str(LinkDiagnosticsVersion)) OrElse Schema20Flag(Fields(3)) = 0 OrElse _
               LinkDiagnosticNumber(Fields(2), NumberValue, LinkDiagnosticCallbackCount, LinkDiagnosticCallbackCount) = 0 Then Return 0
            If Fields(3) = "1" AndAlso (LinkDiagnosticCallbackCount OrElse LinkDiagnosticsNativeExit <> 0) Then Return 0
            If (Fields(3) = "1") <> (CompilerExitCode = 0) Then Return 0
            If Fields(3) = "1" Then
                For Index As LongInt = 1 To LinkDiagnosticModuleCount
                    If LinkDiagnosticSourcePosition(Index, LinkDiagnosticModules(Index).SourcePath, SortedSourceIds(), SourcePosition) = 0 Then Return 0
                Next Index
            End If
            LinkDiagnosticsSucceeded = (Fields(3) = "1")
            FooterSeen = -1
        Case Else
            Return 0
        End Select
    Loop
    If FooterSeen = 0 OrElse (Len(RootPath) > 0 AndAlso LinkDiagnosticModuleCount = 0) Then Return 0
    LinkDiagnosticsRoot = RootPath
    LinkDiagnosticsComplete = -1
    Return -1
End Function

Function LoadLinkDiagnostics(ByRef ArtifactPath As String, ByRef RootPath As String, _
    ByVal CompilerExitCode As Long) As Integer
    ResetLinkDiagnostics
    If ReadLinkDiagnostics(ArtifactPath, RootPath, CompilerExitCode) = 0 Then
        ResetLinkDiagnostics
        Return 0
    End If
    Return -1
End Function

#EndIf
' end of fb_linter_link_diagnostics.bi
