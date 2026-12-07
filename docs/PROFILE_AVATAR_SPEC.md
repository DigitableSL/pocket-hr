# Mobile Profile Picture Upload & Face Validation Spec

- **Endpoint**: `POST /human/v2/api/me/avatar` (`multipart/form-data`, field `avatar`, JPEG `<= 1024x1024`, ~85% quality; server resolves user from JWT).
- **View Endpoint**: `GET /human/v2/api/documents/view/:userId/:fileName?size=200x200` (Bearer auth; unique filename busts caches automatically).
- **On-Device ML Kit Face Validation (`lib/services/passport_face_validator.dart`)**:
  1. Exactly 1 face (`faces.length == 1`)
  2. Pitch `-15°..15°` (`headEulerAngleX`)
  3. Yaw `-15°..15°` (`headEulerAngleY`)
  4. Roll `-12°..12°` (`headEulerAngleZ`)
  5. Face width `25%..75%` of image width
  6. Bounding box `>= 5%` margin from all 4 edges
  7. Both eyes open (`leftEyeOpenProbability >= 0.4` & `rightEyeOpenProbability >= 0.4`, when returned)
  8. Resolution `>= 300x300`
  9. Face-crop mean luma `45..230` (0–255)
- **Auto-Crop & Compression**: EXIF-upright `1:1` square centered on face (`1.7x` bbox expansion clamped to bounds), exported as `800x800` JPEG quality `85%`.
- **Implementation**: `lib/services/passport_face_validator.dart`, `lib/api/api_service.dart` (`uploadProfileAvatar`), `lib/Screens/profile/devices/mobile_profile.dart`.
