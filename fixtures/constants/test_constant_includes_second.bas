' Project: fblint regression fixtures
' File: test_constant_includes_second.bas
' Purpose: Compile the same header through another independent root.
' Responsibilities: Multi-root finding identity and cache reset coverage.
' This file intentionally does NOT duplicate the header body.
#lang "fb"
#include "constant_body.bi"
HeaderConstant 2
' end of test_constant_includes_second.bas
