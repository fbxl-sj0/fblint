# Thread rule attribution

The non-thread-safe function lists are adapted from LLVM clang-tidy's
MtUnsafeCheck at revision 0742599be99f45ec61edead87452dbb4dad52f71:
https://github.com/llvm/llvm-project/blob/0742599be99f45ec61edead87452dbb4dad52f71/clang-tools-extra/clang-tidy/concurrency/MtUnsafeCheck.cpp

The dispatch_once storage policy follows LLVM clang-tidy's
DispatchOnceNonstaticCheck at revision adfd81be40d889d9bf44c0bcaea61b52fc52cbd3:
https://github.com/llvm/llvm-project/blob/adfd81be40d889d9bf44c0bcaea61b52fc52cbd3/clang-tools-extra/clang-tidy/darwin/DispatchOnceNonstaticCheck.cpp

These LLVM files carry the following notice:

> Part of the LLVM Project, under the Apache License v2.0 with LLVM Exceptions.
> SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

The license and exception text is in
[LLVM-UNSAFE-FUNCTIONS-LICENSE.txt](LLVM-UNSAFE-FUNCTIONS-LICENSE.txt).
