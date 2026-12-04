' Project: fb-linter engineering measurements
' File: fb_linter_check_profile.bi
' Purpose: Retain bounded timings for individually dispatched context passes.
' Responsibilities: Main-thread timing totals and stable JSONL/text reporting.
' This file intentionally does NOT select checks, execute workers or cache facts.
'
' A pass can publish several diagnostic IDs. Its elapsed time includes helper
' indexes built on demand, so these records measure execution cost rather than
' assigning shared setup time to an arbitrary diagnostic. Replayed passes have
' no execution record. The existing cache counters describe their reuse.
#Ifndef FB_LINTER_CHECK_PROFILE_BI
#Define FB_LINTER_CHECK_PROFILE_BI

Declare Sub EmitPrimaryLine(ByRef LineText As String)
Declare Function IntegerText(ByVal Value As LongInt) As String
Declare Function JsonEscape(ByRef TextIn As String) As String

' There are currently 251 context dispatches. Keep telemetry storage bounded
' independently of input size; exceeding this limit is reported explicitly.
Const CHECK_PROFILE_CAPACITY As Integer = 512
Type FblintCheckProfileEntry
    PassName As String
    Calls As LongInt
    Seconds As Double
End Type

' Only the scanning thread records and publishes this command's measurements.
' Compiler and source workers never access these entries.
Dim Shared CheckProfiles(0 To CHECK_PROFILE_CAPACITY - 1) As FblintCheckProfileEntry
Dim Shared As Integer CheckProfileCount
Dim Shared As Integer CheckProfileOverflowReported

Sub FblintRecordCheckProfile(ByRef PassName As String, ByVal Seconds As Double)
    If Options.CheckProfile = 0 Then Exit Sub
    Dim As Integer Slot
    For Slot = 0 To CheckProfileCount - 1
        If CheckProfiles(Slot).PassName = PassName Then Exit For
    Next Slot
    If Slot = CheckProfileCount Then
        If CheckProfileCount >= CHECK_PROFILE_CAPACITY Then
            If CheckProfileOverflowReported = 0 Then
                RecordAnalysisFailure "fb-linter: context check profile capacity exceeded"
                CheckProfileOverflowReported = -1
            End If
            Exit Sub
        End If
        CheckProfiles(Slot).PassName = PassName
        CheckProfileCount += 1
    End If
    CheckProfiles(Slot).Calls += 1
    CheckProfiles(Slot).Seconds += Seconds
End Sub

Sub FblintPrintCheckProfile()
    If Options.CheckProfile = 0 Then Exit Sub
    Dim As String Quote = Chr(34), LineText
    For Slot As Integer = 0 To CheckProfileCount - 1
        With CheckProfiles(Slot)
            If Options.OutputFormat = OUTPUT_FORMAT_JSONL Then
                LineText = "{" + Quote + "type" + Quote + ":" + Quote + _
                    "check-profile" + Quote + "," + Quote + "pass" + Quote + _
                    ":" + Quote + JsonEscape(.PassName) + Quote + "," + _
                    Quote + "calls" + Quote + ":" + IntegerText(.Calls) + _
                    "," + Quote + "milliseconds" + Quote + ":" + _
                    IntegerText(CLngInt(.Seconds * 1000.0)) + "}"
            Else
                LineText = "fb-linter check profile: " + .PassName + _
                    " calls=" + IntegerText(.Calls) + " milliseconds=" + _
                    IntegerText(CLngInt(.Seconds * 1000.0))
            End If
            EmitPrimaryLine LineText
        End With
    Next Slot
End Sub

#Endif
' end of fb_linter_check_profile.bi
