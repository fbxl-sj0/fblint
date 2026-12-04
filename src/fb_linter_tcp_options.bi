' Project: fb-linter TCP runtime policies
' File: fb_linter_tcp_options.bi
' Purpose: Interpret compiler-valued OPEN TCP options with the runtime grammar.
' Responsibilities: Selected option strings, unsigned limits and final key values.
' This file intentionally does NOT parse source expressions or perform network I/O.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_TCP_OPTIONS_BI
#Define FB_LINTER_TCP_OPTIONS_BI

Type TcpRuntimeOptions
    HostText As String
    PortValue As ULongInt
    TimeoutValue As ULongInt
End Type

' dev_tcp_test.c uses C isspace on ASCII option bytes, not FB's default Trim.
Private Function TcpOptionsTrim(ByRef TextValue As String) As String
    Dim As Integer FirstByte = 1, LastByte = Len(TextValue)
    Do While FirstByte <= LastByte
        Dim As Integer CharacterValue = Asc(TextValue, FirstByte)
        If CharacterValue <> 32 AndAlso (CharacterValue < 9 OrElse CharacterValue > 13) Then Exit Do
        FirstByte += 1
    Loop
    Do While LastByte >= FirstByte
        Dim As Integer CharacterValue = Asc(TextValue, LastByte)
        If CharacterValue <> 32 AndAlso (CharacterValue < 9 OrElse CharacterValue > 13) Then Exit Do
        LastByte -= 1
    Loop
    Return Mid(TextValue, FirstByte, LastByte - FirstByte + 1)
End Function

Private Function TcpOptionsUnsigned(ByRef TextValue As String, ByRef ValueOut As ULongInt) As Integer
    If Len(TextValue) = 0 Then Return 0
    ValueOut = 0
    For Position As Integer = 1 To Len(TextValue)
        Dim As Integer DigitValue = Asc(TextValue, Position) - Asc("0")
        If DigitValue < 0 OrElse DigitValue > 9 Then Return 0
        ' The runtime stores timeout/backlog in an unsigned 32-bit int on
        ' supported targets. Reject overflow before multiplication.
        If ValueOut > (4294967295ULL - CULngInt(DigitValue)) \ 10 Then Return 0
        ValueOut = ValueOut * 10 + CULngInt(DigitValue)
    Next Position
    Return -1
End Function

' The runtime truncates at the first NUL, splits comma-separated key=value
' entries, ignores unknown keys and lets later duplicate keys replace earlier
' ones. Invalid known numeric options reject the entire OPEN request.
Private Function TcpOptionsForCall(ByVal CallId As LongInt, ByRef RuntimeText As String, _
    ByRef Values As TcpRuntimeOptions, ByRef WorkLeft As LongInt) As Integer
    Dim As String OptionsText
    If FileCallAsciiArgument(CallId, 0, OptionsText, WorkLeft) = 0 Then Return 0
    Dim As Integer ZeroPosition = InStr(OptionsText, Chr(0))
    If ZeroPosition > 0 Then OptionsText = Left(OptionsText, ZeroPosition - 1)
    Values.HostText = "": Values.PortValue = 0: Values.TimeoutValue = 0
    Dim As Integer Position = 1
    Do While Position <= Len(OptionsText)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As Integer EndPosition = InStr(Position, OptionsText, ",")
        If EndPosition = 0 Then EndPosition = Len(OptionsText) + 1
        Dim As String EntryText = Mid(OptionsText, Position, EndPosition - Position)
        WorkLeft -= Len(EntryText): If WorkLeft < 0 Then Return 0
        Position = EndPosition + 1
        EntryText = TcpOptionsTrim(EntryText)
        If Len(EntryText) = 0 Then Continue Do
        Dim As Integer EqualPosition = InStr(EntryText, "=")
        If EqualPosition = 0 Then Return 0
        Dim As String KeyText = Left(EntryText, EqualPosition - 1), ValueText = Mid(EntryText, EqualPosition + 1)
        KeyText = LCase(TcpOptionsTrim(KeyText)): ValueText = TcpOptionsTrim(ValueText)
        Dim As ULongInt NumericValue
        Select Case KeyText
        Case "host": Values.HostText = ValueText
        Case "port", "timeout", "backlog"
            If TcpOptionsUnsigned(ValueText, NumericValue) = 0 Then Return 0
            Select Case KeyText
            Case "port"
                If NumericValue > 65535 Then Return 0
                Values.PortValue = NumericValue
            Case "timeout": Values.TimeoutValue = NumericValue
            End Select
        End Select
    Loop
    If Values.PortValue = 0 Then Return 0
    If RuntimeText = "fb_FileOpenTcp" AndAlso Len(Values.HostText) = 0 Then Return 0
    Return -1
End Function

Private Sub TcpOptionsStage(ByVal CallId As LongInt, ByRef RuntimeText As String, ByRef Site As FormalSpanFinding, _
    Pending() As PrivateUseFinding, ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt)
    Dim As TcpRuntimeOptions Values
    If TcpOptionsForCall(CallId, RuntimeText, Values, WorkLeft) = 0 Then Exit Sub
    If RuntimeText = "fb_FileOpenTcpServer" AndAlso (Len(Values.HostText) = 0 OrElse Values.HostText = "0.0.0.0") AndAlso _
       RuleIsEnabled("FBL702", "networking") Then _
        PrivateUseAppend Pending(), PendingCount, Site, "FBL702", "Compiler-selected TCP server binds all interfaces; choose this exposure deliberately.", WorkLeft
    If RuleIsEnabled("FBL703", "networking") Then
        Select Case Values.PortValue
        Case 80, 443, 502
            PrivateUseAppend Pending(), PendingCount, Site, "FBL703", "Compiler-valued TCP option selects port " + LTrim(Str(Values.PortValue)) + "; keep this service port deliberate and configurable.", WorkLeft
        End Select
    End If
End Sub

#EndIf
' end of fb_linter_tcp_options.bi
