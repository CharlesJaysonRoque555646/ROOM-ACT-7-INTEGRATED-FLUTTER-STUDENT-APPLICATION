// Cloud Name and unsigned preset names are public configuration values.
// Never add a Cloudinary API Secret to this Flutter application.
class CloudinaryConfig {
  static const cloudName = String.fromEnvironment(
    'CLOUDINARY_CLOUD_NAME',
    defaultValue: 'vcjlwoxo',
  );

  static const uploadPreset = String.fromEnvironment(
    'CLOUDINARY_UPLOAD_PRESET',
    defaultValue: 'student_image_upload',
  );
}
