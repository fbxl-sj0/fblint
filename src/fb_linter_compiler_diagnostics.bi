' Project: fb-linter compiler integration
' File: fb_linter_compiler_diagnostics.bi
' Purpose: Retain complete compiler diagnostics even when a module is rejected.
' Responsibilities: Strict transport validation, bounded storage and source sites.
' This file intentionally does NOT accept recovered AST facts or parse stdout.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_COMPILER_DIAGNOSTICS_BI
#Define FB_LINTER_COMPILER_DIAGNOSTICS_BI

#Include Once "fb_linter_semantic_producer.bi"

Const COMPILER_DIAGNOSTIC_MAX_RECORDS As LongInt = 100000
Const COMPILER_DIAGNOSTIC_MAX_SOURCES As LongInt = 5000
Const COMPILER_DIAGNOSTIC_MAX_BYTES As LongInt = 67108864
Type CompilerDiagnostic
    SeverityText As String
    KindText As String
    SourcePath As String
    MessageText As String
    DetailText As String
    CustomText As String
    Code As LongInt
    SourceLine As LongInt
    PhysicalLine As LongInt
    PhysicalColumn As LongInt
    PhysicalPoint As Integer
End Type

' One root owns these retained observations until the next root is analyzed.
' Completion is set only after every record, dependency and total validates.
Dim Shared CompilerDiagnostics() As CompilerDiagnostic
Dim Shared As LongInt CompilerDiagnosticCount
Dim Shared As Integer CompilerDiagnosticsSignatureMismatchesComplete
Dim Shared As Integer CompilerDiagnosticsVariableCaseCollisionsComplete
Dim Shared As Integer CompilerDiagnosticsUnclosedProceduresComplete
Dim Shared As Integer CompilerDiagnosticsErrorResumeSyntaxComplete
Dim Shared As Integer CompilerDiagnosticsSuffixAsConflictsComplete
Dim Shared As Integer CompilerDiagnosticsComplete
Dim Shared As Integer CompilerDiagnosticsUnsupported
Dim Shared As String CompilerDiagnosticsRoot

Sub ResetCompilerDiagnostics()
    Erase CompilerDiagnostics
    CompilerDiagnosticCount = 0
    CompilerDiagnosticsComplete = 0
    CompilerDiagnosticsSignatureMismatchesComplete = 0
    CompilerDiagnosticsVariableCaseCollisionsComplete = 0
    CompilerDiagnosticsUnclosedProceduresComplete = 0
    CompilerDiagnosticsErrorResumeSyntaxComplete = 0
    CompilerDiagnosticsSuffixAsConflictsComplete = 0
    CompilerDiagnosticsRoot = ""
End Sub

Function CompilerDiagnosticFields(ByRef LineText As String, Fields() As String) As Integer
    Dim As Integer Count
    Select Case FblintTsvField(LineText, 0)
    Case "FBCDIA", "SRC": Count = 3
    Case "M", "CAP", "ME": Count = 4
    Case "DC": Count = 3
    Case "DP": Count = 9
    Case "DI": Count = 14
    Case "END": Count = 7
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

Function CompilerDiagnosticNumber(ByRef TextIn As String, ByRef ValueOut As LongInt, _
    ByVal MinimumValue As LongInt, ByVal MaximumValue As LongInt) As Integer
    If Schema20Decimal(TextIn, (MinimumValue < 0)) = 0 OrElse _
       FblintParseSemanticSignedInteger(TextIn, ValueOut) = 0 Then Return 0
    Return (ValueOut >= MinimumValue AndAlso ValueOut <= MaximumValue)
End Function

Function CompilerDiagnosticPath(ByRef PathText As String) As Integer
    Return (Len(PathText) > 0 AndAlso InStr(PathText, Chr(0)) = 0 AndAlso _
        InStr(PathText, Chr(10)) = 0 AndAlso InStr(PathText, Chr(13)) = 0)
End Function

' Sources arrive in observation order. A sorted index preserves their wire
' identities while bounding repeated path lookups in a large diagnostic set.
Private Function CompilerDiagnosticSourcePosition(ByRef PathText As String, Sources() As String, _
    SortedIds() As LongInt, ByVal SourceCount As LongInt, ByRef Position As LongInt) As Integer
    Dim As LongInt LowerPosition = 0
    Dim As LongInt UpperPosition = SourceCount
    Do While LowerPosition < UpperPosition
        Dim As LongInt MiddlePosition = LowerPosition + (UpperPosition - LowerPosition) \ 2
        If Sources(SortedIds(MiddlePosition)) < PathText Then
            LowerPosition = MiddlePosition + 1
        Else
            UpperPosition = MiddlePosition
        End If
    Loop
    Position = LowerPosition
    Return (Position < SourceCount AndAlso Sources(SortedIds(Position)) = PathText)
End Function

Private Function ReadCompilerDiagnostics(ByRef ArtifactPath As String, ByRef RootPath As String, _
    ByVal CompilerExitCode As Long) As Integer
    Dim As Integer FileNumber = FreeFile
    If Open(ArtifactPath For Binary Access Read As #FileNumber) <> 0 Then Return 0
    If LOF(FileNumber) > COMPILER_DIAGNOSTIC_MAX_BYTES Then Close #FileNumber: Return 0
    Dim As String FileText = Space(LOF(FileNumber))
    If Len(FileText) > 0 Then
        If Get(#FileNumber, , FileText) <> 0 Then Close #FileNumber: Return 0
    End If
    Close #FileNumber
    If Right(FileText, 1) <> Chr(10) Then Return 0
    Dim As String Sources(0 To COMPILER_DIAGNOSTIC_MAX_SOURCES - 1)
    Dim As LongInt SortedSourceIds(0 To COMPILER_DIAGNOSTIC_MAX_SOURCES - 1)
    Dim As LongInt SourceCount, ModuleCount, ErrorCount, Capacity
    Dim As LongInt SignatureModule, SignatureModuleCount
    Dim As LongInt VariableModule, VariableModuleCount
    Dim As LongInt UnclosedModule, UnclosedModuleCount
    Dim As LongInt ErrorResumeModule, ErrorResumeModuleCount
    Dim As LongInt SuffixAsModule, SuffixAsModuleCount
    Dim As LongInt Position = 1
    Dim As Integer HeaderSeen, FooterSeen, RootSeen
    ' Newer compilers frame each diagnostic with a context and parameters,
    ' and close every module attempt. Legacy streams lack these capabilities.
    Dim As Integer ContextCapability, AttemptCapability, WarningCapability
    Dim As Integer ModuleClosed, ContextPending
    Dim As LongInt ExpectedParameters, SeenParameters
    Do While Position <= Len(FileText)
        Dim As LongInt EndPosition = InStr(Position, FileText, Chr(10))
        Dim As String LineText = Mid(FileText, Position, EndPosition - Position)
        If Right(LineText, 1) = Chr(13) Then LineText = Left(LineText, Len(LineText) - 1)
        Position = EndPosition + 1
        If FooterSeen OrElse Len(LineText) > 1048576 Then Return 0
        Dim As String Fields(0 To 13)
        If CompilerDiagnosticFields(LineText, Fields()) = 0 Then Return 0
        If HeaderSeen = 0 Then
            If Fields(0) <> "FBCDIA" OrElse Fields(1) <> "1" OrElse FblintSemanticProducerSupported(Fields(2)) = 0 Then Return 0
            HeaderSeen = -1
            Continue Do
        End If
        Dim As LongInt IdentityValue, ModuleValue, NumberValue, CodeValue, SourceLine, RawLine, RawColumn, SourcePosition
        Select Case Fields(0)
        Case "SRC"
            If SourceCount >= COMPILER_DIAGNOSTIC_MAX_SOURCES OrElse _
               CompilerDiagnosticNumber(Fields(1), IdentityValue, SourceCount + 1, SourceCount + 1) = 0 OrElse _
               CompilerDiagnosticPath(Fields(2)) = 0 Then Return 0
            If CompilerDiagnosticSourcePosition(Fields(2), Sources(), SortedSourceIds(), SourceCount, SourcePosition) Then Return 0
            For Index As LongInt = SourceCount To SourcePosition + 1 Step -1
                SortedSourceIds(Index) = SortedSourceIds(Index - 1)
            Next Index
            SortedSourceIds(SourcePosition) = SourceCount
            Sources(SourceCount) = Fields(2)
            SourceCount += 1
        Case "M"
            If AttemptCapability AndAlso ModuleCount > 0 AndAlso ModuleClosed = 0 Then Return 0
            If ContextPending OrElse SeenParameters <> ExpectedParameters Then Return 0
            If ContextCapability OrElse AttemptCapability OrElse WarningCapability Then
                If ContextCapability = 0 OrElse AttemptCapability = 0 OrElse WarningCapability = 0 Then Return 0
            End If
            ModuleClosed = 0
            If ModuleCount >= COMPILER_DIAGNOSTIC_MAX_RECORDS OrElse _
               CompilerDiagnosticNumber(Fields(1), IdentityValue, ModuleCount + 1, ModuleCount + 1) = 0 OrElse _
               CompilerDiagnosticPath(Fields(2)) = 0 OrElse Len(Fields(3)) = 0 Then Return 0
            If CompilerDiagnosticSourcePosition(Fields(2), Sources(), SortedSourceIds(), SourceCount, SourcePosition) = 0 Then Return 0
            If ModuleCount = 0 Then
                If ComparablePath(Fields(2)) <> ComparablePath(RootPath) Then Return 0
                RootSeen = -1
            End If
            ModuleCount += 1
        Case "CAP"
            If Fields(1) = "0" Then
                If ModuleCount <> 0 OrElse SourceCount <> 0 OrElse Fields(3) <> "available" Then Return 0
                Select Case Fields(2)
                Case "reported-diagnostic-contexts"
                    If ContextCapability Then Return 0
                    ContextCapability = -1
                Case "diagnostic-attempt-lifetimes"
                    If AttemptCapability Then Return 0
                    AttemptCapability = -1
                Case "reported-warning-levels"
                    If WarningCapability Then Return 0
                    WarningCapability = -1
                Case Else: Return 0
                End Select
                Continue Do
            End If
            If AttemptCapability AndAlso ModuleClosed Then Return 0
            If ModuleCount = 0 OrElse _
               CompilerDiagnosticNumber(Fields(1), ModuleValue, ModuleCount, ModuleCount) = 0 OrElse _
               Fields(3) <> "available" Then Return 0
            Select Case Fields(2)
            Case "procedure-signature-mismatches"
                If SignatureModule = ModuleCount Then Return 0
                SignatureModule = ModuleCount
                SignatureModuleCount += 1
            Case "variable-case-collisions"
                If VariableModule = ModuleCount Then Return 0
                VariableModule = ModuleCount
                VariableModuleCount += 1
            Case "unclosed-procedures"
                If UnclosedModule = ModuleCount Then Return 0
                UnclosedModule = ModuleCount
                UnclosedModuleCount += 1
            Case "error-resume-next-syntax"
                If ErrorResumeModule = ModuleCount Then Return 0
                ErrorResumeModule = ModuleCount
                ErrorResumeModuleCount += 1
            Case "declaration-suffix-as-conflicts"
                If SuffixAsModule = ModuleCount Then Return 0
                SuffixAsModule = ModuleCount
                SuffixAsModuleCount += 1
            Case Else: Return 0
            End Select
        Case "DI"
            If (AttemptCapability AndAlso ModuleClosed) OrElse ContextPending OrElse SeenParameters <> ExpectedParameters Then Return 0
            If CompilerDiagnosticCount >= COMPILER_DIAGNOSTIC_MAX_RECORDS OrElse _
               CompilerDiagnosticNumber(Fields(1), IdentityValue, CompilerDiagnosticCount + 1, CompilerDiagnosticCount + 1) = 0 OrElse _
               CompilerDiagnosticNumber(Fields(2), ModuleValue, ModuleCount, ModuleCount) = 0 OrElse ModuleCount = 0 OrElse _
               Schema20Choice(Fields(3), "|error|warning|") = 0 OrElse _
               CompilerDiagnosticNumber(Fields(4), CodeValue, 0, 2147483647) = 0 OrElse _
               CompilerDiagnosticPath(Fields(6)) = 0 OrElse _
               CompilerDiagnosticNumber(Fields(7), SourceLine, -1, 2147483647) = 0 OrElse _
               Schema20Flag(Fields(11)) = 0 OrElse _
               CompilerDiagnosticNumber(Fields(12), RawLine, 0, 2147483647) = 0 OrElse _
               CompilerDiagnosticNumber(Fields(13), RawColumn, 0, 2147483647) = 0 Then Return 0
            If Fields(3) = "warning" AndAlso Len(Fields(5)) > 0 Then Return 0
            If Fields(5) = "procedure-signature-mismatch" AndAlso SignatureModule <> ModuleCount Then Return 0
            If Fields(5) = "variable-case-collision" AndAlso VariableModule <> ModuleCount Then Return 0
            If Fields(5) = "unclosed-procedure" AndAlso UnclosedModule <> ModuleCount Then Return 0
            If Fields(5) = "error-resume-next-syntax" AndAlso ErrorResumeModule <> ModuleCount Then Return 0
            If Fields(5) = "declaration-suffix-as-conflict" AndAlso SuffixAsModule <> ModuleCount Then Return 0
            If Fields(11) = "0" Then
                If RawLine <> 0 OrElse RawColumn <> 0 Then Return 0
            ElseIf RawLine = 0 OrElse SourceLine < 1 Then
                Return 0
            End If
            If CompilerDiagnosticSourcePosition(Fields(6), Sources(), SortedSourceIds(), SourceCount, SourcePosition) = 0 Then Return 0
            If CompilerDiagnosticCount >= Capacity Then
                Capacity += 256
                ReDim Preserve CompilerDiagnostics(0 To Capacity - 1)
            End If
            With CompilerDiagnostics(CompilerDiagnosticCount)
                .SeverityText = Fields(3): .Code = CodeValue: .KindText = Fields(5)
                .SourcePath = Fields(6): .SourceLine = SourceLine
                .MessageText = Fields(8): .DetailText = Fields(9): .CustomText = Fields(10)
                .PhysicalPoint = (Fields(11) = "1"): .PhysicalLine = RawLine: .PhysicalColumn = RawColumn
            End With
            CompilerDiagnosticCount += 1
            If Fields(3) = "error" Then ErrorCount += 1
            If ContextCapability Then ContextPending = -1
            ExpectedParameters = 0: SeenParameters = 0
        Case "DC"
            If ContextCapability = 0 OrElse ContextPending = 0 OrElse _
               CompilerDiagnosticNumber(Fields(1), IdentityValue, CompilerDiagnosticCount, CompilerDiagnosticCount) = 0 Then Return 0
            ' The context is a single escaped field containing thirteen tab
            ' separated compiler policy values. It cannot introduce records.
            If FblintTsvFieldCount(Fields(2)) <> 13 Then Return 0
            For Index As Integer = 0 To 12
                Dim As String Item = FblintTsvField(Fields(2), Index)
                If Index = 10 Then
                    If Len(Item) = 0 OrElse InStr(Item, Chr(0)) Then Return 0
                Else
                    If CompilerDiagnosticNumber(Item, NumberValue, -2147483648LL, 2147483647) = 0 Then Return 0
                    If Index = 0 OrElse Index = 2 OrElse Index = 6 OrElse Index = 11 Then
                        If NumberValue <> 0 AndAlso NumberValue <> 1 Then Return 0
                    End If
                    If Index = 7 Then
                        If NumberValue < 0 OrElse NumberValue > 4096 Then Return 0
                        ExpectedParameters = NumberValue
                    End If
                End If
            Next Index
            ContextPending = 0
        Case "DP"
            If ContextCapability = 0 OrElse ContextPending OrElse SeenParameters >= ExpectedParameters OrElse _
               CompilerDiagnosticNumber(Fields(1), IdentityValue, CompilerDiagnosticCount, CompilerDiagnosticCount) = 0 OrElse _
               CompilerDiagnosticNumber(Fields(2), NumberValue, SeenParameters + 1, SeenParameters + 1) = 0 OrElse _
               CompilerDiagnosticNumber(Fields(3), NumberValue, -2147483648LL, 2147483647) = 0 OrElse _
               CompilerDiagnosticNumber(Fields(4), NumberValue, -2147483648LL, 2147483647) = 0 Then Return 0
            If Schema20Choice(Fields(8), "|none|unknown-symbol|constructor|destructor|operator|procedure-pointer|procedure|") = 0 Then Return 0
            SeenParameters += 1
        Case "ME"
            If AttemptCapability = 0 OrElse ModuleCount = 0 OrElse ModuleClosed OrElse ContextPending OrElse _
               SeenParameters <> ExpectedParameters OrElse _
               CompilerDiagnosticNumber(Fields(1), ModuleValue, ModuleCount, ModuleCount) = 0 OrElse _
               CompilerDiagnosticNumber(Fields(3), NumberValue, -1, 2147483647) = 0 Then Return 0
            Select Case Fields(2)
            Case "accepted", "restarted"
                If NumberValue <> 0 Then Return 0
            Case "rejected"
                If NumberValue <= 0 Then Return 0
            Case "aborted"
                If NumberValue <> -1 Then Return 0
            Case Else: Return 0
            End Select
            ModuleClosed = -1
        Case "END"
            If ContextPending OrElse SeenParameters <> ExpectedParameters OrElse _
               (AttemptCapability AndAlso ModuleClosed = 0) Then Return 0
            If Fields(1) <> "1" OrElse ModuleCount = 0 OrElse RootSeen = 0 OrElse _
               CompilerDiagnosticNumber(Fields(2), NumberValue, ModuleCount, ModuleCount) = 0 OrElse _
               CompilerDiagnosticNumber(Fields(3), NumberValue, SourceCount, SourceCount) = 0 OrElse _
               CompilerDiagnosticNumber(Fields(4), NumberValue, CompilerDiagnosticCount, CompilerDiagnosticCount) = 0 OrElse _
               CompilerDiagnosticNumber(Fields(5), NumberValue, ErrorCount, ErrorCount) = 0 OrElse _
               Schema20Flag(Fields(6)) = 0 Then Return 0
            If (Fields(6) = "1") <> (CompilerExitCode = 0) Then Return 0
            If Fields(6) = "1" AndAlso ErrorCount > 0 Then Return 0
            FooterSeen = -1
        Case Else
            Return 0
        End Select
    Loop
    If FooterSeen = 0 Then Return 0
    CompilerDiagnosticsRoot = RootPath
    CompilerDiagnosticsComplete = -1
    CompilerDiagnosticsSignatureMismatchesComplete = (SignatureModuleCount = ModuleCount)
    CompilerDiagnosticsVariableCaseCollisionsComplete = (VariableModuleCount = ModuleCount)
    CompilerDiagnosticsUnclosedProceduresComplete = (UnclosedModuleCount = ModuleCount)
    CompilerDiagnosticsErrorResumeSyntaxComplete = (ErrorResumeModuleCount = ModuleCount)
    CompilerDiagnosticsSuffixAsConflictsComplete = (SuffixAsModuleCount = ModuleCount)
    Return -1
End Function

Function LoadCompilerDiagnostics(ByRef ArtifactPath As String, ByRef RootPath As String, _
    ByVal CompilerExitCode As Long) As Integer
    ResetCompilerDiagnostics
    If ReadCompilerDiagnostics(ArtifactPath, RootPath, CompilerExitCode) = 0 Then
        ResetCompilerDiagnostics
        Return 0
    End If
    Return -1
End Function

#EndIf
' end of fb_linter_compiler_diagnostics.bi
