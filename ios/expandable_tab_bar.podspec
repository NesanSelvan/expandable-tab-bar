Pod::Spec.new do |s|
  s.name             = 'expandable_tab_bar'
  s.version          = '0.0.1'
  s.summary          = 'A customizable floating bottom tab bar that expands into an action grid.'
  s.description      = <<-DESC
A Flutter plugin providing a customizable floating bottom tab bar that expands
into an action grid with smooth animations. Includes native haptic feedback
support for iOS and Android.
                       DESC
  s.homepage         = 'https://github.com/kevalpanwala/expandable-tab-bar'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Nutriscan' => 'keval@nutriscan.com' }
  s.source           = { :path => '.' }
  s.source_files = 'Classes/**/*'
  s.dependency 'Flutter'
  s.platform = :ios, '12.0'

  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'

  s.resource_bundles = {'expandable_tab_bar_privacy' => ['Resources/PrivacyInfo.xcprivacy']}
end
