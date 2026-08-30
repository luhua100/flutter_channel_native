import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() => runApp(const MyApp());

// 全局导航键，用于在任何地方访问导航器
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// ========== 导航通道 - 用于控制原生页面跳转 ==========
// 这个通道专门用于Flutter与iOS之间的页面导航控制
class NavigationChannel {
  static const MethodChannel _channel = MethodChannel('com.example.navigation');

  // 关闭Flutter视图，返回到iOS原生页面
  // 参数：animated - 是否需要动画效果（默认false，避免闪动）
  static Future<void> popToNative({bool animated = false}) async {
    try {
      await _channel.invokeMethod('popToNative', {'animated': animated});
    } on PlatformException catch (e) {
      print('关闭Flutter视图失败: ${e.message}');
    }
  }
  
  // 设置导航重置监听器
  // 当iOS请求重置导航时，会调用这个回调
  static void setupResetListener(Function(BuildContext) onReset) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'resetNavigation') {
        // 这里需要context，所以通过回调处理
        print('📱 收到iOS重置导航请求');
        return {'status': 'received'};
      }
      return null;
    });
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // 设置导航重置监听
    _setupNavigationResetListener();
    
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      // 使用全局导航键
      navigatorKey: navigatorKey,
      // 设置初始路由
      initialRoute: '/',
      // 定义路由表
      routes: {
        '/': (context) => const MyHomePage(title: 'Flutter 与 iOS 通信示例'),
        '/second': (context) => const SecondPage(),
      },
    );
  }
  
  // 设置导航重置监听器
  void _setupNavigationResetListener() {
    const MethodChannel('com.example.navigation').setMethodCallHandler((call) async {
      if (call.method == 'resetNavigation') {
        print('📱 收到iOS重置导航请求');
        
        // 使用全局导航键重置到首页
        final navigator = navigatorKey.currentState;
        if (navigator != null) {
          // 清空所有路由，回到首页
          navigator.popUntil((route) => route.isFirst);
          print('✅ Flutter导航已重置到首页');
        }
        
        return {'status': 'success'};
      }
      return null;
    });
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  // ========== MethodChannel 方法通道 ==========
  // 用途：用于方法调用，支持双向通信（调用-响应模式）
  // 特点：一次调用一次响应，适合请求-响应场景
  static const MethodChannel methodChannel = MethodChannel('com.example.methodChannel');

  // ========== EventChannel 事件通道 ==========
  // 用途：用于数据流传输，单向通信（Native -> Flutter）
  // 特点：持续发送数据流，适合监听持续变化的数据（如传感器数据、位置更新等）
  static const EventChannel eventChannel = EventChannel('com.example.eventChannel');

  // ========== BasicMessageChannel 基础消息通道 ==========
  // 用途：用于传递字符串和半结构化信息，支持双向通信
  // 特点：可以持续双向传递消息，灵活性最高
  static const BasicMessageChannel<String> basicMessageChannel =
      BasicMessageChannel('com.example.basicMessageChannel', StringCodec());

  String _methodResult = '等待调用方法通道...';
  String _eventData = '等待接收事件流数据...';
  String _basicMessage = '等待接收基础消息...';

  @override
  void initState() {
    super.initState();
    _listenToEventChannel();
    _listenToBasicMessageChannel();
    _setupMethodChannelHandler(); // 设置方法处理器
  }

  // ========== MethodChannel 示例方法 ==========
  // 调用原生方法并获取返回值
  Future<void> _callMethodChannel() async {
    try {
      // 调用原生方法 'getNativeData'，传递参数
      final result = await methodChannel.invokeMethod(
        'getNativeData',
        {'message': 'Flutter请求数据', 'timestamp': DateTime.now().millisecondsSinceEpoch},
      );
      setState(() {
        _methodResult = '方法通道返回: $result';
      });
    } on PlatformException catch (e) {
      setState(() {
        _methodResult = '方法调用失败: ${e.message}';
      });
    }
  }

  // 设置MethodChannel的方法处理器，接收来自原生的调用
  void _setupMethodChannelHandler() {
    methodChannel.setMethodCallHandler((call) async {
      if (call.method == 'showMessage') {
        final String message = call.arguments['message'] ?? '无消息';
        setState(() {
          _methodResult = 'iOS主动调用: $message';
        });
        // 返回响应给iOS
        return {'status': 'success', 'receivedAt': DateTime.now().toString()};
      }
      return null;
    });
  }

  // ========== EventChannel 示例方法 ==========
  // 监听来自原生的事件流
  void _listenToEventChannel() {
    eventChannel.receiveBroadcastStream().listen(
      (dynamic event) {
        setState(() {
          _eventData = '事件通道接收: $event';
        });
      },
      onError: (dynamic error) {
        setState(() {
          _eventData = '事件通道错误: ${error.message}';
        });
      },
      onDone: () {
        setState(() {
          _eventData = '事件通道已关闭';
        });
      },
    );
  }

  // ========== BasicMessageChannel 示例方法 ==========
  // 监听来自原生的基础消息
  void _listenToBasicMessageChannel() {
    basicMessageChannel.setMessageHandler((String? message) async {
      setState(() {
        _basicMessage = '基础消息通道接收: $message';
      });
      // 可以返回响应消息
      return 'Flutter已收到消息: $message';
    });
  }

  // 通过BasicMessageChannel发送消息到原生
  Future<void> _sendBasicMessage() async {
    try {
      final String? reply = await basicMessageChannel.send('Flutter发送的消息: ${DateTime.now()}');
      setState(() {
        _basicMessage = '基础消息通道响应: $reply';
      });
    } catch (e) {
      setState(() {
        _basicMessage = '发送失败: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // MethodChannel 部分
            _buildSectionTitle('1. MethodChannel（方法通道）'),
            _buildInfoCard(
              '用于方法调用，支持双向通信\n适合：请求-响应模式',
              Colors.blue,
            ),
            Text(_methodResult, style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _callMethodChannel,
              child: const Text('调用原生方法'),
            ),
            const SizedBox(height: 30),

            // EventChannel 部分
            _buildSectionTitle('2. EventChannel（事件通道）'),
            _buildInfoCard(
              '用于数据流传输，单向通信（Native → Flutter）\n适合：持续监听数据变化',
              Colors.green,
            ),
            Text(_eventData, style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 10),
            const Text(
              '💡 事件流自动监听中...',
              style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 30),

            // BasicMessageChannel 部分
            _buildSectionTitle('3. BasicMessageChannel（基础消息通道）'),
            _buildInfoCard(
              '用于传递消息，支持双向通信\n适合：灵活的消息传递',
              Colors.orange,
            ),
            Text(_basicMessage, style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _sendBasicMessage,
              child: const Text('发送基础消息到原生'),
            ),
            const SizedBox(height: 30),

            // 导航测试部分
            _buildSectionTitle('4. 导航测试（Navigation）'),
            _buildInfoCard(
              '演示Flutter多页面导航和返回原生\n测试从第二个页面直接返回iOS',
              Colors.purple,
            ),
            ElevatedButton(
              onPressed: () {
                // 跳转到Flutter的第二个页面
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SecondPage()),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
                foregroundColor: Colors.white,
              ),
              child: const Text('进入第二个页面'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildInfoCard(String info, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        info,
        style: TextStyle(fontSize: 12, color: color.withValues(alpha: 0.8)),
      ),
    );
  }
}


// ========== Flutter第二个页面 ==========
// 演示从Flutter深层页面直接返回iOS原生页面
class SecondPage extends StatelessWidget {
  const SecondPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Flutter 第二个页面'),
        backgroundColor: Colors.purple,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.layers,
                size: 80,
                color: Colors.purple,
              ),
              const SizedBox(height: 30),
              const Text(
                '这是 Flutter 的第二个页面',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              const Text(
                '当前导航栈: iOS → Flutter首页 → 第二个页面',
                style: TextStyle(fontSize: 14, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 50),
              
              // 方式1: 返回上一个Flutter页面（标准Flutter导航）
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    // 标准Flutter导航返回
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('返回Flutter首页（标准返回）'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // 方式2: 直接返回iOS原生页面（无动画，无闪动）
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    // 直接关闭Flutter视图，返回iOS原生
                    // animated: false 确保无闪动效果
                    await NavigationChannel.popToNative(animated: false);
                  },
                  icon: const Icon(Icons.close),
                  label: const Text('直接返回iOS（无动画）'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // 方式3: 直接返回iOS原生页面（带动画）
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    // 直接关闭Flutter视图，返回iOS原生（带动画）
                    await NavigationChannel.popToNative(animated: true);
                  },
                  icon: const Icon(Icons.close),
                  label: const Text('直接返回iOS（带动画）'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
              
              const SizedBox(height: 30),
              
              // 说明文字
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.purple.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.purple.withValues(alpha: 0.3)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '💡 三种返回方式的区别：',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      '1. 标准返回: 使用Flutter导航，回到Flutter首页',
                      style: TextStyle(fontSize: 12),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '2. 直接返回（无动画）: 立即关闭Flutter，无闪动 ⭐推荐',
                      style: TextStyle(fontSize: 12),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '3. 直接返回（带动画）: 平滑动画关闭Flutter',
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
