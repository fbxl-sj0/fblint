' Project: fb-linter regression tests
' File: test_enum_inputs_reader.bas
' Purpose: Exercise enum metadata through the production native reader.
' Responsibilities: Complete member indexing and malformed-group rejection.
' This file intentionally does NOT adapt rules or execute sample declarations.

Dim As String EnumModelPath = Command(1), EnumInputMode = Command(2)
Dim As String EnumInputTypes()
Dim As LongInt EnumInputIds(), EnumGroupCount, EnumMemberCount
Dim As LongInt EnumExpectedGroups = 10, EnumExpectedMembers = 27
Dim As EnumDeclarationInput EnumGroups()
Dim As EnumElementInput EnumMembers()
InitializeOptions
If FblintValidateSchema27Metadata(EnumModelPath, EnumInputTypes(), EnumInputIds()) = 0 Then
    If EnumInputMode = "reject-model" Then Print "Enum input reject-model passed": End 0
    Print "Enum input model rejected: "; Schema27Failure: End 2
End If
If EnumInputMode = "reject-model" Then Print "Enum input malformed model accepted": End 1
If EnumInputMode = "older-producer" Then EnumExpectedGroups = 0: EnumExpectedMembers = 0
If IndexEnumDeclarations(EnumGroups(), EnumGroupCount, EnumMembers(), EnumMemberCount) = 0 Then End 2
If EnumGroupCount <> EnumExpectedGroups OrElse EnumMemberCount <> EnumExpectedMembers Then
    Print "Enum input unexpected counts: "; EnumGroupCount; ", "; EnumMemberCount: End 1
End If
Print "Enum input "; EnumInputMode; " passed; groups="; EnumGroupCount; " members="; EnumMemberCount
End 0

' end of test_enum_inputs_reader.bas
