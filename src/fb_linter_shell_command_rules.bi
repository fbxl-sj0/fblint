' Project: fb-linter process and build policies
' File: fb_linter_shell_command_rules.bi
' Purpose: Review compiler-resolved command values at actual process calls.
' Responsibilities: Executable paths, remote pipelines and build command contracts.
' This file intentionally does NOT execute commands or claim external CI coverage.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SHELL_COMMAND_RULES_BI
#Define FB_LINTER_SHELL_COMMAND_RULES_BI
#Include Once "fb_linter_command_values.bi"

Const SHELL_POLICY_RELATIVE As Integer = 1
Const SHELL_POLICY_REMOTE As Integer = 2
Const SHELL_POLICY_OUTPUT As Integer = 4
Const SHELL_POLICY_CLEAN As Integer = 8
Const SHELL_POLICY_GLOB As Integer = 16
Const SHELL_POLICY_MASKED As Integer = 32
Const SHELL_POLICY_COVERAGE As Integer = 64
Const SHELL_POLICY_COMPILER As Integer = 128

Private Function ShellPolicySourceWord(ByRef WordText As String) As Integer
    Return Right(LCase(WordText), 4) = ".bas" OrElse Right(LCase(WordText), 3) = ".bi"
End Function

Private Function ShellPolicyRiskyInput(ByRef WordText As String) As Integer
    Dim As String NameText = LCase(WordText)
    Dim As Integer Slash = InStrRev(NameText, "/"), Backslash = InStrRev(NameText, Chr(92))
    If Backslash > Slash Then Slash = Backslash
    NameText = Mid(NameText, Slash + 1)
    If NameText = "*" OrElse NameText = "*.*" OrElse NameText = "**" OrElse NameText = "*.o" OrElse _
       NameText = "*.obj" OrElse NameText = "*.pdb" Then Return -1
    Return HardcodedCredentialName(NameText)
End Function

' These flags describe structural facts about this single command value.
' In particular, CLEAN means no earlier cleanup COMMAND in this value, not
' proof that a separate staging routine has never cleaned the directory.
Private Function ShellPolicyCommands(ByRef Text As String, ByVal Language As String, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0, ByVal ReviewPath As Integer = -1) As Integer
    If Depth > 4 Then Return 0
    Dim As CommandValueProgram Program
    If CommandValueParse(Text, Language, Program, WorkLeft) = 0 Then Return 0
    Dim As Integer Flags, First = 0, CleanSeen, FetchSeen, FollowingPipe
    Dim As String BuildSources, LintSources
    Dim As Integer BuildVector, LintVector, UnknownVector
    For EndSlot As Integer = 0 To Program.Count
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If EndSlot < Program.Count AndAlso Program.Words(EndSlot).Kind <> "control" Then Continue For
        Dim As Integer Last = EndSlot - 1
        If Language <> "windows" AndAlso Language <> "powershell" Then
            Do While First <= Last AndAlso Program.Words(First).Kind = "word" AndAlso CommandValueAssignmentWord(Program.Words(First).Text)
                First += 1
            Loop
        End If
        If First <= Last AndAlso Program.Words(First).Kind = "word" AndAlso Program.Words(First).Expanded = 0 Then
            Dim As String Executable = Program.Words(First).Text
            Dim As String NameText = CommandValueBaseName(Executable, Language)
            If ReviewPath AndAlso CommandValueBuiltin(Executable, Language) = 0 AndAlso CommandValueAbsolute(Executable, Language) = 0 Then Flags Or= SHELL_POLICY_RELATIVE
            Dim As Integer CompilerCommand = NameText = "fbc" OrElse NameText = "fbc32" OrElse NameText = "fbc64"
            Dim As Integer LintCommand = NameText = "fblint" OrElse NameText = "fb_linter"
            Dim As Integer PackageCommand = NameText = "tar" OrElse NameText = "7z" OrElse NameText = "7za" OrElse _
                NameText = "zip" OrElse NameText = "compress-archive" OrElse NameText = "package" OrElse NameText = "release"
            If NameText = "tar" Then
                PackageCommand = 0
                For ActionSlot As Integer = First + 1 To Last
                    Dim As String ActionText = Program.Words(ActionSlot).Text
                    If ActionText = "--create" OrElse ActionText = "--append" OrElse ActionText = "--update" Then PackageCommand = -1
                    If Left(ActionText, 1) = "-" AndAlso Left(ActionText, 2) <> "--" AndAlso Len(ActionText) <= 6 Then
                        If InStr(ActionText, "c") OrElse InStr(ActionText, "r") OrElse InStr(ActionText, "u") Then PackageCommand = -1
                        If InStr(ActionText, "t") OrElse InStr(ActionText, "x") Then PackageCommand = 0: Exit For
                    End If
                    If ActionSlot = First + 1 AndAlso Left(ActionText, 1) <> "-" AndAlso _
                       Len(ActionText) <= 5 AndAlso InStr(ActionText, "f") AndAlso _
                       (InStr(ActionText, "c") OrElse InStr(ActionText, "r") OrElse InStr(ActionText, "u")) Then PackageCommand = -1
                Next ActionSlot
            End If
            Dim As Integer ArchiveOutputSkipped, ArchiveActionSkipped, ExpectOutput, ExpectSkip, OutputDirectory
            Dim As Integer FetchNetwork, FetchSkip, FetchCommand = NameText = "curl" OrElse NameText = "invoke-webrequest" OrElse NameText = "iwr"
            Dim As Integer WgetCommand = NameText = "wget", WgetStdout
            If NameText = "rm" OrElse NameText = "rmdir" OrElse NameText = "del" OrElse NameText = "erase" OrElse _
               NameText = "remove-item" OrElse NameText = "clean" Then CleanSeen = -1
            If FollowingPipe AndAlso FetchSeen AndAlso InStr(",sh,bash,dash,ksh,zsh,pwsh,powershell,iex,invoke-expression,", "," + NameText + ",") Then Flags Or= SHELL_POLICY_REMOTE
            Dim As Integer NextRedirect
            For Slot As Integer = First + 1 To Last
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                With Program.Words(Slot)
                    If .Kind = "redirect" Then NextRedirect = -1: Continue For
                    If NextRedirect Then NextRedirect = 0: Continue For
                    If .Kind <> "word" Then Continue For
                    Dim As String WordText = .Text, LowerWord = LCase(WordText)
                    If ExpectOutput Then
                        If InStr(WordText, "/") OrElse InStr(WordText, Chr(92)) Then OutputDirectory = -1
                        ExpectOutput = 0: Continue For
                    End If
                    If ExpectSkip Then ExpectSkip = 0: Continue For
                    If CompilerCommand Then
                        If LowerWord = "-x" OrElse LowerWord = "-o" Then ExpectOutput = -1: Continue For
                        If InStr(",-i,-p,-l,-lang,-target,-arch,-gen,-d,-main,", "," + LowerWord + ",") Then ExpectSkip = -1: Continue For
                        If ShellPolicySourceWord(WordText) Then
                            BuildVector = -1
                            If .Expanded OrElse InStr(WordText, "*") OrElse InStr(WordText, "?") OrElse InStr(WordText, "[") Then UnknownVector = -1
                            If Language = "windows" Then WordText = LCase(WordText)
                            WordText = ReplaceAll(WordText, Chr(92), "/")
                            If Left(WordText, 2) = "./" Then WordText = Mid(WordText, 3)
                            BuildSources += Chr(9) + WordText + Chr(9)
                        End If
                    ElseIf LintCommand Then
                        If ShellPolicySourceWord(WordText) Then
                            LintVector = -1
                            If .Expanded OrElse InStr(WordText, "*") OrElse InStr(WordText, "?") OrElse InStr(WordText, "[") Then UnknownVector = -1
                            If Language = "windows" Then WordText = LCase(WordText)
                            WordText = ReplaceAll(WordText, Chr(92), "/")
                            If Left(WordText, 2) = "./" Then WordText = Mid(WordText, 3)
                            LintSources += Chr(9) + WordText + Chr(9)
                        End If
                    End If
                    If FetchSkip Then
                        FetchSkip = 0
                    ElseIf InStr(",-H,--header,-x,--proxy,-e,--referer,-d,--data,--data-binary,", "," + WordText + ",") Then
                        FetchSkip = -1
                    ElseIf Left(WordText, 7) = "http://" OrElse Left(WordText, 8) = "https://" Then
                        FetchNetwork = -1
                    End If
                    If FetchCommand AndAlso (WordText = "-o" OrElse WordText = "--output") Then
                        If Slot >= Last OrElse Program.Words(Slot + 1).Text <> "-" Then FetchCommand = 0
                    End If
                    If FetchCommand AndAlso Left(WordText, 9) = "--output=" AndAlso WordText <> "--output=-" Then FetchCommand = 0
                    If WgetCommand AndAlso ((WordText = "-O" AndAlso Slot < Last AndAlso Program.Words(Slot + 1).Text = "-") OrElse WordText = "--output-document=-") Then WgetStdout = -1
                    If PackageCommand Then
                        If Left(WordText, 1) = "-" Then
                            If LowerWord = "-f" OrElse LowerWord = "--file" OrElse LowerWord = "-destinationpath" OrElse _
                               LowerWord = "--destinationpath" OrElse WordText = "-C" OrElse LowerWord = "--directory" Then ExpectSkip = -1
                            If NameText = "tar" AndAlso InStr(LowerWord, "f") AndAlso Len(LowerWord) <= 6 Then ExpectSkip = -1
                            Continue For
                        End If
                        If (NameText = "7z" OrElse NameText = "7za") AndAlso ArchiveActionSkipped = 0 Then
                            ArchiveActionSkipped = -1
                            If WordText <> "a" AndAlso WordText <> "u" Then PackageCommand = 0
                            Continue For
                        End If
                        If (NameText = "7z" OrElse NameText = "7za" OrElse NameText = "zip") AndAlso ArchiveOutputSkipped = 0 Then
                            ArchiveOutputSkipped = -1: Continue For
                        End If
                        If NameText = "tar" AndAlso ArchiveActionSkipped = 0 AndAlso InStr(WordText, "f") AndAlso Len(WordText) <= 5 AndAlso _
                           InStr(WordText, ".") = 0 AndAlso InStr(WordText, "/") = 0 Then
                            ArchiveActionSkipped = -1: ExpectSkip = -1: Continue For
                        End If
                        If ShellPolicyRiskyInput(WordText) Then Flags Or= SHELL_POLICY_GLOB
                    End If
                End With
            Next Slot
            If CompilerCommand Then
                Flags Or= SHELL_POLICY_COMPILER
                If OutputDirectory = 0 Then Flags Or= SHELL_POLICY_OUTPUT
                If EndSlot < Program.Count AndAlso Program.Words(EndSlot).Text = "||" Then
                    If EndSlot + 1 < Program.Count Then
                        Dim As String Fallback = Program.Words(EndSlot + 1).Text
                        If Language = "windows" OrElse Language = "powershell" Then Fallback = LCase(Fallback)
                        If ((Language <> "windows" AndAlso Language <> "powershell") AndAlso (Fallback = "true" OrElse Fallback = ":")) OrElse _
                           (Fallback = "exit" AndAlso EndSlot + 2 < Program.Count AndAlso Program.Words(EndSlot + 2).Text = "0") Then Flags Or= SHELL_POLICY_MASKED
                    End If
                End If
                If EndSlot < Program.Count AndAlso Program.Words(EndSlot).Text = "&" AndAlso Language <> "windows" Then Flags Or= SHELL_POLICY_MASKED
            End If
            If PackageCommand AndAlso CleanSeen = 0 Then Flags Or= SHELL_POLICY_CLEAN
            If WgetCommand AndAlso WgetStdout Then FetchCommand = -1
            If FetchCommand AndAlso FetchNetwork Then FetchSeen = -1
            ' A quoted body passed to an explicitly named command interpreter
            ' has its own language. Only the complete, single body argument is
            ' opened here; unquoted fragments are not reconstructed as a script.
            For Slot As Integer = First + 1 To Last - 1
                Dim As String OptionText = LCase(Program.Words(Slot).Text), InnerLanguage
                If (NameText = "cmd" AndAlso OptionText = "/c") Then InnerLanguage = "windows"
                If (NameText = "powershell" OrElse NameText = "pwsh") AndAlso (OptionText = "-command" OrElse OptionText = "-c") Then InnerLanguage = "powershell"
                If (NameText = "sh" OrElse NameText = "bash") AndAlso OptionText = "-c" Then InnerLanguage = "linux"
                If Len(InnerLanguage) AndAlso Slot + 1 = Last Then _
                    Flags Or= ShellPolicyCommands(Program.Words(Last).Text, InnerLanguage, WorkLeft, Depth + 1, 0)
            Next Slot
        End If
        FollowingPipe = 0
        If EndSlot < Program.Count Then FollowingPipe = Program.Words(EndSlot).Text = "|"
        If FollowingPipe = 0 Then FetchSeen = 0
        First = EndSlot + 1
    Next EndSlot
    If BuildVector AndAlso LintVector AndAlso UnknownVector = 0 Then
        Dim As Integer Position = 1
        Do While Position <= Len(BuildSources)
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Dim As Integer EndPosition = InStr(Position + 1, BuildSources, Chr(9))
            If EndPosition = 0 Then Exit Do
            Dim As String SourceWord = Mid(BuildSources, Position, EndPosition - Position + 1)
            If InStr(LintSources, SourceWord) = 0 Then Flags Or= SHELL_POLICY_COVERAGE
            Position = EndPosition + 1
        Loop
    End If
    Return Flags
End Function

#EndIf
' end of fb_linter_shell_command_rules.bi
