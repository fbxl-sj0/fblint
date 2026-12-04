' Project: fb-linter executable path policy
' File: fb_linter_executable_path_policy.bi
' Purpose: Classify already resolved executable-name character units.
' Responsibilities: Target path roots and CreateProcess command-line prefixes.
' This file intentionally does NOT parse BASIC, expand variables or inspect files.
#Ifndef FB_LINTER_EXECUTABLE_PATH_POLICY_BI
#Define FB_LINTER_EXECUTABLE_PATH_POLICY_BI

Const PROCESS_PATH_POSIX As Integer = 1
Const PROCESS_PATH_WINDOWS As Integer = 2
Const PROCESS_PATH_DOS As Integer = 3

' The filename APIs take a literal path, not shell syntax. Quoting, leading
' spaces and percent/dollar signs in a filename therefore remain characters.
' A drive-relative C:tool or current-drive-rooted \tool still depends on
' process state. Microsoft distinguishes both from a fully qualified path.
Private Function ExecutablePathSeparator(ByVal UnitValue As ULong) As Integer
    Return UnitValue = 47 OrElse UnitValue = 92 ' ASCII slash and backslash.
End Function

Private Function ExecutablePathQualified(Units() As ULong, ByVal First As Integer, _
    ByVal Count As Integer, ByVal Family As Integer) As Integer
    If First < 0 OrElse Count < 1 OrElse First > UBound(Units) OrElse _
       Count > UBound(Units) - First + 1 Then Return 0
    If Family = PROCESS_PATH_POSIX Then Return Units(First) = 47
    If Family <> PROCESS_PATH_WINDOWS AndAlso Family <> PROCESS_PATH_DOS Then Return 0
    If Family = PROCESS_PATH_WINDOWS AndAlso Count >= 2 Then
        ' UNC and DOS device namespace paths have an explicit namespace.
        ' Whether that name exists or identifies an executable is a separate
        ' runtime question, outside this resolution policy.
        If ExecutablePathSeparator(Units(First)) AndAlso _
           ExecutablePathSeparator(Units(First + 1)) Then Return -1
    End If
    If Count < 3 Then Return 0
    Dim As ULong DriveUnit = Units(First)
    Dim As Integer DriveLetter = ((DriveUnit >= 65 AndAlso DriveUnit <= 90) OrElse _
        (DriveUnit >= 97 AndAlso DriveUnit <= 122))
    Return DriveLetter AndAlso Units(First + 1) = 58 AndAlso ExecutablePathSeparator(Units(First + 2))
End Function

' With a null lpApplicationName, CreateProcess selects the executable from
' lpCommandLine. Only its module-name prefix is relevant here. This is not
' the C argv backslash/quote parser, nor a command interpreter. Unquoted
' whitespace can cause several executable probes; every such probe retains
' the same root prefix, so it cannot turn a relative prefix into a full path.
Private Function ExecutablePathCommandPrefix(Units() As ULong, ByVal Count As Integer, _
    ByRef First As Integer, ByRef Length As Integer) As Integer
    First = 0: Length = 0
    If Count < 1 OrElse UBound(Units) < Count - 1 Then Return 0
    If Units(0) = 34 Then
        First = 1
        For Position As Integer = 1 To Count - 1
            If Units(Position) = 34 Then Length = Position - First: Return Length > 0
        Next Position
        Return 0 ' An unmatched module quote does not identify an executable.
    End If
    For Position As Integer = 0 To Count - 1
        If Units(Position) = 32 OrElse Units(Position) = 9 Then Exit For
        Length += 1
    Next Position
    Return Length > 0
End Function

#EndIf
' end of fb_linter_executable_path_policy.bi
