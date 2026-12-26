Pod::Spec.new do |s|
  s.name             = 'paper_clay'
  s.version          = '0.8.1'
  s.summary          = 'The glass of paper_clay on macOS.'
  s.homepage         = 'https://github.com/ElliotCheung/paper_clay'
  s.license          = { :type => 'All rights reserved' }
  s.author           = 'paper_clay'
  s.source           = { :path => '.' }
  s.source_files     = 'paper_clay/Sources/paper_clay/**/*.swift'
  s.dependency 'FlutterMacOS'
  s.platform         = :osx, '12.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version    = '5.0'
end
