' Project: fb-linter Unicode normalization
' File: fb_linter_unicode_nfc.bi
' Purpose: Normalize bounded Unicode scalar arrays to NFC without host services.
' Responsibilities: Canonical decomposition, stable ordering and blocked composition.
' This file intentionally does NOT decode encodings, fold compatibility or change source.
#Ifndef FB_LINTER_UNICODE_NFC_BI
#Define FB_LINTER_UNICODE_NFC_BI
#Include Once "fb_linter_unicode_nfc_tables.bi"

' One synchronous call owns all scratch arrays. Immutable generated tables may
' be shared by workers; no locale, OS normalization API or lazy state is used.
Const UNICODE_NFC_SCALAR_LIMIT As Integer = 1048576
Const UNICODE_NFC_EXPANSION As Integer = 4 ' Maximum recursive UCD17 canonical mapping.

Private Function UnicodeNfcClass(ByVal Scalar As ULong) As Integer
    Dim As Integer First = 0, Last = UBound(UnicodeNfcCombiningClasses, 1)
    Do While First <= Last
        Dim As Integer Middle = First + ((Last - First) \ 2)
        If Scalar < UnicodeNfcCombiningClasses(Middle, 0) Then
            Last = Middle - 1
        ElseIf Scalar > UnicodeNfcCombiningClasses(Middle, 1) Then
            First = Middle + 1
        Else
            Return CInt(UnicodeNfcCombiningClasses(Middle, 2))
        End If
    Loop
    Return 0
End Function

Private Function UnicodeNfcDecomposition(ByVal Scalar As ULong) As Integer
    Dim As Integer First = 0, Last = UBound(UnicodeNfcDecompositions, 1)
    Do While First <= Last
        Dim As Integer Middle = First + ((Last - First) \ 2)
        If Scalar < UnicodeNfcDecompositions(Middle, 0) Then
            Last = Middle - 1
        ElseIf Scalar > UnicodeNfcDecompositions(Middle, 0) Then
            First = Middle + 1
        Else
            Return Middle
        End If
    Loop
    Return -1
End Function

Private Function UnicodeNfcCompose(ByVal Starter As ULong, ByVal Scalar As ULong) As ULong
    ' UAX15 algorithmic Hangul constants: SBase AC00, LBase1100, VBase1161,
    ' TBase11A7;19 leading,21 vowel and28 trailing forms (588 per leading).
    If Starter >= &H1100UL AndAlso Starter < &H1113UL AndAlso Scalar >= &H1161UL AndAlso Scalar < &H1176UL Then
        Return &HAC00UL + ((Starter - &H1100UL) * 21 + Scalar - &H1161UL) * 28
    End If
    If Starter >= &HAC00UL AndAlso Starter < &HD7A4UL AndAlso ((Starter - &HAC00UL) Mod 28) = 0 AndAlso _
       Scalar > &H11A7UL AndAlso Scalar < &H11C3UL Then Return Starter + Scalar - &H11A7UL
    Dim As Integer First = 0, Last = UBound(UnicodeNfcCompositions, 1)
    Do While First <= Last
        Dim As Integer Middle = First + ((Last - First) \ 2)
        Dim As ULong LeftValue = UnicodeNfcCompositions(Middle, 0), RightValue = UnicodeNfcCompositions(Middle, 1)
        If Starter < LeftValue OrElse (Starter = LeftValue AndAlso Scalar < RightValue) Then
            Last = Middle - 1
        ElseIf Starter > LeftValue OrElse (Starter = LeftValue AndAlso Scalar > RightValue) Then
            First = Middle + 1
        Else
            Return UnicodeNfcCompositions(Middle, 2)
        End If
    Loop
    Return 0 ' U+0000 is never a canonical composition result.
End Function

' A zero return is failure, not evidence of NFC. The caller owns an overall
' work budget and publishes no partial findings if allocation/input/work fails.
Function UnicodeNfcNormalize(InputScalars() As ULong, ByVal InputCount As Integer, _
    OutputScalars() As ULong, ByRef OutputCount As Integer, ByRef WorkLeft As LongInt) As Integer
    OutputCount = 0
    If InputCount < 0 OrElse InputCount > UNICODE_NFC_SCALAR_LIMIT OrElse LBound(InputScalars) <> 0 OrElse _
       UBound(InputScalars) < InputCount - 1 OrElse WorkLeft < InputCount Then Return 0
    Dim As Integer Capacity = InputCount * UNICODE_NFC_EXPANSION + 1
    ReDim OutputScalars(0 To Capacity - 1)
    If UBound(OutputScalars) <> Capacity - 1 Then Return 0
    For Slot As Integer = 0 To InputCount - 1
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As ULong Scalar = InputScalars(Slot), Parts(0 To 3)
        If Scalar > &H10FFFFUL OrElse (Scalar >= &HD800UL AndAlso Scalar <= &HDFFFUL) Then Return 0
        Dim As Integer PartCount = 1
        Parts(0) = Scalar
        If Scalar >= &HAC00UL AndAlso Scalar < &HD7A4UL Then
            Dim As ULong SyllableIndex = Scalar - &HAC00UL
            Parts(0) = &H1100UL + SyllableIndex \ 588
            Parts(1) = &H1161UL + (SyllableIndex Mod 588) \ 28
            PartCount = 2
            If (SyllableIndex Mod 28) <> 0 Then Parts(2) = &H11A7UL + SyllableIndex Mod 28: PartCount = 3
        Else
            Dim As Integer RowIndex = UnicodeNfcDecomposition(Scalar)
            If RowIndex >= 0 Then
                PartCount = CInt(UnicodeNfcDecompositions(RowIndex, 1))
                If PartCount < 1 OrElse PartCount > UNICODE_NFC_EXPANSION Then Return 0
                For Part As Integer = 0 To PartCount - 1
                    Parts(Part) = UnicodeNfcDecompositions(RowIndex, Part + 2)
                Next Part
            End If
        End If
        For Part As Integer = 0 To PartCount - 1
            WorkLeft -= 1: If WorkLeft < 0 OrElse OutputCount >= Capacity Then Return 0
            OutputScalars(OutputCount) = Parts(Part): OutputCount += 1
        Next Part
    Next Slot

    ' Stable insertion ordering stops at starters and never swaps equal CCCs.
    ' Pathological descending combining runs are bounded by WorkLeft rather
    ' than silently truncated. Ordinary literal tokens have at most1024 units.
    For Slot As Integer = 1 To OutputCount - 1
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As ULong Scalar = OutputScalars(Slot)
        Dim As Integer Rank = UnicodeNfcClass(Scalar), Position = Slot
        If Rank = 0 Then Continue For
        Do While Position > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Dim As Integer PreviousRank = UnicodeNfcClass(OutputScalars(Position - 1))
            If PreviousRank = 0 OrElse PreviousRank <= Rank Then Exit Do
            OutputScalars(Position) = OutputScalars(Position - 1): Position -= 1
        Loop
        OutputScalars(Position) = Scalar
    Next Slot

    Dim As Integer Written, StarterPosition = -1, PreviousClass
    For Slot As Integer = 0 To OutputCount - 1
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As ULong Scalar = OutputScalars(Slot), Composed
        Dim As Integer Rank = UnicodeNfcClass(Scalar)
        If StarterPosition >= 0 AndAlso (PreviousClass = 0 OrElse PreviousClass < Rank) Then
            Composed = UnicodeNfcCompose(OutputScalars(StarterPosition), Scalar)
        End If
        If Composed Then
            OutputScalars(StarterPosition) = Composed
            ' A consumed mark does not block the next mark. PreviousClass is
            ' the last surviving nonstarter, not the last input's CCC.
        Else
            OutputScalars(Written) = Scalar
            If Rank = 0 Then StarterPosition = Written
            PreviousClass = Rank: Written += 1
        End If
    Next Slot
    OutputCount = Written
    Return -1
End Function

#EndIf
' end of fb_linter_unicode_nfc.bi
