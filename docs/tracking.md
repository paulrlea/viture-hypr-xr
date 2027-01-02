# How the beacon and the drift correction work

The glasses report which way the head points, but not where the laptop is, and
their sense of left and right slowly turns by itself. Two parts of Etalon, the
patched Refract, deal with that:

- the **beacon** finds the laptop with the glasses camera, a fixed point in the
  room to line the screens up with;
- the **drift correction** learns how fast the view turns by itself and
  subtracts it, so it also holds while the laptop is out of sight.

Everything here was measured on one VITURE Luma Pro and one ThinkPad.

## The beacon

Code: `refract/core/beacon.py` and `tools/laptop-lock.py` in Etalon.

### The signal

Laptops with Windows Hello have an infrared camera and an infrared emitter
beside the webcam. In its face login mode the emitter is lit on every other
frame of that camera, which runs at 15 frames a second. So it blinks at 7.5 Hz.
The eye does not see it; the glasses camera does, as a dot in the bezel above
the screen.

Etalon switches the mode on through the camera's face authentication control
(a USB video extension defined by Microsoft; unit 14, selector 6 on this
ThinkPad) and keeps the camera streaming, because streaming is what lights the
emitter. The pictures are shrunk to 16x9 pixels and used only to check that the
light is still blinking. No root access is needed.

### Finding it

The glasses camera delivers 640x360 pixels at 30 frames a second. Each search
uses the last 18 frames, 0.6 seconds:

1. **Find candidate dots.** Small bright spots with darker bezel around them.
2. **Follow the webcam's own light.** It is steady and sits beside the emitter.
   Following it from frame to frame and looking at a fixed offset from it
   cancels out head movement.
3. **Look for the blink.** At every offset to the left of that light, measure
   how much of the change in brightness is at 7.5 Hz (a lock-in amplifier).
   Text, reflections and flicker rarely blink at that rate in one small spot.
4. **Check the surroundings.** There must be plain bezel between and around the
   two dots, and nothing at the emitter's place when it is off.

The gap between the two dots also gives the laptop's apparent size: on this
ThinkPad the screen is 19.6 gaps wide. That places the side screens at its edges.

### Using it

A sighting counts once at least 7 of 8 looks in a row (0.8 seconds) agree. Then,
at most every 2 seconds, Etalon moves its centre towards the laptop, gliding
over about a second. It ignores errors under 1 degree, sightings more than 12
degrees from the centre of view, and corrections that would jump the centre by
more than 12 degrees. If no beacon has been seen, it falls back to looking for
a bright, screen-shaped area.

### What went wrong on the way

- **Dim rooms.** The camera brightens the picture, so the black bezel reads 100
  to 150 out of 255 and no longer counts as dark. Dark is now judged against the
  bezel's own level.
- **Long exposures.** In dim light the blink smears from 2 frames on and 2 off
  to 3 on and 1 off. The limits on how clean a blink must be allow for that.
- **The lid's edge.** Its top edge can be a thin bright line, and tracking
  jumped to it. A dot must now stand out sideways too, and dots near the
  expected place are preferred.
- **The webcam shutter.** With it closed, this camera puts the emitter out after
  about 3 seconds while still reporting it on. Etalon notices, rests for 3
  seconds and starts it again. Leaving the shutter open avoids this.
- **USB bandwidth.** Streaming the infrared camera can starve the webcam, so the
  emitter is released while another program uses either.

On the dim recording used for tuning, the beacon was found in 28 of 30 looks,
with 1 in the wrong place, and never in 67 looks with the emitter off. Before
the changes it was 3 of 75 looks over the whole recording. The new settings have
not been rechecked in bright light.

## The drift correction

Code: `refract/core/drift.py`.

### The problem

A gyroscope measures how fast it is turning, and a small constant error in that
adds up. Gravity shows which way is down, which corrects pitch and roll, but it
says nothing about left and right. So the error collects in yaw.

On the Luma Pro here the reported yaw turned 0.65 to 0.8 degrees a second with
the head at rest, about 40 degrees a minute. The raw gyro shows an offset of
similar size at rest, so the likely cause is an offset that the firmware does
not fully remove. The rate is nearly constant for minutes, then can change. On
another day it was 2.2 to 2.4 degrees a second throughout.

### Learning the rate

There are two sources of measurements, collected all the time:

- **A head at rest.** Over each half second, if the raw gyro is free of jitter
  (standard deviation under 0.7 degrees a second), whatever yaw still does is
  taken as drift. The test is on jitter and not on speed, because the drift
  itself looks like a slow turn. Rates up to 6 degrees a second are believed;
  above 2, the gyro must also show that the head is not turning. (The limit was 2
  once. With a drift of 2.4, most true readings were then thrown away.)
- **The beacon.** The laptop does not move. If it appears to have moved between
  two sightings 4 to 40 seconds apart, that movement divided by the time is the
  drift. Longer gaps count for more.

The estimate is the **median of the last 30 measurements**. Slow deliberate
turns look much like drift, and a median ignores a few odd values where an
average would follow them. It starts after 5 measurements.

**When the drift comes and goes:** if the 5 newest measurements agree with each
other but differ from the estimate by more than 0.3 degrees a second, the older
ones are dropped. In simulation it follows a sudden start or stop within 6
seconds of rest.

The rate is multiplied by the time since the last sample and subtracted from
yaw, about 200 times a second. That costs under 0.1% of one CPU core. The last
rate is kept in `~/.config/refract/yaw-drift.json` and used as a first guess for
up to 6 hours.

### Result

Worn for 130 seconds, with the beacon as the reference for where the laptop
really was:

| | View turned by |
|---|---|
| As reported by the glasses | 100 degrees |
| With the drift removed | 4.7 degrees |

This was measured just before the faster reaction to changes was added. On the
day of the larger drift, over 30 seconds with the head still, 2.2 degrees a
second as reported became 0.02.

### The laptop's height

Pitch does not drift: gravity keeps it within 0.3 degrees. What wandered was the
centre, which jumped to each sighting of the laptop. It is now the median of the
last 15 sightings, and follows when 5 new ones agree that the laptop has moved.

### Limits

- It needs moments of rest or sightings of the laptop. Without either it keeps
  using the last rate.
- It removes a steady turn, not jumps. One jump of 11 degrees within 3 seconds
  was seen; only the beacon or recentering fixes that.
- A slow turn at a steady speed for several seconds can be mistaken for drift.
  It is unlearned the same way.

## Checking and adjusting

- **Diagnostics page** in Etalon's menu: the camera picture with the beacon
  ringed, the state of the emitter, and "Drift removed".
- **Switches:** Global Settings, "Remove drift"; `"laptop_beacon": false`
  under `"global"` in Etalon's `config.json`.
- **Another laptop:** `UNIT` in `beacon.py`, and `BEACON_WIDTH` and
  `BEACON_CENTER` in `laptop-lock.py`, describe this ThinkPad.
- **Record the sensors:** start Etalon with `REFRACT_IMU_LOG=FILE`.
- **Tests, no glasses needed:** `tests/test_laptop_lock.py` and
  `tests/test_drift.py`.
