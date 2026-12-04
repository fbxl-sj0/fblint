' Project: fb-linter naming policy fixtures
' File: name_repetitions.bas
' Purpose: Review actual public namespace members without substring guessing.
' Responsibilities: Independent positive sites and deliberate scope controls.
' This file intentionally does NOT call prototypes or rename public interfaces.
#Lang "fb"
#Include Once "name_repetitions.bi"

Namespace Widget
    Declare Sub WidgetOpen() ' EXPECT-REPETITION:WidgetOpen
    Declare Sub CloseWidget() ' EXPECT-REPETITION:CloseWidget
    Declare Sub Widget2() ' EXPECT-REPETITION:Widget2
    Declare Sub Widgetlowercase()
    Declare Sub IntoWidget() ' EXPECT-WITHOUT-PREFIX:IntoWidget
    Declare Sub as_widget() ' EXPECT-WITHOUT-PREFIX:as_widget
    Declare Sub ToWidget() ' EXPECT-WITHOUT-PREFIX:ToWidget
    Declare Sub TryFromWidget() ' EXPECT-WITHOUT-PREFIX:TryFromWidget
    Declare Sub FromWidget() ' EXPECT-WITHOUT-PREFIX:FromWidget
    Private Sub WidgetHidden()
    End Sub
    Declare Sub WidgetImported Alias "widget_imported"()
    Extern "C"
        Declare Sub WidgetForeign()
    End Extern
    Const WidgetLimit As Long = 3 ' EXPECT-REPETITION:WidgetLimit
    Dim Shared WidgetCounter As Long ' EXPECT-REPETITION:WidgetCounter
    Dim Shared WidgetSlots(0 To 1) As Long ' EXPECT-REPETITION:WidgetSlots
    Type WidgetRecord ' EXPECT-REPETITION:WidgetRecord
        WidgetField As Long
        Declare Sub WidgetMethod()
    End Type
    Sub WidgetRecord.WidgetMethod()
        Dim WidgetLocal As Long
    End Sub
    Type WidgetAlias As Long ' EXPECT-REPETITION:WidgetAlias
    Union WidgetUnion ' EXPECT-REPETITION:WidgetUnion
        UnionValue As Long
    End Union
    Enum WidgetState Explicit ' EXPECT-REPETITION:WidgetState
        WidgetIdle, WidgetBusy, WidgetDone
    End Enum
    Namespace WidgetHelpers ' EXPECT-REPETITION:WidgetHelpers
        Const WidgetNested As Long = 1
    End Namespace
    #Define GeneratedName WidgetGenerated
    Declare Sub GeneratedName()
    Declare Sub WidgetMuted() ' EXPECT-REPETITION-SUPPRESSED:WidgetMuted; fblint: disable-line FBL-NAME-010
    Const OffsetControl = "𝄞": Declare Sub WidgetColon() ' EXPECT-REPETITION:WidgetColon
    Const TextControl = "Widget::WidgetGhost"
End Namespace

Namespace widget
    Declare Sub WidgetReopened() ' EXPECT-REPETITION:WidgetReopened
#Line 700 "fake-naming.bas"
    Declare Sub WidgetLogical() ' EXPECT-REPETITION:WidgetLogical
End Namespace
Namespace Mail
    Declare Sub Mailbox()
    Declare Sub MailBag() ' EXPECT-REPETITION:MailBag
End Namespace
Namespace ExactOwner
    Namespace ExactOwner ' EXPECT-EXACT:ExactOwner
        Const ValueControl As Long = 1
    End Namespace
End Namespace
#If 0
Namespace Ghost
    Declare Sub GhostUnused()
End Namespace
#EndIf

' end of name_repetitions.bas
