' Project: fb-linter Boolean API regression fixtures
' File: boolean_api_probe.bi
' Purpose: Exercise independently owned declarations and Boolean defaults.
' Responsibilities: Header-only, unnamed, alias and external signatures.
' This file intentionally does NOT supply external implementations.
#pragma once

Type ChoiceFlag As Boolean
Declare Sub HeaderOnly(ByVal flag As ChoiceFlag = False) ' BOOLEAN:FBL-API-009:flag:1 BOOLEAN:FBL-API-010:flag:1
Declare Sub UnnamedOnly(ByVal As Boolean = True) ' BOOLEAN:FBL-API-009:ByVal:1 BOOLEAN:FBL-API-010:ByVal:1
Extern "c"
    Declare Sub ForeignFlag Alias "foreign_flag" (ByVal enabled As Boolean) ' BOOLEAN:FBL-API-009:enabled:1
    Declare Sub ForeignInteger Alias "foreign_integer" (ByVal enabled As Long = True) ' BOOLEAN:FBL-API-010:enabled:1
    Declare Sub ForeignVariadic Alias "foreign_variadic" (ByVal count As Long, ...)
End Extern

' end of boolean_api_probe.bi
