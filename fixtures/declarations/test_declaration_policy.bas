' Project: fb-linter declaration-policy tests
' File: test_declaration_policy.bas
' Purpose: Distinguish redundant declarations from necessary type contracts.
' Responsibilities: Exact findings, quiet controls and observable defaults.
' This file intentionally does NOT execute unsafe or undefined behavior.
#Lang "fb"
#Include Once "test_declaration_policy.bi"

Extern RepeatValue As Long ' EXPECT: FBL-DECL-030@RepeatValue
Dim Shared RepeatValue As Long
Extern FirstNumber As Long, SecondNumber As Long
Extern FirstNumber As Long, SecondNumber As Long ' EXPECT: FBL-DECL-030@FirstNumber FBL-DECL-030@SecondNumber
Dim Shared As Long FirstNumber, SecondNumber

Type Holder
    Public:
    Alpha As Long
    Public: ' EXPECT: FBL-DECL-029@Public
    EmptyField As String = "" ' EXPECT: FBL-DECL-031@EmptyField
    Private:
    Beta As Long
    Private: ' EXPECT: FBL-DECL-029@Private
    Gamma As Long
    Public:
    Type Nested
        Public:
        NestedValue As Long
        Public: ' EXPECT: FBL-DECL-029@Public
    End Type
    Public: ' EXPECT: FBL-DECL-029@Public
    Union
        UnionOne As Long
        UnionTwo As Long
    End Union
    Public: ' EXPECT: FBL-DECL-029@Public
    Delta As Long
End Type

' Accepted visibility events include active branches and macro sections.
#If 1
Type ConditionalHolder
    Public:
    ActiveValue As Long
    Public: ' EXPECT: FBL-DECL-029@Public
End Type
#Else
Type InactiveHolder
    Public:
    Public:
End Type
#EndIf

#Define PUBLIC_SECTION Public:
Type MacroHolder
    Public:
    BeforeMacro As Long
    PUBLIC_SECTION ' EXPECT: FBL-DECL-029@PUBLIC_SECTION
    Public: ' EXPECT: FBL-DECL-029@Public
    AfterMacro As Long
    Public: ' EXPECT: FBL-DECL-029@Public
End Type

Private Dim Shared HiddenText As String
Public Dim Shared VisibleText As String

Sub Defaults(ByVal ParameterText As String = "")
    Const EmptyConstant = ""
    Dim EmptyText As TextAlias = "" ' EXPECT: FBL-DECL-031@EmptyText
    Dim As String LeftText = "", RightText = ("") ' EXPECT: FBL-DECL-031@LeftText FBL-DECL-031@RightText
    Dim SplitText _ ' EXPECT: FBL-DECL-031@SplitText
        As String _
        = ""
    Static StaticText As String
    Dim FromConstant As String = EmptyConstant ' EXPECT: FBL-DECL-031@FromConstant
    Dim FoldedText As String = "" + "" ' EXPECT: FBL-DECL-031@FoldedText
    Dim DefaultText As String
    Dim FixedText As String * 4 = ""
    Dim BufferText As ZString * 4 = ""
    Dim WideText As WString * 4 = ""
    Dim ArrayText(0 To 1) As String = {"", ""}
    Dim ConstantText As Const String = ""
    Var InferredText = ""
    Dim ByRef ReferenceText As String = EmptyText
    Dim NonemptyText As String = "VAR BYREF"
    Dim As String LiteralText = " VAR BYREF ", AfterLiteral = "" ' EXPECT: FBL-DECL-031@AfterLiteral
    If RepeatValue = 0 Then Dim InlineText As String = "" ' EXPECT: FBL-DECL-031@InlineText
    Dim SuppressedText As String = "" ' SUPPRESSED: FBL-DECL-031@SuppressedText; fblint: disable-line FBL-DECL-031; intentional explicit documentation.
    EmptyText = ""
    Dim LocalHolder As Holder
    Dim HeaderValue As HeaderHolder
    Print "default="; Len(DefaultText); ":empty="; Len(EmptyText); ":alias="; Len(LeftText)
    Print "field="; Len(LocalHolder.EmptyField); ":header="; Len(HeaderValue.HeaderText)
    Print "fixed="; Len(FixedText); ":constant="; Len(ConstantText); ":inferred="; Len(InferredText)
End Sub

Defaults()
If (RepeatValue = 0) <> (RepeatValue = 1) Then Print "grouped=true"
If RepeatValue = 0 = 1 Then Print "chained=true" ' CHAIN: FBL-BOOL-013@If
' end of test_declaration_policy.bas
