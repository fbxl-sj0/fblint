' Project: fb-linter naming policy fixtures
' File: name_repetitions.bi
' Purpose: Keep included namespace declarations independent of the root file.
' Responsibilities: Public item names, allowed conversion prefixes and casing.
' This file intentionally does NOT implement or call imported procedures.
#Pragma Once

Namespace Frame
    Declare Sub FrameBegin() ' EXPECT-REPETITION:FrameBegin
    Declare Sub FinishFrame() ' EXPECT-REPETITION:FinishFrame
    Declare Sub FromFrame() ' EXPECT-WITHOUT-PREFIX:FromFrame
    Declare Sub try_into_frame() ' EXPECT-WITHOUT-PREFIX:try_into_frame
    Declare Sub FrameMuted() ' EXPECT-REPETITION-SUPPRESSED:FrameMuted; fblint: disable-line FBL-NAME-010
End Namespace

' end of name_repetitions.bi
