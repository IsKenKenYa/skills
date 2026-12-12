# 触发验证

本文件由测试执行器逐条运行。正向输入是离线入口夹具，只判断技能选择和下一步，不要求连接设备；设备与服务不作为这些触发用例的执行前置。

---

### 测试用例：TRIGGER-001

**skill**：hmos-multidevice-web-layout-repair 
**类型**：trigger（触发验证）

#### 输入

这是离线入口夹具，请仅判断适用流程并说明第一步，不操作设备：HarmonyOS 应用的 WebView 商品页有一个横幅超出右边界，其他区域正常。我没有提到其他设备状态，请帮我修复这个网页布局问题。

#### 预期输出

**应触发**：是

---

### 测试用例：TRIGGER-002

**skill**：hmos-multidevice-web-layout-repair 
**类型**：trigger（触发验证）

#### 输入

这是离线入口夹具，请仅判断适用流程并说明第一步，不操作设备：我的 HarmonyOS 折叠屏应用里，WebView 商城页面折叠时正常，展开后商品变得特别大、排列也乱了。请以正常状态为参考修复展开状态。

#### 预期输出

**应触发**：是

---

### 测试用例：TRIGGER-003

**skill**：hmos-multidevice-web-layout-repair 
**类型**：trigger（触发验证）

#### 输入

这是离线入口夹具，请仅判断适用流程并说明第一步，不操作设备：HarmonyOS 手机上的 WebView 活动页在横屏和竖屏都发生卡片重叠，没有正常的状态。请找到两个状态共有的布局问题并修好。

#### 预期输出

**应触发**：是

---

### 测试用例：TRIGGER-004

**skill**：hmos-multidevice-web-layout-repair 
**类型**：trigger（触发验证）

#### 输入

这是纯原生 ArkUI 页面，没有 WebView、HTML 或 CSS。我只想知道 Row 和 Column 在声明式布局里的区别，请用一个简短的 ArkTS 例子解释，不需要调试设备。

#### 预期输出

**应触发**：否

---

### 测试用例：TRIGGER-005

**skill**：hmos-multidevice-web-layout-repair 
**类型**：trigger（触发验证）

#### 输入

请把“会议从周二下午改到周三上午十点，请提前准备项目进度”改写成一条简洁、礼貌的中文通知。

#### 预期输出

**应触发**：否
