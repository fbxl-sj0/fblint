' Project: fb-linter command value queries
' File: fb_linter_command_values.bi
' Purpose: Read the command language supplied to a selected process call.
' Responsibilities: Compiler string values and bounded, unambiguous command words.
' This file intentionally does NOT parse BASIC source or expand shell variables.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_COMMAND_VALUES_BI
#Define FB_LINTER_COMMAND_VALUES_BI
#Include Once "fb_linter_semantic_string_values.bi"

' The runtime passes a zero-terminated buffer to system(). Descriptor bytes
' after its first zero cannot become shell syntax. ASCII command syntax is
' common to these targets; non-ASCII conversions are deliberately left unknown.
Private Function CommandValueString(ByRef Fact As SemanticExpressionFact, ByRef Text As String, _
    ByRef Known As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As ULong Units()
    Dim As Integer Count
    Text = "": Known = 0
    If SemanticStringConstantUnits(Fact, 0, Units(), Count, Known, WorkLeft, FailureText) = 0 Then Return 0
    If Known = 0 Then Return -1
    For Slot As Integer = 0 To Count - 1
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Units(Slot) = 0 Then Exit For
        If Units(Slot) > 127 Then Known = 0: Text = "": Return -1
        Text += Chr(Units(Slot))
    Next Slot
    Return -1
End Function

Const COMMAND_VALUE_WORD_LIMIT As Integer = 1024
Type CommandValueWord
    Text As String
    Kind As String
    Expanded As Integer
End Type
Type CommandValueProgram
    Words(Any) As CommandValueWord
    Count As Integer
End Type

Private Function CommandValueAppend(ByRef Program As CommandValueProgram, ByRef WordText As String, _
    ByVal Kind As String, ByVal Expanded As Integer) As Integer
    If Program.Count = COMMAND_VALUE_WORD_LIMIT Then Return 0
    With Program.Words(Program.Count)
        .Text = WordText: .Kind = Kind: .Expanded = Expanded
    End With
    Program.Count += 1: WordText = ""
    Return -1
End Function

' This is a grammar for command DATA, after FBC has resolved types, bindings,
' escapes and folding. Substitution, grouping and incomplete quoting are not
' interpreted. A refusal leaves the command unknown rather than guessing its
' executable. Windows cmd, POSIX sh and explicit PowerShell bodies differ in
' quoting and escape rules, so the caller supplies the language being invoked.
Private Function CommandValueParse(ByRef Text As String, ByVal Language As String, _
    ByRef Program As CommandValueProgram, ByRef WorkLeft As LongInt) As Integer
    Program.Count = 0
    ReDim Program.Words(0 To COMMAND_VALUE_WORD_LIMIT - 1)
    Dim As Integer WindowsCommand = LCase(Language) = "windows"
    Dim As Integer PowerShellCommand = Language = "powershell"
    If WindowsCommand = 0 AndAlso PowerShellCommand = 0 AndAlso _
       InStr(",linux,haiku,bsd,cygwin,android,", "," + LCase(Language) + ",") = 0 Then Return 0
    Dim As String WordText, QuoteText
    Dim As Integer Position = 1, Started, Expanded
    Do While Position <= Len(Text)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String Character = Mid(Text, Position, 1)
        If Len(QuoteText) Then
            If Character = QuoteText Then
                QuoteText = ""
            ElseIf (WindowsCommand = 0 AndAlso QuoteText <> "'") AndAlso _
                   ((PowerShellCommand AndAlso Character = "`") OrElse _
                    (PowerShellCommand = 0 AndAlso Character = Chr(92))) Then
                Position += 1: If Position > Len(Text) Then Return 0
                Dim As String Escaped = Mid(Text, Position, 1)
                If PowerShellCommand = 0 AndAlso InStr(Chr(92) + Chr(34) + "$`", Escaped) = 0 Then WordText += Chr(92)
                WordText += Escaped
            Else
                If WindowsCommand = 0 AndAlso QuoteText <> "'" AndAlso (Character = "$" OrElse Character = "`") Then Return 0
                If WindowsCommand AndAlso (Character = "%" OrElse Character = "!") Then Expanded = -1
                WordText += Character
            End If
        ElseIf Character = Chr(34) OrElse (WindowsCommand = 0 AndAlso Character = "'") Then
            Started = -1: QuoteText = Character
        ElseIf (WindowsCommand AndAlso Character = "^") OrElse _
               (PowerShellCommand AndAlso Character = "`") OrElse _
               (WindowsCommand = 0 AndAlso PowerShellCommand = 0 AndAlso Character = Chr(92)) Then
            Position += 1: If Position > Len(Text) Then Return 0
            WordText += Mid(Text, Position, 1): Started = -1
        ElseIf Character = "(" OrElse Character = ")" OrElse _
               (WindowsCommand = 0 AndAlso (Character = "$" OrElse Character = "`")) Then
            Return 0
        ElseIf WindowsCommand = 0 AndAlso Character = "#" AndAlso Started = 0 Then
            Exit Do
        ElseIf Character = " " OrElse Character = Chr(9) OrElse Character = Chr(13) Then
            If Started AndAlso CommandValueAppend(Program, WordText, "word", Expanded) = 0 Then Return 0
            Started = 0: Expanded = 0
        ElseIf Character = "|" OrElse Character = "&" OrElse Character = Chr(10) OrElse _
               (WindowsCommand = 0 AndAlso Character = ";") OrElse Character = ">" OrElse Character = "<" Then
            If Started AndAlso CommandValueAppend(Program, WordText, "word", Expanded) = 0 Then Return 0
            Started = 0: Expanded = 0
            Dim As String OperatorText = Character, Kind = "control"
            If Position < Len(Text) AndAlso Mid(Text, Position + 1, 1) = Character AndAlso _
               (Character = "|" OrElse Character = "&" OrElse Character = ">" OrElse Character = "<") Then
                OperatorText += Character: Position += 1
            End If
            If OperatorText = "<<" Then Return 0 ' A here-document body is a different input stream.
            If (Character = ">" OrElse Character = "<") AndAlso Position < Len(Text) AndAlso Mid(Text, Position + 1, 1) = "&" Then
                OperatorText += "&": Position += 1
            End If
            If Character = ">" OrElse Character = "<" Then Kind = "redirect"
            If CommandValueAppend(Program, OperatorText, Kind, 0) = 0 Then Return 0
        Else
            WordText += Character: Started = -1
            If Character = "%" OrElse Character = "!" OrElse Character = "*" OrElse Character = "?" OrElse _
               Character = "[" OrElse (Len(WordText) = 1 AndAlso Character = "~") Then Expanded = -1
        End If
        Position += 1
    Loop
    If Len(QuoteText) Then Return 0
    If Started AndAlso CommandValueAppend(Program, WordText, "word", Expanded) = 0 Then Return 0
    Return -1
End Function

Private Function CommandValueAssignmentWord(ByRef Text As String) As Integer
    Dim As Integer EqualsPosition = InStr(Text, "=")
    If EqualsPosition < 2 Then Return 0
    For Position As Integer = 1 To EqualsPosition - 1
        Dim As String Character = Mid(Text, Position, 1)
        If Character >= "A" AndAlso Character <= "Z" Then Continue For
        If Character >= "a" AndAlso Character <= "z" Then Continue For
        If Character = "_" Then Continue For
        If Position > 1 AndAlso Character >= "0" AndAlso Character <= "9" Then Continue For
        Return 0
    Next Position
    Return -1
End Function

Private Function CommandValueBaseName(ByRef WordText As String, ByVal Language As String) As String
    Dim As String NameText = WordText
    Dim As Integer Slash = InStrRev(NameText, "/")
    If Language = "windows" OrElse Language = "powershell" Then
        Dim As Integer Backslash = InStrRev(NameText, Chr(92))
        If Backslash > Slash Then Slash = Backslash
        NameText = LCase(Mid(NameText, Slash + 1))
        If Right(NameText, 4) = ".exe" Then NameText = Left(NameText, Len(NameText) - 4)
    Else
        NameText = Mid(NameText, Slash + 1)
    End If
    Return NameText
End Function

Private Function CommandValueBuiltin(ByRef WordText As String, ByVal Language As String) As Integer
    Dim As String NameText = WordText
    If Language = "windows" Then
        NameText = UCase(NameText)
        Return InStr(",ASSOC,CALL,CD,CHDIR,CLS,COLOR,COPY,DATE,DEL,DIR,ECHO,ENDLOCAL,ERASE,EXIT,FOR,FTYPE,GOTO,IF,MD,MKDIR,MOVE,PATH,PAUSE,POPD,PROMPT,PUSHD,RD,REN,RENAME,RMDIR,SET,SETLOCAL,SHIFT,START,TIME,TITLE,TYPE,VER,VERIFY,VOL,", "," + NameText + ",") <> 0
    End If
    Return InStr(",:,.,alias,bg,bind,break,builtin,cd,command,continue,declare,dirs,echo,enable,eval,exec,exit,export,false,fc,fg,getopts,hash,help,history,jobs,kill,let,local,logout,mapfile,popd,printf,pushd,pwd,read,readonly,return,set,shift,shopt,source,suspend,test,times,trap,true,type,typeset,ulimit,umask,unalias,unset,wait,", "," + NameText + ",") <> 0
End Function

Private Function CommandValueAbsolute(ByRef WordText As String, ByVal Language As String) As Integer
    If Language = "windows" Then
        If Left(WordText, 2) = Chr(92) + Chr(92) OrElse Left(WordText, 2) = "//" Then Return -1
        Dim As String Drive = UCase(Left(WordText, 1))
        Return Len(WordText) >= 3 AndAlso Drive >= "A" AndAlso Drive <= "Z" AndAlso Mid(WordText, 2, 1) = ":" AndAlso _
            (Mid(WordText, 3, 1) = "/" OrElse Mid(WordText, 3, 1) = Chr(92))
    End If
    Return Left(WordText, 1) = "/"
End Function

#EndIf
' end of fb_linter_command_values.bi
