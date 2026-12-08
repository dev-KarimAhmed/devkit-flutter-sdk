# Modified by Qriib.
Pod::Spec.new do |spec|
  spec.name = 'qriib_wiisaal'
  spec.version = '1.0.0'
  spec.summary = 'Qriib Flutter room and meeting SDK.'
  spec.description = 'Qriib Flutter room and meeting SDK with embedded media support.'
  spec.homepage = 'https://qriib.dev'
  spec.license = { :file => '../LICENSE' }
  spec.author = { 'Qriib' => 'support@qriib.dev' }
  spec.source = { :path => '.' }
  spec.source_files = 'Classes/**/*'
  spec.platform = :ios, '13.0'
  spec.swift_version = '5.0'
  spec.static_framework = true
  spec.pod_target_xcconfig = {
    'DEFINES_MODULE' => 'YES',
    'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386',
  }

  spec.dependency 'Flutter'
  spec.dependency 'WebRTC-SDK', '137.7151.04'
  spec.dependency 'flutter_webrtc'
end
