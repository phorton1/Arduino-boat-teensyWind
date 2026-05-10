use strict;
use warnings;

my $content = <<'END';
# teensyWind

**Home**

repos: **[phorton1](https://github.com/phorton1)** --
**[teensyBoat Firmware](https://github.com/phorton1/Arduino-boat-teensyBoat/blob/master/docs/readme.md)** --
**[teensyBoat App](https://github.com/phorton1/base-apps-teensyBoat/blob/master/docs/readme.md)** --
**[Boat Library](https://github.com/phorton1/Arduino-libraries-Boat/blob/master/docs/readme.md)** --
**[tbESP32 WiFi](https://github.com/phorton1/Arduino-boat-tbESP32/blob/master/docs/readme.md)** --
**teensyWind Tester** --
**[teensyGPS](https://github.com/phorton1/Arduino-boat-teensyGPS/blob/master/docs/readme.md)**

**teensyWind** is a Teensy 4.0 firmware and custom PCB that reads the analog sine and
cosine voltage signals produced by a Raymarine **ST50** or **ST60** wind vane transducer,
resolves them into apparent wind angle and speed, and re-broadcasts the result as
**Seatalk1** datagrams and/or **NMEA 2000** messages every second.  It was developed
alongside the teensyBoat ST50 desk-testing work and is built on the shared
**[Arduino Boat Library](https://github.com/phorton1/Arduino-libraries-Boat/blob/master/docs/readme.md)**.

TODO: insert photo of teensyWind device here


## Transducer Interface

The ST50/ST60 wind transducer connector carries five signals:

| Wire   | Signal                      | Notes                                         |
| ------ | --------------------------- | --------------------------------------------- |
| Yellow | Wind speed pulse            | Active-low pulse train; ~5.6 pulses/sec/knot  |
| Blue   | Wind direction (sine)       | 2--8 V, port side                             |
| Green  | Wind direction (cosine)     | 2--8 V, starboard side, 90 deg out of phase   |
| Red    | 8 VDC supply to transducer  | Regulated from 12 V Seatalk or NMEA 2000 bus  |
| Shield | Ground                      |                                               |

The firmware reads the Blue and Green voltages with a 12-bit ADC (4096 counts) through
resistor-divider networks that scale the 2--8 V transducer swing down to the Teensy's
0--3.3 V input range.  Both signals are centered around a measured midpoint
(`CENTER_12_BIT = 2015`) and fed into `atan2(green, blue)` to recover the angle
directly from the sine/cosine pair.  The result is normalised to 0--360 degrees.

Wind speed is measured by counting the yellow pulse train.  Empirical testing established
the calibration constant at approximately **5.6 pulses per second per knot** -- a
figure not published elsewhere and derived from bench testing documented in the
**[Arduino Boat Library -- ST50 Testing](https://github.com/phorton1/Arduino-libraries-Boat/blob/master/docs/ST50_testing.md)**
page.


## Protocol Output

### Seatalk1

When Seatalk1 output is enabled, teensyWind transmits two datagrams every second:

- **ST_WIND_ANGLE** (0x110) -- apparent wind angle encoded at 0.5-degree resolution
  (angle x 2 as a 16-bit value)
- **ST_WIND_SPEED** (0x111) -- wind speed in knots (integer part in 7 bits, tenths digit)

The device also **receives** Seatalk1 and responds to device queries (datagram 0x1A4),
identifying itself with unit ID **0x06** (wind instrument).

### NMEA 2000

When NMEA 2000 output is enabled, teensyWind transmits one PGN per second:

| PGN    | Name      | Content                                          |
| ------ | --------- | ------------------------------------------------ |
| 130306 | Wind Data | Apparent wind angle (radians) and speed (m/s)    |


## Calibration

The angle calculation subtracts a `DEFAULT_NORTH` offset (currently 145.0 degrees) to
compensate for the physical orientation of the transducer relative to the bow.  This
constant reflects the bench-test fixture orientation and **must be adjusted for each
installation** to align zero degrees with the bow.


## Serial Console and Configuration

teensyWind has a serial console accessible over USB at **9600 baud**.  Settings are
stored in EEPROM (base offset 256, separate from the teensyBoat range at 512) and
survive power cycles.

Type `?` for help.  Commands use `NAME=VALUE` or bare-word format:

| Command        | Description                                          |
| -------------- | ---------------------------------------------------- |
| `SEATALK=0/1`  | Enable or disable Seatalk1 output                    |
| `NMEA2000=0/1` | Enable or disable NMEA 2000 output                   |
| `SAVE`         | Save current settings to EEPROM                      |
| `LOAD`         | Load settings from EEPROM                            |
| `REBOOT`       | Software-reboot the Teensy                           |

While running, the firmware also streams live ADC readings and the calculated wind
angle to the USB serial port once per loop cycle, providing an oscilloscope-style
view of the raw transducer signals for calibration and debugging.


## Boat Library Dependency

teensyWind uses the
**[Arduino Boat Library](https://github.com/phorton1/Arduino-libraries-Boat/blob/master/docs/readme.md)**
for three things:

- **`instST.h`** -- Seatalk1 datagram constants, the datagram queue and send helpers
  (`queueDatagram`, `sendDatagram`), and device-query response support
- **`inst2000.h`** -- the NMEA 2000 bus object and PGN 130306 send helper
- **`myDebug.h`** -- the `display()` / `warning()` logging macros used throughout

The ST50 transducer voltage characteristics and wind speed calibration data that
informed this firmware are documented in the Boat Library's
**[ST50 Testing](https://github.com/phorton1/Arduino-libraries-Boat/blob/master/docs/ST50_testing.md)**
page.


## Credits

- [**Paul Stoffregen**](https://www.pjrc.com/teensy/) --
  Creator of the Teensy microcontroller platform.  teensyWind is built
  for the Teensy 4.0.

- [**Thomas Knauf**](http://www.thomasknauf.de/seatalk.htm) --
  *SeaTalk Technical Reference Revision 3.23*.  The primary public reference for
  the Seatalk1 datagram protocol.  The
  **[Arduino Boat Library](https://github.com/phorton1/Arduino-libraries-Boat/blob/master/docs/readme.md)**
  used by this firmware builds on, extends, and in places corrects that work.


## License

This software is released under the
[**GNU General Public License v3**](../LICENSE.TXT).


## Please Also See

- [**phorton1/Arduino-libraries-Boat**](https://github.com/phorton1/Arduino-libraries-Boat) --
  The shared Arduino C++ library used by this firmware.  Provides Seatalk1 and
  NMEA 2000 protocol support, and documents the empirical ST50 transducer data
  that underpins the wind angle and speed calculations.

- [**phorton1/Arduino-boat-teensyBoat**](https://github.com/phorton1/Arduino-boat-teensyBoat) --
  The related multi-protocol marine instrument bridge.  The desk-testing work done
  with teensyBoat and the ST50 Wind instrument produced the calibration data used here.
END

my $path = "C:/src/Arduino/boat/teensyWind/docs/readme.md";
open(my $out, '>:raw', $path) or die "Cannot write $path: $!";
print $out $content;
close $out;
print "Written: $path\n";
