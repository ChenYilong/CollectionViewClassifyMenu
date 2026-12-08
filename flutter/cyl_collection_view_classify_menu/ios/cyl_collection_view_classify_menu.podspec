#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Kept for Flutter apps that still use CocoaPods. The release check is SwiftPM: scripts/flutter-release.sh.
#
Pod::Spec.new do |s|
  s.name             = 'cyl_collection_view_classify_menu'
  s.version          = '1.0.5'
  s.summary          = 'Flutter wrapper of the CYLTagListView of CollectionViewClassifyMenu.'
  s.description      = <<-DESC
A Flutter platform view of the native CYLTagListView (CollectionViewClassifyMenu).
                       DESC
  s.homepage         = 'https://github.com/ChenYilong/CollectionViewClassifyMenu'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'ChenYilong' => 'luohanchenyilong@163.com' }
  s.source           = { :path => '.' }
  s.source_files = 'cyl_collection_view_classify_menu/Sources/cyl_collection_view_classify_menu/**/*'
  s.dependency 'Flutter'
  s.dependency 'CollectionViewClassifyMenu'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.9'

  # If your plugin requires a privacy manifest, for example if it uses any
  # required reason APIs, update the PrivacyInfo.xcprivacy file to describe your
  # plugin's privacy impact, and then uncomment this line. For more information,
  # see https://developer.apple.com/documentation/bundleresources/privacy_manifest_files
  # s.resource_bundles = {'cyl_collection_view_classify_menu_privacy' => ['cyl_collection_view_classify_menu/Sources/cyl_collection_view_classify_menu/PrivacyInfo.xcprivacy']}
end
