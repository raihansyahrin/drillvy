# ADR-007: Photo Compression Under 100,000 Bytes

- **Status:** Accepted
- **Date:** 2026-12-08

## Context

Modern mobile cameras produce multi-megabyte JPEG or HEIC photos. Storing raw camera images in local app storage inflates device disk usage, slows down future offline-to-online uploads over low-bandwidth field connections, and risks retaining sensitive EXIF GPS location metadata. Storing binary blobs directly inside SQLite rows also degrades database query performance and memory usage.

## Decision

Store compressed JPEG photos as files in the app documents directory (`path_provider: 2.1.6`) and persist only `photo_path` in SQLite, enforcing a strict `< 100,000` byte ceiling (`AppLimits.maxPhotoBytes`) via `ImageService` using `flutter_image_compress: 2.5.1` and `image_picker: 1.2.4`:

1. **Iterative compression ladder**: `ImageService._saveCompressed` tries progressive `(maxSide, quality)` steps from `(1280, 80)` down to `(480, 40)` until `bytes.length < 100000`.
2. **Format & privacy**: Outputs `CompressFormat.jpeg` with `autoCorrectionAngle: true` and `keepExif: false` so EXIF GPS and camera metadata are stripped by default. Gallery picks also pass `requestFullMetadata: false`.
3. **Failure handling**: If even the smallest step exceeds `100,000` bytes, `ImageService` returns `DataFailed(AppFailure(FailureCode.photoTooLarge))` instead of saving an oversized file.
4. **Lost data recovery**: Uses `ImagePicker.retrieveLostData()` (`recoverLostPhoto`) so Android process kills during camera capture do not lose the captured image.

## Consequences

### Positive

- Predictable, bounded storage and upload payload size (`< 100 KB` per activity).
- Fast native compression supporting HEIC inputs and automatic orientation correction.
- Protects operator location privacy by stripping EXIF GPS metadata.

### Negative

- Very high-detail images may be downscaled to `480px` at quality `40` to meet the 100,000-byte limit.
- Orphaned photo files must be explicitly deleted from the filesystem when drafts are deleted or photos are replaced.

## Alternatives considered

- **Pure-Dart `image` package**: Rejected because pure-Dart decoding/encoding of 12 MP photos is significantly slower on mobile CPUs and lacks native HEIC support.
- **Storing photo bytes as `BLOB` in SQLite**: Rejected because large BLOBs bloat the SQLite database file, slow down row scans, and complicate future object-storage uploads.
- **Using `camera` package directly**: Rejected because building and maintaining a custom camera UI adds unnecessary surface area compared to `image_picker: 1.2.4`.

## Sources

- [flutter_image_compress on pub.dev](https://pub.dev/packages/flutter_image_compress)
- [image_picker on pub.dev](https://pub.dev/packages/image_picker)
- [path_provider on pub.dev](https://pub.dev/packages/path_provider)
