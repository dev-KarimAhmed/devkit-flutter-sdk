#!/usr/bin/env ruby
# Usage: ruby tool/install_ios_broadcast.rb /path/to/app/ios
# Requires the xcodeproj gem supplied with CocoaPods. Idempotent.
require 'xcodeproj'
require 'fileutils'

ios = File.expand_path(ARGV.fetch(0))
project = Xcodeproj::Project.open(File.join(ios, 'Runner.xcodeproj'))
runner = project.targets.find { |t| t.name == 'Runner' } or abort 'Runner target missing'
bundle = runner.build_configurations.first.build_settings['PRODUCT_BUNDLE_IDENTIFIER']
abort 'Set a concrete Runner bundle identifier first' if bundle.nil? || bundle.include?('$')
group_id = "group.#{bundle}.qriib"
extension_id = "#{bundle}.QriibBroadcast"
destination = File.join(ios, 'QriibBroadcast')
FileUtils.mkdir_p(destination)
Dir[File.expand_path('../ios/BroadcastExtensionTemplate/*', __dir__)].each do |source|
  FileUtils.cp(source, destination)
end
target = project.targets.find { |t| t.name == 'QriibBroadcast' } ||
  project.new_target(:app_extension, 'QriibBroadcast', :ios, '13.0')
group = project.main_group.find_subpath('QriibBroadcast', true)
group.set_source_tree('<group>')
group.set_path('QriibBroadcast')
Dir[File.join(destination, '*.swift')].each do |source|
  name = File.basename(source)
  reference = group.files.find { |f| f.path == name } || group.new_file(name)
  target.source_build_phase.add_file_reference(reference, true)
end
target.build_configurations.each do |config|
  config.build_settings.merge!({
    'PRODUCT_BUNDLE_IDENTIFIER' => extension_id, 'PRODUCT_NAME' => '$(TARGET_NAME)',
    'SWIFT_VERSION' => '5.0', 'IPHONEOS_DEPLOYMENT_TARGET' => '13.0',
    'INFOPLIST_FILE' => 'QriibBroadcast/Info.plist',
    'CODE_SIGN_ENTITLEMENTS' => 'QriibBroadcast/BroadcastExtension.entitlements',
    'QRIIB_APP_GROUP' => group_id, 'MARKETING_VERSION' => '1.0.0',
    'CURRENT_PROJECT_VERSION' => '1', 'SKIP_INSTALL' => 'YES',
    'APPLICATION_EXTENSION_API_ONLY' => 'YES', 'TARGETED_DEVICE_FAMILY' => '1,2'
  })
  host = runner.build_configurations.find { |c| c.name == config.name }
  team = host&.build_settings&.fetch('DEVELOPMENT_TEAM', nil)
  config.build_settings['DEVELOPMENT_TEAM'] = team if team
end
runner.add_dependency(target) unless runner.dependencies.any? { |d| d.target == target }
embed = runner.copy_files_build_phases.find { |p| p.name == 'Embed App Extensions' } ||
  runner.new_copy_files_build_phase('Embed App Extensions')
embed.dst_subfolder_spec = '13'
embed.add_file_reference(target.product_reference, true)
# Embed before Flutter's Thin Binary phase to avoid an Xcode build cycle.
runner.build_phases.delete(embed)
runner.build_phases.insert(0, embed)
runner.build_configurations.each do |config|
  path = config.build_settings['CODE_SIGN_ENTITLEMENTS'] || 'Runner/Runner.entitlements'
  config.build_settings['CODE_SIGN_ENTITLEMENTS'] = path
  file = File.join(ios, path)
  entitlements = File.exist?(file) ? Xcodeproj::Plist.read_from_path(file) : {}
  entitlements['com.apple.security.application-groups'] =
    (Array(entitlements['com.apple.security.application-groups']) + [group_id]).uniq
  Xcodeproj::Plist.write_to_path(entitlements, file)
end
info_path = File.join(ios, 'Runner/Info.plist')
info = Xcodeproj::Plist.read_from_path(info_path)
info['RTCAppGroupIdentifier'] = group_id
info['RTCScreenSharingExtension'] = extension_id
info['NSPhotoLibraryAddUsageDescription'] ||= 'Save meeting chat images to your photo library.'
info['NSPhotoLibraryUsageDescription'] ||= 'Access photos you choose to share in meeting chat.'
info['UIBackgroundModes'] = (Array(info['UIBackgroundModes']) + ['audio']).uniq
Xcodeproj::Plist.write_to_path(info, info_path)
project.save
puts "Configured #{extension_id}; enable App Groups for both signing profiles in Xcode."
