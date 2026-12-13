require "json"

package = JSON.parse(File.read(File.join(__dir__, "package.json")))

Pod::Spec.new do |s|
  s.name         = "CylTagList"
  s.version      = package["version"]
  s.summary      = package["description"]
  s.homepage     = package["homepage"]
  s.license      = package["license"]
  s.authors      = package["author"]

  s.platforms    = { :ios => min_ios_version_supported }
  s.source       = { :git => "https://github.com/ChenYilong/react-native-cyl-tag-list.git", :tag => "v#{s.version}" }

  s.source_files = "ios/**/*.{h,m,mm,swift,cpp}"
  # The Swift Package Manager manifest (ios/Package.swift) is not a source of the pod.
  s.exclude_files = "ios/Package.swift"
  # Public: the bridging protocol, which the Swift bridge conforms to (Swift sees only the pod's public headers).
  s.private_header_files = "ios/Component/**/*.h"
  s.swift_version = "5.9"
  s.dependency "CollectionViewClassifyMenu"

  install_modules_dependencies(s)
end
