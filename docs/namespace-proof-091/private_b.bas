' Project: fb-linter namespace audit probe
' File: private_b.bas
' Purpose: Compile the private anonymous-header declaration in another module.
' Responsibilities: A second translation unit for per-module initialization.
' This file intentionally does NOT merge private storage across modules.
#lang "fb"
#include once "private_header.bi"
' end of private_b.bas
