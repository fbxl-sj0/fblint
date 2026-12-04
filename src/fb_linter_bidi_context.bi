' Project: fb-linter Unicode context analysis
' File: fb_linter_bidi_context.bi
' Purpose: Balance directional contexts in validated compiler values or bytes.
' Responsibilities: Embedding/isolate state, context resets and bounded storage.
' This file intentionally does NOT parse source, report findings or own globals.
'
' Each state belongs to one literal or outer comment and one scanning thread.
' Hex values are already validated by the schema-20 transport reader.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_BIDI_CONTEXT_BI
#Define FB_LINTER_BIDI_CONTEXT_BI

' Keep each transient context practical on a 32-bit host. Compiler constants
' share the consumer's 16 MiB retention bound; source views permit 64 MiB.
Const BIDI_MAX_CONTEXT_BYTES As Integer = 67108864
Const BIDI_MAX_VALUE_CHARS As Integer = 16777216
Const BIDI_INITIAL_CONTEXT_BYTES As Integer = 16

Type BidiContextState
    Closers As String
    Depth As Integer
    LastIsolate As Integer
End Type

' -------------------------------------------------------------------------
' Bounded context state, shared by narrow bytes and wide compiler units
' -------------------------------------------------------------------------

Sub BidiResetContext(ByRef State As BidiContextState)
    State.Depth = 0
    State.LastIsolate = 0
End Sub

Function BidiAdvanceContext(ByRef State As BidiContextState, ByVal CodePoint As ULong) As Integer
    Dim As Integer NewCapacity
    Dim As Integer CloserKind
    If State.Depth < 0 OrElse State.Depth > Len(State.Closers) OrElse _
       State.LastIsolate < 0 OrElse State.LastIsolate > State.Depth OrElse _
       Len(State.Closers) > BIDI_MAX_CONTEXT_BYTES Then Return 0
    Select Case CodePoint
    Case &H202A, &H202B, &H202D, &H202E
        CloserKind = 1                         ' PDF closes an embedding/override.
    Case &H2066 To &H2068
        CloserKind = 2                         ' PDI closes an isolate.
    Case &H202C
        If State.Depth > 0 AndAlso Asc(State.Closers, State.Depth) = 1 Then State.Depth -= 1
    Case &H2069
        If State.LastIsolate > 0 Then
            ' PDI also discards embeddings opened inside its isolate. PDF
            ' must not close an isolate, and extra closing controls do nothing.
            State.Depth = State.LastIsolate - 1
            State.LastIsolate = 0
            For Position As Integer = State.Depth To 1 Step -1
                If Asc(State.Closers, Position) = 2 Then
                    State.LastIsolate = Position
                    Exit For
                End If
            Next Position
        End If
    Case 9, 10, 11, 13, &H1C To &H1F, &H2029
        ' Match the upstream paragraph/segment reset policy. NUL is not
        ' termination here: a decoded literal can contain bytes after NUL.
        BidiResetContext State
    End Select
    If CloserKind = 0 Then Return -1
    If State.Depth >= BIDI_MAX_CONTEXT_BYTES Then Return 0
    If State.Depth >= Len(State.Closers) Then
        NewCapacity = Len(State.Closers) * 2
        If NewCapacity = 0 Then NewCapacity = BIDI_INITIAL_CONTEXT_BYTES
        If NewCapacity > BIDI_MAX_CONTEXT_BYTES Then NewCapacity = BIDI_MAX_CONTEXT_BYTES
        State.Closers += String(NewCapacity - Len(State.Closers), Chr(0))
    End If
    State.Depth += 1
    Mid(State.Closers, State.Depth, 1) = Chr(CloserKind)
    If CloserKind = 2 Then State.LastIsolate = State.Depth
    Return -1
End Function

Function BidiUtf8ControlAt(ByRef ByteText As String, ByVal Position As Integer) As ULong
    Dim As Integer FirstByte, SecondByte, ThirdByte
    If Position < 1 OrElse Position > Len(ByteText) Then Return 0
    FirstByte = Asc(ByteText, Position)
    If FirstByte < 128 Then Return CULng(FirstByte)
    If FirstByte <> &HE2 OrElse Position > Len(ByteText) - 2 Then Return 0
    SecondByte = Asc(ByteText, Position + 1)
    ThirdByte = Asc(ByteText, Position + 2)
    If SecondByte = &H80 AndAlso ThirdByte >= &HA9 AndAlso ThirdByte <= &HAE Then
        Return &H2029 + CULng(ThirdByte - &HA9)
    End If
    If SecondByte = &H81 AndAlso ThirdByte >= &HA6 AndAlso ThirdByte <= &HA9 Then
        Return &H2066 + CULng(ThirdByte - &HA6)
    End If
    ' Other characters cannot change these contexts. Invalid UTF-8 is skipped
    ' byte by byte, just as upstream does, without claiming source validation.
    Return 0
End Function

Function BidiDecodedLiteral(ByRef ValueKind As String, ByRef HexText As String, ByRef Valid As Integer) As Integer
    Dim As BidiContextState State
    Dim As String ByteText
    Dim As ULong CodePoint
    Valid = 0
    If Len(HexText) > BIDI_MAX_VALUE_CHARS Then Return 0
    Select Case ValueKind
    Case "bytes"
        If (Len(HexText) Mod 2) <> 0 Then Return 0
        ByteText = Space(Len(HexText) \ 2)
        For Position As Integer = 1 To Len(ByteText)
            Mid(ByteText, Position, 1) = Chr(CUInt(ValULng("&H" + Mid(HexText, Position * 2 - 1, 2))))
        Next Position
        For Position As Integer = 1 To Len(ByteText)
            If BidiAdvanceContext(State, BidiUtf8ControlAt(ByteText, Position)) = 0 Then Return 0
        Next Position
    Case "wide-units"
        If (Len(HexText) Mod 8) <> 0 Then Return 0
        For Position As Integer = 1 To Len(HexText) Step 8
            CodePoint = CULng(ValULng("&H" + Mid(HexText, Position, 8)))
            If BidiAdvanceContext(State, CodePoint) = 0 Then Return 0
        Next Position
        ' All relevant controls are BMP values. Host UTF-16 surrogate pairs
        ' and target UTF-32 supplementary values cannot change this result.
    Case Else
        Return 0
    End Select
    Valid = -1
    Return (State.Depth > 0)
End Function

#EndIf
' end of fb_linter_bidi_context.bi
