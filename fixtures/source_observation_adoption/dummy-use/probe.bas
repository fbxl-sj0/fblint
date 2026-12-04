' Project: configured dummy-use qualification
' File: probe.bas
' Purpose: Measure real local uses and native access roles.
' Responsibilities: Reads, writes, macros, scopes and excluded identities.
' This file intentionally does NOT execute the tested code.
dim shared _global_value as long
#define Observe(x) print x
sub Exercise(byval _parameter as long)
 dim _read_value as long = 1
 dim _write_only as long
 _write_only = 2
 print _read_value
 _read_value += 1
 dim _macro_value as long = 3
 Observe(_macro_value)
 dim _address_value as long
 dim address_value as long ptr = @_address_value
 static _static_value as long
 print _static_value
 dim __special__ as long
 print __special__
 print _parameter, _global_value
 scope
  dim _read_value as long = 4
  print _read_value
 end scope
 for _counter as long = 1 to 3
  print _counter
 next
end sub
' end of probe.bas
