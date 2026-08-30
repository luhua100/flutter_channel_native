//
//  ViewController.swift
//  ios_flutter
//
//  Created by @楚智科技 on 2026/8/30.
//

import UIKit
import Flutter

class ViewController: UIViewController {
    
    // ========== MethodChannel 方法通道 ==========
    // 用途：用于iOS和Flutter之间的方法调用，支持双向通信
    // 特点：一次调用一次响应，类似于函数调用
    // 使用场景：获取设备信息、调用原生功能（相机、定位等）、执行异步任务并返回结果
    private var methodChannel: FlutterMethodChannel?
    
    // ========== EventChannel 事件通道 ==========
    // 用途：用于从iOS向Flutter发送连续的数据流
    // 特点：单向通信（iOS -> Flutter），可以持续发送多个事件
    // 使用场景：传感器数据流、位置更新、网络状态监听、电池状态监听等持续变化的数据
    private var eventChannel: FlutterEventChannel?
    
    // ========== BasicMessageChannel 基础消息通道 ==========
    // 用途：用于iOS和Flutter之间传递字符串或半结构化数据
    // 特点：支持双向通信，可以持续发送和接收消息
    // 使用场景：简单的字符串消息传递、日志传输、配置信息同步
    private var basicMessageChannel: FlutterBasicMessageChannel?
    
    // ========== NavigationChannel 导航通道 ==========
    // 用途：用于控制Flutter页面的关闭，实现从Flutter返回iOS
    // 特点：支持无动画返回，避免闪动效果
    private var navigationChannel: FlutterMethodChannel?
    
    // 保存当前打开的FlutterViewController引用
    private weak var currentFlutterViewController: FlutterViewController?
    
    // 定时器，用于EventChannel模拟持续数据流
    private var eventTimer: Timer?
    private var eventCounter = 0
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupUI()
        setupFlutterChannels()
    }
    
    // MARK: - UI设置
    private func setupUI() {
        view.backgroundColor = .white
        
        // 打开Flutter页面按钮
        let openFlutterButton = UIButton(type: .system)
        openFlutterButton.setTitle("打开 Flutter 页面", for: .normal)
        openFlutterButton.backgroundColor = .systemBlue
        openFlutterButton.setTitleColor(.white, for: .normal)
        openFlutterButton.layer.cornerRadius = 8
        openFlutterButton.translatesAutoresizingMaskIntoConstraints = false
        openFlutterButton.addTarget(self, action: #selector(openFlutterPage), for: .touchUpInside)
        
        // 测试按钮容器
        let buttonStackView = UIStackView()
        buttonStackView.axis = .vertical
        buttonStackView.spacing = 12
        buttonStackView.translatesAutoresizingMaskIntoConstraints = false
        
        // MethodChannel测试按钮
        let methodButton = createButton(title: "测试 MethodChannel", color: .systemBlue, action: #selector(testMethodChannel))
        
        // EventChannel测试按钮
        let eventButton = createButton(title: "开始/停止 EventChannel", color: .systemGreen, action: #selector(toggleEventChannel))
        
        // BasicMessageChannel测试按钮
        let basicButton = createButton(title: "测试 BasicMessageChannel", color: .systemOrange, action: #selector(testBasicMessageChannel))
        
        buttonStackView.addArrangedSubview(methodButton)
        buttonStackView.addArrangedSubview(eventButton)
        buttonStackView.addArrangedSubview(basicButton)
        
        view.addSubview(openFlutterButton)
        view.addSubview(buttonStackView)
        
        NSLayoutConstraint.activate([
            openFlutterButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            openFlutterButton.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -100),
            openFlutterButton.widthAnchor.constraint(equalToConstant: 200),
            openFlutterButton.heightAnchor.constraint(equalToConstant: 50),
            
            buttonStackView.topAnchor.constraint(equalTo: openFlutterButton.bottomAnchor, constant: 40),
            buttonStackView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            buttonStackView.widthAnchor.constraint(equalToConstant: 250)
        ])
    }
    
    private func createButton(title: String, color: UIColor, action: Selector) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.backgroundColor = color
        button.setTitleColor(.white, for: .normal)
        button.layer.cornerRadius = 8
        button.heightAnchor.constraint(equalToConstant: 50).isActive = true
        button.addTarget(self, action: action, for: .touchUpInside)
        return button
    }
    
    // MARK: - Flutter通道设置
    private func setupFlutterChannels() {
        guard let appDelegate = UIApplication.shared.delegate as? AppDelegate else {
            return
        }
        
        let flutterEngine = appDelegate.flutterEngine
        
        // ========== 1. 设置 MethodChannel ==========
        // 创建方法通道，通道名必须与Flutter端保持一致
        methodChannel = FlutterMethodChannel(
            name: "com.example.methodChannel",
            binaryMessenger: flutterEngine.binaryMessenger
        )
        
        // 设置方法调用处理器，接收来自Flutter的方法调用
        methodChannel?.setMethodCallHandler { [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) in
            // call.method: 方法名
            // call.arguments: 参数（可以是字典、数组等）
            // result: 回调闭包，用于返回结果给Flutter
            
            if call.method == "getNativeData" {
                // 处理Flutter调用的"getNativeData"方法
                if let args = call.arguments as? [String: Any] {
                    let message = args["message"] as? String ?? "无消息"
                    let timestamp = args["timestamp"] as? Int64 ?? 0
                    
                    print("📱 iOS收到MethodChannel调用: \(message), 时间戳: \(timestamp)")
                    
                    // 模拟异步操作，然后返回结果
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        let response: [String: Any] = [
                            "status": "success",
                            "data": "iOS原生数据",
                            "timestamp": Date().timeIntervalSince1970,
                            "deviceInfo": [
                                "model": UIDevice.current.model,
                                "systemVersion": UIDevice.current.systemVersion
                            ]
                        ]
                        // 返回结果给Flutter
                        result(response)
                    }
                } else {
                    result(FlutterError(code: "INVALID_ARGUMENT", message: "参数格式错误", details: nil))
                }
            } else {
                // 未实现的方法
                result(FlutterMethodNotImplemented)
            }
        }
        
        // ========== 2. 设置 EventChannel ==========
        // 创建事件通道，用于发送持续的数据流到Flutter
        eventChannel = FlutterEventChannel(
            name: "com.example.eventChannel",
            binaryMessenger: flutterEngine.binaryMessenger
        )
        
        // 设置事件流处理器
        eventChannel?.setStreamHandler(EventStreamHandler())
        
        // ========== 3. 设置 BasicMessageChannel ==========
        // 创建基础消息通道，使用String编解码器
        basicMessageChannel = FlutterBasicMessageChannel(
            name: "com.example.basicMessageChannel",
            binaryMessenger: flutterEngine.binaryMessenger,
            codec: FlutterStringCodec.sharedInstance()
        )
        
        // 设置消息处理器，接收来自Flutter的消息
        basicMessageChannel?.setMessageHandler { [weak self] (message: Any?, reply: FlutterReply) in
            if let message = message as? String {
                print("📱 iOS收到BasicMessageChannel消息: \(message)")
                
                // 回复消息给Flutter
                let replyMessage = "iOS收到消息: \(message)，时间: \(Date())"
                reply(replyMessage)
            } else {
                reply(nil)
            }
        }
        
        // ========== 4. 设置 NavigationChannel ==========
        // 创建导航通道，用于Flutter主动关闭自己返回iOS
        navigationChannel = FlutterMethodChannel(
            name: "com.example.navigation",
            binaryMessenger: flutterEngine.binaryMessenger
        )
        
        // 设置导航方法处理器
        navigationChannel?.setMethodCallHandler { [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) in
            if call.method == "popToNative" {
                // 处理Flutter请求返回iOS原生页面
                let args = call.arguments as? [String: Any]
                let animated = args?["animated"] as? Bool ?? false
                
                print("🔙 收到Flutter返回请求，动画: \(animated)")
                
                // 在主线程关闭FlutterViewController
                DispatchQueue.main.async {
                    if let flutterVC = self?.currentFlutterViewController {
                        // dismiss Flutter视图控制器
                        flutterVC.dismiss(animated: animated) {
                            print("✅ Flutter视图已关闭，返回iOS原生页面")
                            
                            // 关闭后，通知Flutter重置导航栈到首页
                            // 使用延迟确保dismiss完成后再重置
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                self?.resetFlutterNavigation()
                            }
                            
                            result(["success": true])
                        }
                    } else {
                        result(FlutterError(
                            code: "NO_FLUTTER_VC",
                            message: "未找到FlutterViewController",
                            details: nil
                        ))
                    }
                }
            } else {
                result(FlutterMethodNotImplemented)
            }
        }
    }
    
    // MARK: - 测试方法
    
    @objc private func openFlutterPage() {
        guard let appDelegate = UIApplication.shared.delegate as? AppDelegate else {
            return
        }
        
        // 创建Flutter视图控制器
        let flutterViewController = FlutterViewController(
            engine: appDelegate.flutterEngine,
            nibName: nil,
            bundle: nil
        )
        
        // ========== 重置Flutter导航状态 ==========
        // 注意：setInitialRoute 只在首次创建引擎时有效
        // 对于已运行的引擎，我们需要通过MethodChannel通知Flutter重置导航
//        flutterViewController.setInitialRoute("/")
        
        // 保存引用，用于导航通道关闭
        currentFlutterViewController = flutterViewController
        
        flutterViewController.modalPresentationStyle = .fullScreen
        present(flutterViewController, animated: true)
    }
    
    // 重置Flutter导航栈到首页
    private func resetFlutterNavigation() {
        guard let appDelegate = UIApplication.shared.delegate as? AppDelegate else {
            return
        }
        
        let resetChannel = FlutterMethodChannel(
            name: "com.example.navigation",
            binaryMessenger: appDelegate.flutterEngine.binaryMessenger
        )
        
        // 通知Flutter重置导航栈
        resetChannel.invokeMethod("resetNavigation", arguments: nil) { result in
            if let error = result as? FlutterError {
                print("⚠️ 重置导航失败: \(error.message ?? "未知错误")")
            } else {
                print("✅ Flutter导航栈已重置到首页")
            }
        }
    }
    
    // 测试MethodChannel：从iOS主动调用Flutter方法
    @objc private func testMethodChannel() {
        let args: [String: Any] = [
            "message": "iOS主动发起的调用",
            "timestamp": Date().timeIntervalSince1970
        ]
        
        methodChannel?.invokeMethod("showMessage", arguments: args) { result in
            if let error = result as? FlutterError {
                print("❌ MethodChannel调用失败: \(error.message ?? "未知错误")")
            } else if let response = result as? [String: Any] {
                print("✅ MethodChannel调用成功: \(response)")
            } else {
                print("✅ MethodChannel调用完成，返回: \(String(describing: result))")
            }
        }
        
        showAlert(title: "MethodChannel", message: "已向Flutter发送方法调用")
    }
    
    // 测试EventChannel：开启或停止事件流
    @objc private func toggleEventChannel() {
        if eventTimer != nil {
            // 停止事件流
            eventTimer?.invalidate()
            eventTimer = nil
            eventCounter = 0
            showAlert(title: "EventChannel", message: "已停止事件流")
        } else {
            // 开始事件流（通过StreamHandler实现）
            showAlert(title: "EventChannel", message: "事件流已在StreamHandler中自动发送")
        }
    }
    
    // 测试BasicMessageChannel：发送消息到Flutter
    @objc private func testBasicMessageChannel() {
        let message = "iOS发送的BasicMessage - \(Date())"
        
        basicMessageChannel?.sendMessage(message) { reply in
            if let replyString = reply as? String {
                print("✅ BasicMessageChannel收到回复: \(replyString)")
                self.showAlert(title: "BasicMessageChannel", message: "收到回复:\n\(replyString)")
            }
        }
    }
    
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "确定", style: .default))
        present(alert, animated: true)
    }
}

// MARK: - EventChannel的StreamHandler实现
// StreamHandler负责管理事件流的生命周期
class EventStreamHandler: NSObject, FlutterStreamHandler {
    
    private var eventSink: FlutterEventSink?
    private var timer: Timer?
    private var counter = 0
    
    // 当Flutter开始监听事件流时调用
    // eventSink: 用于发送事件的回调
    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        self.eventSink = events
        
        print("📡 EventChannel开始监听")
        
        // 启动定时器，每秒发送一次数据到Flutter
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self, let eventSink = self.eventSink else { return }
            
            self.counter += 1
            
            // 发送数据到Flutter
            let eventData: [String: Any] = [
                "counter": self.counter,
                "timestamp": Date().timeIntervalSince1970,
                "message": "来自iOS的事件数据 #\(self.counter)"
            ]
            
            // 将字典转换为JSON字符串发送
            if let jsonData = try? JSONSerialization.data(withJSONObject: eventData),
               let jsonString = String(data: jsonData, encoding: .utf8) {
                eventSink(jsonString)
                print("📤 发送EventChannel数据: \(self.counter)")
            }
        }
        
        return nil
    }
    
    // 当Flutter停止监听事件流时调用
    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        print("📡 EventChannel停止监听")
        
        // 清理资源
        timer?.invalidate()
        timer = nil
        eventSink = nil
        counter = 0
        
        return nil
    }
}

