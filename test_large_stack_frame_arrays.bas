/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_large_stack_frame_arrays.bas

    Purpose:

        Verify FBL525 sums compiler-confirmed automatic local fixed arrays and
        explicit aggregate locals, including simple comma-separated
        declarations, with overflow-safe byte accounting.

    Responsibilities:

        * cover aggregate size immediately below and above the threshold
        * keep same-named procedures in separate namespaces independent
        * ensure routine-static arrays do not contribute to stack size
        * include fixed-size local aggregates in the frame estimate
        * check mixed type-first and name-first declarators

    This file intentionally does NOT contain:

        * nonlocal storage, compiler-generated temporaries, or target-specific
          frame-size calculations
'/

#lang "fb"

Type StackFrameBlock
    bytes(0 To 63999) As UByte
End Type

Sub CheckFrameBelowThreshold()
    Dim below01(0 To 16383) As UByte
    Dim below02(0 To 16383) As UByte
    Dim below03(0 To 16383) As UByte
    Dim below04(0 To 16383) As UByte
    Dim below05(0 To 16383) As UByte
    Dim below06(0 To 16383) As UByte
    Dim below07(0 To 16383) As UByte
    Dim below08(0 To 16383) As UByte
    Dim below09(0 To 16383) As UByte
    Dim below10(0 To 16383) As UByte
    Dim below11(0 To 16383) As UByte
    Dim below12(0 To 16383) As UByte
    Dim below13(0 To 16383) As UByte
    Dim below14(0 To 16383) As UByte
    Dim below15(0 To 16383) As UByte
    Dim below16(0 To 16383) As UByte
    Dim below17(0 To 16383) As UByte
    Dim below18(0 To 16383) As UByte
    Dim below19(0 To 16383) As UByte
    Dim below20(0 To 16383) As UByte
    Dim below21(0 To 16383) As UByte
    Dim below22(0 To 16383) As UByte
    Dim below23(0 To 16383) As UByte
    Dim below24(0 To 16383) As UByte
    Dim below25(0 To 16383) As UByte
    Dim below26(0 To 16383) As UByte
    Dim below27(0 To 16383) As UByte
    Dim below28(0 To 16383) As UByte
    Dim below29(0 To 16383) As UByte
    Dim below30(0 To 16383) As UByte
    Dim below31(0 To 16383) As UByte
    Print below01(0) + below02(0) + below03(0) + below04(0) + _
        below05(0) + below06(0) + below07(0) + below08(0) + _
        below09(0) + below10(0) + below11(0) + below12(0) + _
        below13(0) + below14(0) + below15(0) + below16(0) + _
        below17(0) + below18(0) + below19(0) + below20(0) + _
        below21(0) + below22(0) + below23(0) + below24(0) + _
        below25(0) + below26(0) + below27(0) + below28(0) + _
        below29(0) + below30(0) + below31(0)
End Sub

Sub CheckFrameAboveThreshold()
    Dim above01(0 To 16383) As UByte
    Dim above02(0 To 16383) As UByte
    Dim above03(0 To 16383) As UByte
    Dim above04(0 To 16383) As UByte
    Dim above05(0 To 16383) As UByte
    Dim above06(0 To 16383) As UByte
    Dim above07(0 To 16383) As UByte
    Dim above08(0 To 16383) As UByte
    Dim above09(0 To 16383) As UByte
    Dim above10(0 To 16383) As UByte
    Dim above11(0 To 16383) As UByte
    Dim above12(0 To 16383) As UByte
    Dim above13(0 To 16383) As UByte
    Dim above14(0 To 16383) As UByte
    Dim above15(0 To 16383) As UByte
    Dim above16(0 To 16383) As UByte
    Dim above17(0 To 16383) As UByte
    Dim above18(0 To 16383) As UByte
    Dim above19(0 To 16383) As UByte
    Dim above20(0 To 16383) As UByte
    Dim above21(0 To 16383) As UByte
    Dim above22(0 To 16383) As UByte
    Dim above23(0 To 16383) As UByte
    Dim above24(0 To 16383) As UByte
    Dim above25(0 To 16383) As UByte
    Dim above26(0 To 16383) As UByte
    Dim above27(0 To 16383) As UByte
    Dim above28(0 To 16383) As UByte
    Dim above29(0 To 16383) As UByte
    Dim above30(0 To 16383) As UByte
    Dim above31(0 To 16383) As UByte
    Dim above32(0 To 16383) As UByte ' EXPECT: FBL525
    Print above01(0) + above02(0) + above03(0) + above04(0) + _
        above05(0) + above06(0) + above07(0) + above08(0) + _
        above09(0) + above10(0) + above11(0) + above12(0) + _
        above13(0) + above14(0) + above15(0) + above16(0) + _
        above17(0) + above18(0) + above19(0) + above20(0) + _
        above21(0) + above22(0) + above23(0) + above24(0) + _
        above25(0) + above26(0) + above27(0) + above28(0) + _
        above29(0) + above30(0) + above31(0) + above32(0)
End Sub

Sub CheckAggregateFrameBelowThreshold()
    Dim block01 As StackFrameBlock
    Dim block02 As StackFrameBlock
    Dim block03 As StackFrameBlock
    Dim block04 As StackFrameBlock
    Dim block05 As StackFrameBlock
    Dim block06 As StackFrameBlock
    Dim block07 As StackFrameBlock
    Print block01.bytes(0) + block02.bytes(0) + block03.bytes(0) + _
        block04.bytes(0) + block05.bytes(0) + block06.bytes(0) + _
        block07.bytes(0)
End Sub

Sub CheckAggregateFrameAboveThreshold()
    Dim As StackFrameBlock aggregate01
    Dim As StackFrameBlock aggregate02
    Dim As StackFrameBlock aggregate03
    Dim As StackFrameBlock aggregate04
    Dim aggregate05 As StackFrameBlock
    Dim aggregate06 As StackFrameBlock
    Dim aggregate07 As StackFrameBlock
    Dim aggregate08 As StackFrameBlock
    Dim aggregate09 As StackFrameBlock ' EXPECT: FBL525
    Print aggregate01.bytes(0) + aggregate02.bytes(0) + _
        aggregate03.bytes(0) + aggregate04.bytes(0) + _
        aggregate05.bytes(0) + aggregate06.bytes(0) + _
        aggregate07.bytes(0) + aggregate08.bytes(0) + _
        aggregate09.bytes(0)
End Sub

Sub CheckAggregateMultipleDeclarations()
    Dim pair01a As StackFrameBlock, pair01b As StackFrameBlock, pair01c As StackFrameBlock
    Dim As StackFrameBlock pair02a, pair02b
    Dim pair03a As StackFrameBlock, pair03b As StackFrameBlock
    Dim pair04a As StackFrameBlock, pair04b As StackFrameBlock ' EXPECT: FBL525
    Dim As StackFrameBlock pair05a, pair05b
    Dim pair06a As StackFrameBlock, pair06b As StackFrameBlock
    Dim pair07a As StackFrameBlock, pair07b As StackFrameBlock
    Dim pair08a As StackFrameBlock, pair08b As StackFrameBlock
    Dim pair09a As StackFrameBlock, pair09b As StackFrameBlock
    Print pair01a.bytes(0) + pair01b.bytes(0) + pair01c.bytes(0) + _
        pair02a.bytes(0) + pair02b.bytes(0) + _
        pair03a.bytes(0) + pair03b.bytes(0) + _
        pair04a.bytes(0) + pair04b.bytes(0) + _
        pair05a.bytes(0) + pair05b.bytes(0) + _
        pair06a.bytes(0) + pair06b.bytes(0) + _
        pair07a.bytes(0) + pair07b.bytes(0) + _
        pair08a.bytes(0) + pair08b.bytes(0) + _
        pair09a.bytes(0) + pair09b.bytes(0)
End Sub

Namespace FirstOwner
    Sub CheckSameName()
        Dim first01(0 To 16383) As UByte
        Dim first02(0 To 16383) As UByte
        Dim first03(0 To 16383) As UByte
        Dim first04(0 To 16383) As UByte
        Dim first05(0 To 16383) As UByte
        Dim first06(0 To 16383) As UByte
        Dim first07(0 To 16383) As UByte
        Dim first08(0 To 16383) As UByte
        Dim first09(0 To 16383) As UByte
        Dim first10(0 To 16383) As UByte
        Dim first11(0 To 16383) As UByte
        Dim first12(0 To 16383) As UByte
        Dim first13(0 To 16383) As UByte
        Dim first14(0 To 16383) As UByte
        Dim first15(0 To 16383) As UByte
        Dim first16(0 To 16383) As UByte
        Print first01(0) + first02(0) + first03(0) + first04(0) + _
            first05(0) + first06(0) + first07(0) + first08(0) + _
            first09(0) + first10(0) + first11(0) + first12(0) + _
            first13(0) + first14(0) + first15(0) + first16(0)
    End Sub
End Namespace

Namespace SecondOwner
    Sub CheckSameName()
        Dim second01(0 To 16383) As UByte
        Dim second02(0 To 16383) As UByte
        Dim second03(0 To 16383) As UByte
        Dim second04(0 To 16383) As UByte
        Dim second05(0 To 16383) As UByte
        Dim second06(0 To 16383) As UByte
        Dim second07(0 To 16383) As UByte
        Dim second08(0 To 16383) As UByte
        Dim second09(0 To 16383) As UByte
        Dim second10(0 To 16383) As UByte
        Dim second11(0 To 16383) As UByte
        Dim second12(0 To 16383) As UByte
        Dim second13(0 To 16383) As UByte
        Dim second14(0 To 16383) As UByte
        Dim second15(0 To 16383) As UByte
        Dim second16(0 To 16383) As UByte
        Print second01(0) + second02(0) + second03(0) + second04(0) + _
            second05(0) + second06(0) + second07(0) + second08(0) + _
            second09(0) + second10(0) + second11(0) + second12(0) + _
            second13(0) + second14(0) + second15(0) + second16(0)
    End Sub
End Namespace

Sub CheckRoutineStaticFrame() Static
    Dim staticFrame01(0 To 20000) As UByte
    Dim staticFrame02(0 To 20000) As UByte
    Print staticFrame01(0) + staticFrame02(0)
End Sub

/' end of test_large_stack_frame_arrays.bas '/
