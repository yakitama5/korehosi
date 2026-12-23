# frozen_string_literal: true

# 使い方: ruby add_share_extension.rb <iosディレクトリ>
# Share Extension を Runner.xcodeproj に追加する(何度実行しても同じ結果)。
# 実行する前の準備は documents/ios-share-extension.md を参照。
require 'xcodeproj'

IOS_DIR = File.expand_path(ARGV.fetch(0))
NAME = 'ShareExtension'
FLAG = 'INCOMING_SHARE'
GROUP = 'group.$(iosBundleId)'
STORE = 'IncomingShareStore.swift'

project = Xcodeproj::Project.open(File.join(IOS_DIR, 'Runner.xcodeproj'))
runner = project.targets.find { |t| t.name == 'Runner' } or abort 'Runner target not found'
if project.targets.any? { |t| t.name == NAME }
  puts 'already added'
  exit
end

ext = project.new_target(:app_extension, NAME, :ios, '15.0', nil, :swift)
# new_target が足す Foundation 参照はSDKのパスが固定されるので外す(自動リンクで足りる)。
ext.frameworks_build_phase.files.to_a.each do |f|
  ref = f.file_ref
  f.remove_from_project
  parent = ref.parent
  ref.remove_from_project
  parent.remove_from_project if parent.children.empty?
end
group = project.main_group.new_group(NAME, NAME)
store = group.new_file(STORE)
ext.add_file_references([group.new_file('ShareViewController.swift'), store])
ext.add_resources([group.new_variant_group('Localizable.strings').tap do |v|
  %w[ja en].each { |l| v.new_reference("#{l}.lproj/Localizable.strings").name = l }
end])
group.new_file('Info.plist')
group.new_file("#{NAME}.entitlements")
xcconfig = group.new_file("#{NAME}.xcconfig")

# new_target が付ける既定値を捨て、必要な設定だけにする。
# プロジェクトに Profile 構成があり、new_target はそれも作る。
team = runner.build_configurations.first.build_settings['DEVELOPMENT_TEAM']
ext.build_configurations.each do |c|
  c.base_configuration_reference = xcconfig
  c.build_settings = {
    'APPLICATION_EXTENSION_API_ONLY' => 'YES',
    'CODE_SIGN_ENTITLEMENTS' => "#{NAME}/#{NAME}.entitlements",
    'CODE_SIGN_STYLE' => 'Automatic',
    'CURRENT_PROJECT_VERSION' => '$(FLUTTER_BUILD_NUMBER)',
    'DEVELOPMENT_TEAM' => team,
    'INFOPLIST_FILE' => "#{NAME}/Info.plist",
    'IPHONEOS_DEPLOYMENT_TARGET' => '15.0',
    'LD_RUNPATH_SEARCH_PATHS' => ['$(inherited)', '@executable_path/Frameworks', '@executable_path/../../Frameworks'],
    'PRODUCT_BUNDLE_IDENTIFIER' => "$(iosBundleId).#{NAME}",
    'PRODUCT_NAME' => '$(TARGET_NAME)',
    'SKIP_INSTALL' => 'YES',
    'SWIFT_VERSION' => '5.0',
    'TARGETED_DEVICE_FAMILY' => '1,2'
  }
  c.build_settings['SWIFT_OPTIMIZATION_LEVEL'] = '-Onone' if c.name == 'Debug'
end

runner.add_dependency(ext)
embed = runner.new_copy_files_build_phase('Embed Foundation Extensions')
embed.symbol_dst_subfolder_spec = :plug_ins
embed.add_file_reference(ext.product_reference, true)
     .settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
# Thin Binary より後だとビルドが循環する。
thin = runner.build_phases.index { |p| p.respond_to?(:name) && p.name == 'Thin Binary' } or abort 'Thin Binary not found'
runner.build_phases.move(embed, thin)

runner_group = project.main_group.children.find { |g| g.path == 'Runner' }
runner.add_file_references([runner_group.new_file('IncomingShareChannel.swift'), store])
runner.build_configurations.each do |c|
  c.build_settings['SWIFT_ACTIVE_COMPILATION_CONDITIONS'] = "$(inherited) #{FLAG}"
end
project.save

%w[Runner.entitlements RunnerRelease.entitlements].each do |f|
  path = File.join(IOS_DIR, 'Runner', f)
  plist = Xcodeproj::Plist.read_from_path(path)
  plist['com.apple.security.application-groups'] = [GROUP]
  Xcodeproj::Plist.write_to_path(plist, path)
end
puts 'added'
