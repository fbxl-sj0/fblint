' Project: fb-linter configured API policy
' File: fb_linter_deprecated_argument_policy.bi
' Purpose: Parse explicit API/formal-position deprecation contracts.
' Responsibilities: Bounded selectors, canonical settings and useful diagnostics.
' This file intentionally does NOT infer library versions or resolve caller text.
#Ifndef FB_LINTER_DEPRECATED_ARGUMENT_POLICY_BI
#Define FB_LINTER_DEPRECATED_ARGUMENT_POLICY_BI

Const DEPRECATED_ARGUMENT_MAX_ENTRIES As Integer = 128
Const DEPRECATED_ARGUMENT_MAX_CONFIG As Integer = 16384
Const DEPRECATED_ARGUMENT_MAX_ADVICE As Integer = 512

Type DeprecatedArgumentPolicy
    PathText As String
    ReasonText As String
    ReplacementText As String
    Ordinal As Integer
    NextEntry As Integer
End Type

' The position is one-based and excludes the compiler's hidden receiver.
' A selector applies to that slot of every overload with the exact qualified
' BASIC name. It does not identify a C import by an alias or a similar spelling.
Private Function DeprecatedArgumentPolicies(ByRef ValueText As String, Entries() As DeprecatedArgumentPolicy, _
    ByRef Count As Integer, ByRef FailureText As String) As Integer
    Count = 0
    If Len(ValueText) > DEPRECATED_ARGUMENT_MAX_CONFIG Then FailureText = "list exceeds 16384 characters": Return 0
    For Position As Integer = 1 To Len(ValueText)
        If Asc(ValueText, Position) < 32 Then FailureText = "list contains a control character": Return 0
    Next Position
    If Len(Trim(ValueText)) = 0 Then Return -1
    Dim As Integer First = 1
    For Position As Integer = 1 To Len(ValueText) + 1
        If Position <= Len(ValueText) AndAlso Mid(ValueText, Position, 1) <> ";" Then Continue For
        Dim As String ItemText = Trim(Mid(ValueText, First, Position - First))
        First = Position + 1
        If Len(ItemText) = 0 Then FailureText = "list contains an empty entry": Return 0
        If Count >= DEPRECATED_ARGUMENT_MAX_ENTRIES OrElse Count > UBound(Entries) Then FailureText = "list exceeds 128 entries": Return 0
        Dim As String Fields(0 To 2)
        Dim As Integer FieldCount, FieldStart = 1
        For Finish As Integer = 1 To Len(ItemText) + 1
            If Finish <= Len(ItemText) AndAlso Mid(ItemText, Finish, 1) <> "|" Then Continue For
            If FieldCount > UBound(Fields) Then FailureText = "entry requires API#position|reason|replacement": Return 0
            Fields(FieldCount) = Trim(Mid(ItemText, FieldStart, Finish - FieldStart))
            FieldCount += 1: FieldStart = Finish + 1
        Next Finish
        Dim As Integer HashPosition = InStr(Fields(0), "#")
        If HashPosition < 2 Then FailureText = "selector requires qualified API#position": Return 0
        Dim As String PathText = UCase(Trim(Left(Fields(0), HashPosition - 1)))
        Dim As String PositionText = Trim(Mid(Fields(0), HashPosition + 1))
        If DeniedApiPath(PathText) = 0 Then FailureText = "selector has an invalid qualified BASIC name": Return 0
        If Len(PositionText) = 0 Then FailureText = "argument position must be 1..1024": Return 0
        Dim As Integer Ordinal
        For DigitSlot As Integer = 1 To Len(PositionText)
            Dim As Integer DigitValue = Asc(PositionText, DigitSlot) - Asc("0")
            If DigitValue < 0 OrElse DigitValue > 9 OrElse _
               Ordinal > (FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS - DigitValue) \ 10 Then
                FailureText = "argument position must be 1..1024": Return 0
            End If
            Ordinal = Ordinal * 10 + DigitValue
        Next DigitSlot
        If Ordinal < 1 Then FailureText = "argument position must be 1..1024": Return 0
        If Len(Fields(1)) > DEPRECATED_ARGUMENT_MAX_ADVICE OrElse Len(Fields(2)) > DEPRECATED_ARGUMENT_MAX_ADVICE Then
            FailureText = "reason and replacement must each fit 512 characters": Return 0
        End If
        For Slot As Integer = 0 To Count - 1
            If Entries(Slot).PathText = PathText AndAlso Entries(Slot).Ordinal = Ordinal Then
                FailureText = "list repeats the same API/formal position": Return 0
            End If
        Next Slot
        With Entries(Count)
            .PathText = PathText: .Ordinal = Ordinal
            .ReasonText = Fields(1): .ReplacementText = Fields(2): .NextEntry = 0
        End With
        Count += 1
    Next Position
    ' Positions of one API form an immutable chain shared by its overloads.
    ' This avoids scanning the whole registry again for each selected call.
    For Slot As Integer = 0 To Count - 1
        For NextSlot As Integer = Slot + 1 To Count - 1
            If Entries(Slot).PathText = Entries(NextSlot).PathText Then
                Entries(Slot).NextEntry = NextSlot + 1: Exit For
            End If
        Next NextSlot
    Next Slot
    Return -1
End Function

Function ParseDeprecatedArguments(ByRef OptionName As String, ByRef ValueText As String) As String
    Dim As DeprecatedArgumentPolicy Entries(0 To DEPRECATED_ARGUMENT_MAX_ENTRIES - 1)
    Dim As Integer Count
    Dim As String FailureText, Result
    If DeprecatedArgumentPolicies(ValueText, Entries(), Count, FailureText) = 0 Then
        ' fblint: disable-next-line FBL012 reason: user-facing option validation follows existing API policy diagnostics
        Print "fb-linter: "; OptionName; " "; FailureText
        End 2
    End If
    For Slot As Integer = 0 To Count - 1
        If Slot > 0 Then Result += ";"
        With Entries(Slot)
            Result += .PathText + "#" + LTrim(Str(.Ordinal))
            If Len(.ReasonText) OrElse Len(.ReplacementText) Then Result += "|" + .ReasonText + "|" + .ReplacementText
        End With
    Next Slot
    Return Result
End Function

#EndIf
' end of fb_linter_deprecated_argument_policy.bi
