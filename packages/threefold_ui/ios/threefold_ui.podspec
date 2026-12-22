# CocoaPods spec for threefold_ui's iOS side (the comfort signals, SOP
# R11.57). Swift Package Manager uses threefold_ui/Package.swift instead.
Pod::Spec.new do |s|
  s.name             = 'threefold_ui'
  s.version          = '0.3.0'
  s.summary          = 'Threefold Studio shared Flutter widgets and comfort signals.'
  s.description      = 'Reads iOS Reduce Transparency, Low Power Mode and the thermal state for threefold_ui.'
  s.homepage         = 'https://github.com/Threefold-Studio/threefoldpackages'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Threefold Studio LLC' => 'admin@threefoldstudio.co' }
  s.source           = { :path => '.' }
  s.source_files     = 'threefold_ui/Sources/threefold_ui/**/*.swift'
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'
  s.resource_bundles = { 'threefold_ui_privacy' => ['threefold_ui/Sources/threefold_ui/PrivacyInfo.xcprivacy'] }
end
