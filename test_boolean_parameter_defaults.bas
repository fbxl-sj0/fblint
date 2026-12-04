' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_boolean_parameter_defaults.bas
'
' Purpose:
'
'     Verify that FBL-API-010 reports compiler-confirmed Boolean constants
'     used as defaults on original procedure definitions and prototypes.
'
' Responsibilities:
'
'     - cover Boolean and non-Boolean formal types
'     - verify source mapping through nested parentheses and continuations
'     - reject expressions and named constants that are not direct literals
'
' This file intentionally does NOT contain:
'
'     - external dependencies
'     - runtime output assertions

#lang "fb"

Private Type BooleanAlias As Boolean
Private Const DefaultEnabled As Boolean = True

Private Sub BooleanDefault(ByVal enabled As Boolean = False) ' EXPECT: FBL-API-010
    Print enabled
End Sub

Private Sub AliasedBooleanDefault(ByVal enabled As BooleanAlias = TRUE) ' EXPECT: FBL-API-010
    Print enabled
End Sub

Private Sub IntegerTrueDefault(ByVal mode As Integer = TRUE) ' EXPECT: FBL-API-010
    Print mode
End Sub

Private Sub LongFalseDefault(ByVal mode As Long = false) ' EXPECT: FBL-API-010
    Print mode
End Sub

' The nested grouping is intentional: this fixture checks literal recognition.
' fblint: disable-next-line FBL-STYLE-001 -- nested parentheses exercise the semantic default parser.
Private Sub ParenthesizedDefault(ByVal mode As Integer = (((True)))) ' EXPECT: FBL-API-010
    Print mode
End Sub

Private Sub CommentedDefault(ByVal mode As Integer = (/' explanation '/ False)) ' EXPECT: FBL-API-010
    Print mode
End Sub

Private Sub ContinuedDefault( _
    ByVal first As Integer, _
    ByVal mode As Integer = TRUE) ' EXPECT: FBL-API-010
    Print mode
End Sub

Private Sub TwoDefaults( _
    ByVal first As Integer = True, ByVal second As Boolean = False) ' EXPECT: FBL-API-010 x2
    Print first, second
End Sub

Private Sub IgnoreBooleanExpression(ByVal mode As Integer = (TRUE = FALSE))
    Print mode
End Sub

Private Sub IgnoreNamedBooleanConstant(ByVal mode As Boolean = DefaultEnabled)
    Print mode
End Sub

Private Sub IgnoreIntegerDefault(ByVal mode As Integer = -1)
    Print mode
End Sub

Private Sub ConcreteBodyDefault(ByVal mode As Integer = True) ' EXPECT: FBL-API-010
    Print mode
End Sub

Declare Sub BooleanDefaultPrototype(ByVal mode As Integer = True) ' EXPECT: FBL-API-010

Private Const TRUE As Integer = 1

Private Sub IgnoreShadowedTrue(ByVal mode As Integer = TRUE)
    Print mode
End Sub

' end of test_boolean_parameter_defaults.bas
