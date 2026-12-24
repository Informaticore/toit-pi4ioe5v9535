import expect show *
import serial

import ..src.constants
import ..src.pi4ioex

class FakeExpander extends serial.Registers implements serial.Device:
  values/ByteArray ::= ByteArray 0x50

  registers -> serial.Registers: return this
  read amount/int -> ByteArray: throw "UNIMPLEMENTED"
  write bytes/ByteArray -> none: throw "UNIMPLEMENTED"

  read-bytes register/int count/int -> ByteArray:
    return values[register..register + count].copy

  write-bytes register/int data/ByteArray -> none:
    values.replace register data

main:
  16.repeat: test-pin it
  test-change-direction
  test-pull-up-down

test-pin pin/int:
  port := pin / 8
  mask := 1 << (pin % 8)

  chip := FakeExpander
  expander := PI4IOEX chip

  chip.values[Register.INPUT-PORT-0 + port] = mask
  16.repeat: expect-equals (it == pin ? 1 : 0) (expander.read-pin it)

  // Each function must only change the bit of the pin.
  expander.enable-polarity-inversion pin true
  expect-equals mask chip.values[Register.POLARITY-INVERSION-PORT-0 + port]
  expander.enable-polarity-inversion pin false
  expect-equals 0 chip.values[Register.POLARITY-INVERSION-PORT-0 + port]

  expander.enable-pull-up-down pin true
  expect-equals mask chip.values[Register.PULL-UP-DOWN-ENABLE-REGISTER-0 + port]
  expander.pull-up-down pin PullUpDown.PULL-UP
  expect-equals mask chip.values[Register.PULL-UP-DOWN-SELECTION-REGISTER-0 + port]
  expander.pull-up-down pin PullUpDown.PULL-DOWN
  expect-equals 0 chip.values[Register.PULL-UP-DOWN-SELECTION-REGISTER-0 + port]
  expander.enable-pull-up-down pin false
  expect-equals 0 chip.values[Register.PULL-UP-DOWN-ENABLE-REGISTER-0 + port]

test-change-direction:
  chip := FakeExpander
  pin := (PI4IOEX chip).get-pin 3
  pin.direction Direction.OUT
  pin.on
  expect-equals 0b1000 chip.values[Register.OUTPUT-PORT-0]

test-pull-up-down:
  chip := FakeExpander
  expander := PI4IOEX chip
  enabled := : chip.values[Register.PULL-UP-DOWN-ENABLE-REGISTER-0]
  selection := : chip.values[Register.PULL-UP-DOWN-SELECTION-REGISTER-0]

  // By default, input pins are floating.
  pin := expander.get-pin 0
  expect-equals 0 enabled.call
  pin.pull-up-down PullUpDown.PULL-UP
  expect-equals 1 enabled.call
  expect-equals 1 selection.call
  pin.pull-up-down PullUpDown.PULL-DOWN
  expect-equals 1 enabled.call
  expect-equals 0 selection.call
  pin.pull-up-down PullUpDown.DISABLED
  expect-equals 0 enabled.call

  expander.get-pin 1 Direction.IN PullUpDown.PULL-DOWN
  expect-equals 0b10 enabled.call
