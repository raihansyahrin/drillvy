# ADR-008: Sensor Sampling and Device Axes

- **Status:** Accepted
- **Date:** 2026-12-08

## Context

A single sensor event is noisy. Screen rotation must not silently change the meaning of stored x, y, z values.

## Decision

[`SensorService.capture`](../../lib/core/services/sensor_service.dart) listens to the selected sensor, averages x, y, z over one second after the first sample, and fails if no sample arrives within three seconds. It stores the maximum axis standard deviation. The UI warns when it exceeds 0.5 m/s² for accelerometer or 0.1 rad/s for gyroscope, while retaining the reading. Accelerometer tilt is an estimate, not survey data. Values remain in sensor device axes; do not remap them for portrait, landscape, or natural-landscape tablets. The orientation of the physical device still matters when comparing readings.

## Consequences

### Positive

- A bounded sample window reduces event noise and never waits indefinitely.
- Stored axes have stable meaning across screen rotations.

### Negative

- Averaging cannot turn a moving device into a reliable survey instrument.
- Users must understand the physical device axes, especially on tablets.

## Alternatives considered

- One event per tap: rejected because a transient spike would dominate the value.
- Remapping to screen axes: rejected because rotating the UI would alter stored meaning.
- A long calibration flow: deferred because this MVP records approximate device motion.

## Sources

- [app_limits.dart](../../lib/core/constants/app_limits.dart)
- [platform_adapters.dart](../../lib/app/platform_adapters.dart)
- [sensors_plus documentation](https://pub.dev/packages/sensors_plus)
