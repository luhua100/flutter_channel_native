//
//  AppDelegate.swift
//  ios_flutter
//
//  Created by @楚智科技 on 2026/8/30.
//

import UIKit
import Flutter
import FlutterPluginRegistrant

@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    // Flutter引擎实例，用于管理Flutter运行时环境
    // 在应用生命周期内保持单例，避免重复初始化
    lazy var flutterEngine = FlutterEngine(name: "io.flutter.engine")

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        
        // 初始化Flutter引擎
        // 预热引擎可以减少首次打开Flutter页面的加载时间
        flutterEngine.run()
        
        // 注册Flutter插件
        // 如果使用了Flutter插件，需要调用此方法进行注册
        GeneratedPluginRegistrant.register(with: self.flutterEngine)
        
        return true
    }

    // MARK: UISceneSession Lifecycle

    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        // Called when a new scene session is being created.
        // Use this method to select a configuration to create the new scene with.
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }

    func application(_ application: UIApplication, didDiscardSceneSessions sceneSessions: Set<UISceneSession>) {
        // Called when the user discards a scene session.
        // If any sessions were discarded while the application was not running, this will be called shortly after application:didFinishLaunchingWithOptions.
        // Use this method to release any resources that were specific to the discarded scenes, as they will not return.
    }


}

