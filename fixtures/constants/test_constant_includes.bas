' Project: fblint regression fixtures
' File: test_constant_includes.bas
' Purpose: Compile the included constant-expression body as a root.
' Responsibilities: Header dependency and suppression coverage.
' This file intentionally does NOT duplicate header implementations.
#lang "fb"
#include "constant_body.bi"
HeaderConstant 1
' end of test_constant_includes.bas
