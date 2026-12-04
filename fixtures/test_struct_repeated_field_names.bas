' Project: fb-linter regression fixtures
' ---------------------------------------
'
' File: test_struct_repeated_field_names.bas
'
' Purpose:
'
'     Verify the opt-in compiler-backed repeated UDT field-name warning.
'
' Responsibilities:
'
'     - report a repeated type name and common field-name prefix or suffix
'     - keep unrelated, all-Boolean, and undersized types quiet
'
' This file intentionally does NOT contain:
'
'     - automatic field renaming
'     - a claim that repeated words are always incorrect

#lang "fb"

Type Profile ' EXPECT: FBL-DECL-026
    display_name As String
    display_color As UInteger
    display_font As Integer
End Type

Type Session ' EXPECT: FBL-DECL-026
    user_state As Integer
    network_state As Integer
    cache_state As Integer
End Type

Type Alarm
    alarm_code As Integer ' EXPECT: FBL-DECL-026
    status_alarm As Integer ' EXPECT: FBL-DECL-026
    alarm As Integer ' EXPECT: FBL-DECL-026
End Type

Type NetworkConnection
    network_connection_id As Integer ' EXPECT: FBL-DECL-026
    status_network_connection As Integer ' EXPECT: FBL-DECL-026
    network_connection As Integer ' EXPECT: FBL-DECL-026
End Type

Type SwitchState
    is_enabled As Boolean
    is_available As Boolean
    is_open As Boolean
End Type

Type Pair
    left_count As Integer
    right_count As Integer
End Type

Type UnrelatedFields
    serial_number As Integer
    base_temperature As Single
    connection_state As Integer
End Type

Type ArrayField ' EXPECT: FBL-DECL-026
    display_name As String
    display_values(0 To 2) As Integer
    display_font As Integer
End Type

' end of test_struct_repeated_field_names.bas
