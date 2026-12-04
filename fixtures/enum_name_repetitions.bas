' Project: fb-linter enum-name fixtures
' File: enum_name_repetitions.bas
' Purpose: Prove real enum groups and word boundaries without name fixtures.
' Responsibilities: Private/public, common affixes, imports and numeric controls.
' This file intentionally does NOT renumber enums or call declaration controls.
#Lang "fb"
#Include Once "enum_name_repetitions.bi"

Private Enum CycleState Explicit ' EXPECT-COMMON:CycleState; EXPECT-AFFIX:prefix=CycleState
    CycleStateCold, CycleStateWarm, CycleStateHot ' EXPECT-MEMBER:CycleStateCold; EXPECT-MEMBER:CycleStateWarm; EXPECT-MEMBER:CycleStateHot
End Enum
Const AliasControl As CycleState = CycleState.CycleStateCold

Private Enum EventShape Explicit ' EXPECT-COMMON:EventShape; EXPECT-AFFIX:suffix=Event
    MouseEvent, KeyEvent, TimerEvent
End Enum

Private Enum RequestKind Explicit ' EXPECT-COMMON:RequestKind; EXPECT-AFFIX:prefix=Fetch
    FetchStart, FetchFinish, FetchCancel
End Enum

Private Enum DirectionKind Explicit
    DirectionKindForward, Backward, Sideways ' EXPECT-MEMBER:DirectionKindForward; EXPECT-KIND:prefix:DirectionKindForward
End Enum

Private Enum TinyState Explicit ' EXPECT-SMALL-COMMON:TinyState
    TinyStateOpen, TinyStateClosed ' EXPECT-SMALL-MEMBER:TinyStateOpen; EXPECT-SMALL-MEMBER:TinyStateClosed
End Enum

Private Enum SingleState Explicit ' EXPECT-ONE-COMMON:SingleState; EXPECT-AFFIX:prefix=SingleStateReady
    SingleStateReady ' EXPECT-ONE-MEMBER:SingleStateReady; EXPECT-KIND:prefix:SingleStateReady
End Enum

Private Enum NumericState Explicit
    NumericState1, NumericState2, NumericState3
End Enum
Private Enum NumericKind Explicit
    Payload1, Payload2, Payload3
End Enum
Private Enum PlainState Explicit
    Alpha, Beta, Gamma
End Enum

Enum PublicState Explicit ' EXPECT-PUBLIC-COMMON:PublicState
    PublicStateOne, PublicStateTwo, PublicStateThree ' EXPECT-PUBLIC-MEMBER:PublicStateOne; EXPECT-PUBLIC-MEMBER:PublicStateTwo; EXPECT-PUBLIC-MEMBER:PublicStateThree
End Enum

Namespace ModeScope
    Private Enum ScopedMode ' EXPECT-COMMON:ScopedMode
        ScopedModeStart, ScopedModeContinue, ScopedModeEnd ' EXPECT-MEMBER:ScopedModeStart; EXPECT-MEMBER:ScopedModeContinue; EXPECT-MEMBER:ScopedModeEnd
    End Enum
    Const ImportedAlias As ScopedMode = ScopedModeStart
End Namespace

Type EnumContainer
Private:
    Enum NestedState Explicit ' EXPECT-COMMON:NestedState
        NestedStateOpen, NestedStateBusy, NestedStateClosed ' EXPECT-MEMBER:NestedStateOpen; EXPECT-MEMBER:NestedStateBusy; EXPECT-MEMBER:NestedStateClosed
    End Enum
    Payload As Long
End Type

Private Sub LocalDeclarationControl()
    Enum LocalState Explicit ' EXPECT-COMMON:LocalState
        LocalStateOpen, LocalStateBusy, LocalStateClosed ' EXPECT-MEMBER:LocalStateOpen; EXPECT-MEMBER:LocalStateBusy; EXPECT-MEMBER:LocalStateClosed
    End Enum
    Dim LocalValue As LocalState = LocalState.LocalStateBusy
End Sub

Extern "C"
    Enum ForeignState
        ForeignStateOpen, ForeignStateBusy, ForeignStateClosed
    End Enum
End Extern

#Macro GeneratedEnum()
    Private Enum GeneratedState Explicit
        GeneratedStateOpen, GeneratedStateBusy, GeneratedStateClosed
    End Enum
#EndMacro
GeneratedEnum()

Const OffsetControl = "𝄞": Private Enum OffsetState Explicit ' EXPECT-COMMON:OffsetState
    OffsetStateOpen, OffsetStateBusy, OffsetStateClosed ' EXPECT-MEMBER:OffsetStateOpen; EXPECT-MEMBER:OffsetStateBusy; EXPECT-MEMBER:OffsetStateClosed
End Enum
#Line 900 "not-an-enum-source.bas"
Private Enum LogicalState Explicit ' EXPECT-COMMON:LogicalState
    LogicalStateOpen, LogicalStateBusy, LogicalStateClosed ' EXPECT-MEMBER:LogicalStateOpen; EXPECT-MEMBER:LogicalStateBusy; EXPECT-MEMBER:LogicalStateClosed
End Enum
Private Enum snake_mode Explicit ' EXPECT-COMMON:snake_mode; EXPECT-AFFIX:prefix=SnakeMode
    snake_mode_open, snake_mode_busy, snake_mode_closed ' EXPECT-MEMBER:snake_mode_open; EXPECT-MEMBER:snake_mode_busy; EXPECT-MEMBER:snake_mode_closed
End Enum
Private Enum ExactState Explicit
    ExactState, LeftWay, RightWay ' EXPECT-MEMBER:ExactState; EXPECT-KIND:suffix:ExactState
End Enum
Private Enum MirrorState Explicit
    MirrorStateBothMirrorState, XValue, YValue ' EXPECT-MEMBER:MirrorStateBothMirrorState; EXPECT-KIND:prefix-and-suffix:MirrorStateBothMirrorState
End Enum
Private Enum NumberState Explicit ' EXPECT-COMMON:NumberState; EXPECT-AFFIX:suffix=Ready
    NumberState1Ready, NumberState2Ready, NumberState3Ready ' EXPECT-MEMBER:NumberState1Ready; EXPECT-MEMBER:NumberState2Ready; EXPECT-MEMBER:NumberState3Ready
End Enum
Private Enum CapitalControls Explicit
    TOKEN_FIRST, TOKEN_SECOND, TOKEN_THIRD
End Enum
Private Enum FirstSibling Explicit ' EXPECT-SMALL-COMMON:FirstSibling
    MemberOne, MemberTwo
End Enum
Private Enum SecondSibling Explicit ' EXPECT-SMALL-COMMON:SecondSibling
    MemberThree, MemberFour
End Enum
#If 0
Private Enum InactiveState
    InactiveStateOpen, InactiveStateBusy, InactiveStateClosed
End Enum
#EndIf
Const TextControl = "Enum TextState: TextStateOpen, TextStateClosed"

' end of enum_name_repetitions.bas
