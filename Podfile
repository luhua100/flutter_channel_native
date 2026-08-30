# Uncomment the next line to define a global platform for your project
platform :ios, '13.0'

target 'ios_flutter' do
  # Comment the next line if you don't want to use dynamic frameworks
  use_frameworks!

  # Flutter模块集成
  # 指向Flutter模块的iOS框架目录
  flutter_application_path = 'flutter_module'
  load File.join(flutter_application_path, '.ios', 'Flutter', 'podhelper.rb')
  install_all_flutter_pods(flutter_application_path)

end

# Post install脚本，用于配置Flutter相关设置
post_install do |installer|
  flutter_post_install(installer) do |target|
    target.build_configurations.each do |config|
      # 确保iOS部署目标版本
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '13.0'
      # 禁用Bitcode（Flutter不支持Bitcode）
      config.build_settings['ENABLE_BITCODE'] = 'NO'
    end
  end
end
