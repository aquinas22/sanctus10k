# Tridentine Calendar

Vendored from <https://github.com/joe-antognini/tridentine_calendar> at commit
`6f5652adc7ecdd449ead0f0b471c99754d097deb` (2025-11-24).

Sanctus10k makes the `icalendar` import optional because it uses the calendar
calculator directly and does not export ICS files. It also imports
`urllib.parse` explicitly for compatibility with current Python versions. The
upstream MIT license is included in this directory.
