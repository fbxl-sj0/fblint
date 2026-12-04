' Project: fb-linter declaration tests
' File: test_string_declarations.bas
' Purpose: Distinguish empty descriptor defaults from other initialization.
' Responsibilities: Macro declarations, selected storage and observable calls.
' This file intentionally does NOT rely on undefined or target-specific behavior.
#Lang "fb"

#Define EMPTY_VALUE ""
#Define EMPTY_LOCAL(identifier) Dim identifier As String = EMPTY_VALUE
#Define EMPTY_FIELD(identifier) identifier As String = EMPTY_VALUE

Type TextAlias As String
Type StringOwner
    EmptyField As String = "" ' EXPECT: FBL-DECL-031@EmptyField
    DefaultField As String
    NonemptyField As String = "x"
    FixedField As String * 4 = ""
    ArrayField(0 To 1) As String = {"", ""}
    EMPTY_FIELD(MacroField) ' EXPECT: FBL-DECL-031@EMPTY_FIELD
    Type Nested
        EmptyNested As TextAlias = ("") ' EXPECT: FBL-DECL-031@EmptyNested
    End Type
End Type

Dim Shared CallCount As Long
Function EmptyResult() As String
    CallCount += 1
    Return ""
End Function

Sub CheckDefaults()
    Const EmptyConstant = ""
    Dim LocalText As String = "" ' EXPECT: FBL-DECL-031@LocalText
    Dim ConstantText As TextAlias = EmptyConstant ' EXPECT: FBL-DECL-031@ConstantText
    Dim FoldedText As String = "" + "" ' EXPECT: FBL-DECL-031@FoldedText
    Static StaticText As String
    Dim As String FirstText = "", SecondText = "" ' EXPECT: FBL-DECL-031@FirstText FBL-DECL-031@SecondText
    EMPTY_LOCAL(MacroText) ' EXPECT: FBL-DECL-031@EMPTY_LOCAL
    Dim FromMacro As String = EMPTY_VALUE ' EXPECT: FBL-DECL-031@FromMacro
    Dim ContinuedText _ ' EXPECT: FBL-DECL-031@ContinuedText
        As String _
        => (EMPTY_VALUE)
    If CallCount = 0 Then Dim InlineText As String = "" ' EXPECT: FBL-DECL-031@InlineText
    #If 1
        Dim ActiveText As String = "" ' EXPECT: FBL-DECL-031@ActiveText
    #Else
        Dim InactiveText As String = ""
    #EndIf
    Dim SuppressedText As String = "" ' SUPPRESSED: FBL-DECL-031@SuppressedText; fblint: disable-line FBL-DECL-031; intentional explicit documentation.
    Dim DefaultText As String
    Dim FixedText As String * 4 = ""
    Dim ZeroText As ZString * 4 = ""
    Dim WideText As WString * 4 = ""
    Dim ArrayText(0 To 1) As String = {"", ""}
    Dim ConstText As Const String = ""
    Var InferredText = ""
    Dim ByRef ReferenceText As String = LocalText
    Dim NonemptyText As String = "x"
    Dim FromCall As String = EmptyResult()
    Dim FromQuery As String = Space(CallCount - CallCount)
    Dim OwnerValue As StringOwner
    LocalText = ""
    Print "calls="; CallCount; ":default="; Len(DefaultText); ":field="; Len(OwnerValue.EmptyField)
    Print "static="; Len(StaticText); ":array="; Len(ArrayText(0)); ":call="; Len(FromCall)
End Sub

CheckDefaults()
' end of test_string_declarations.bas
