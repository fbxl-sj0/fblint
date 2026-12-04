# Unsafe functions policy attribution

The fixed unsafe API sets and replacement rationales used by
fb_linter_unsafe_function_sets.bi are adapted from the LLVM Project's
clang-tidy UnsafeFunctionsCheck at revision
adfd81be40d889d9bf44c0bcaea61b52fc52cbd3:

https://github.com/llvm/llvm-project/blob/adfd81be40d889d9bf44c0bcaea61b52fc52cbd3/clang-tools-extra/clang-tidy/bugprone/UnsafeFunctionsCheck.cpp

The original file carries this notice:

> Part of the LLVM Project, under the Apache License v2.0 with LLVM Exceptions.
> SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

The license and exception text is preserved in
[LLVM-UNSAFE-FUNCTIONS-LICENSE.txt](LLVM-UNSAFE-FUNCTIONS-LICENSE.txt).
The FreeBASIC implementation uses compiler semantic models and has its own
configuration and source-location handling.
