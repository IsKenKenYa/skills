# Kit 路由索引

本文件包含本 Skill 收录的全部 Kit 的功能路径映射。路径相对于 `hmos-sdk-basic-skill/` 目录。

使用方式：当用户提到某个 Kit 名称或功能需求时，在下方表格中查找对应的 Kit 目录和功能子路径。

## 目录

- [应用框架](#应用框架)
- [应用服务](#应用服务)
- [AI](#ai)
- [图形](#图形)
- [媒体](#媒体)
- [系统](#系统)
  - [系统 - 安全](#系统---安全)
  - [系统 - 调测调优](#系统---调测调优)
  - [系统 - 基础功能](#系统---基础功能)
  - [系统 - 网络](#系统---网络)
  - [系统 - 硬件](#系统---硬件)
- [功能路由速查](#功能路由速查)

## 应用框架

| Kit | 功能模块 | 路径 |
|-----|---------|------|
| ArkData | 应用数据持久化路由（用户首选项/键值型数据库/关系型数据库）、标准化数据通路数据共享 | `arkdata/` |
| Background Tasks Kit | 长时任务（11 种后台任务类型申请/管理/取消） | `background-tasks-kit/` |
| Content Embed Kit | OE 客户端应用开发（文档嵌入/协同编辑）、OE 服务端应用开发（Extension 回调/文档快照/编辑操作） | `content-embed-kit/` |
| Data Augmentation Kit | 智慧化数据检索（倒排/向量检索）、知识加工、端侧问答模型、RAG 知识问答（流式问答/思考过程/参考来源/用户反馈） | `data-augmentation-kit/` |
| IPC Kit | IPC 与 RPC 通信开发（ArkTS）、IPC 与 RPC 通信开发（C/C++） | `ipc-kit/` |
| Localization Kit | 应用国际化（字符处理/数字度量衡/时区夏令时/日历历法/语言用户偏好）、应用本地化（多语言适配/多语言资源配置） | `localization-kit/` |
| IME Kit | 输入法应用沉浸模式（前台应用与输入法沉浸式体验通信） | `ime-kit/` |
| UI Design Kit | 设置页签栏的悬浮样式（HdsTabs）、沉浸光感材质效果（HDS 导航/底部页签） | `ui-design-kit/` |

## 应用服务

| Kit | 功能模块 | 路径 |
|-----|---------|------|
| Account Kit | 未成年人模式（开启/状态查询与订阅/关闭应用/关闭系统/凭据验证） | `account-kit/` |
| AppGallery Kit | 应用市场推荐（详情页/快捷方式/元服务卡片）、应用归因服务（归因登记/回传验签） | `appgallery-kit/` |
| App Linking Kit | 通过直达应用市场能力跳转至应用市场下载详情页 | `app-linking-kit/` |
| Calendar Kit | 日历账户管理（创建/查询/更新/删除）、日程管理（创建/查询/更新/删除/提醒/重复规则） | `calendar-kit/` |
| Call Service Kit | 来电场景（接听/拒接/挂断/静音）、去电场景（拨号/接通/静音/挂断） | `call-service-kit/` |
| Contacts Kit | 使用 picker 管理联系人（新建联系人/保存至已有联系人） | `contacts-kit/` |
| Enterprise Space Kit | 文件外发管控（空间互传策略/审批流程）、企业数字空间管理（工作空间生命周期/配置/进程访问限制/事件订阅/账号认证/深度冻结豁免） | `enterprise-space-kit/` |
| File Manager Service Kit | 文件管理服务（获取文件图标/解析文件快捷方式/删除文件到回收站） | `file-manager-service-kit/` |
| Game Controller Kit | 监听游戏手柄的轴和按键事件、监听设备上下线 | `game-controller-kit/` |
| Game Service Kit | 游戏场景感知（游戏信息上报/设备状态订阅）、华为账号登录（联合登录/玩家信息核验/合规校验） | `game-service-kit/` |
| Health Service Kit | 锻炼记录管理、健康记录管理、管理用户授权、读取运动健康采样数据、实时三环数据读取 | `health-service-kit/` |
| Location Kit | 获取设备位置信息、正地理编码与逆地理编码、地理围栏开发指导（端侧 GNSS/云侧） | `location-kit/` |
| Map Kit | 创建地图（显示地图/显示我的位置/切换地图类型）、地图 Picker（地点详情展示/地点选取/区划选择） | `map-kit/` |
| PDF Kit | pdfService PDF 文档编辑处理（打开保存/加密/书签/水印/页眉页脚/页面增删/批注/转图片）、PdfView 预览组件（预览效果/批注/搜索/缩略图） | `pdf-kit/` |
| Preview Kit | 文件打开加速（预加载回调/文件扫描回调/动态参数配置） | `preview-kit/` |
| Reader Kit | 书籍内容排版（构建阅读器/修改阅读设置）、书籍内容解析（获取书籍信息/获取目录列表） | `reader-kit/` |
| Scenario Fusion Kit | 通过 API 获取系统信息属性、通过 API 获取系统设置属性、快速验证手机号 Button | `scenario-fusion-kit/` |
| Screen Time Guard Kit | 应用访问限制（设置/解除）、守护策略管理（创建/启动/停止/删除/查询/修改）、拦截页跳转至管控应用 | `screen-time-guard-kit/` |
| Wallet Kit | 数字车钥匙（云侧准备/开通/车控）、交通卡（开通/充值/更新/删卡） | `wallet-kit/` |
| Weather Service Kit | 获取天气数据（实况/预警/预报/逐小时/分钟级降水/天气指数/潮汐） | `weather-service-kit/` |

## AI

| Kit | 功能模块 | 路径 |
|-----|---------|------|
| Agent Framework Kit | 通过 AgentAbilityExtension 实现 A2A 协议通信服务端、通过 Function 组件拉起智能体 | `agent-framework-kit/` |
| Core Speech Kit | 文本转语音、语音识别 | `core-speech-kit/` |
| Core Vision Kit | 主体分割、人脸检测、通用文字识别（OCR） | `core-vision-kit/` |
| Intents Kit | 习惯推荐接入方案（意图注册/端侧意图共享/端侧意图调用） | `intents-kit/` |
| MindSpore Lite Kit | 使用 MindSpore Lite 实现图像分类（C/C++） | `mindspore-lite-kit/` |
| Natural Language Kit | 实体抽取（时间/地点/邮箱/航班号/人名/电话/网址/验证码/证件号）、分词 | `natural-language-kit/` |
| Neural Network Runtime Kit | Neural Network Runtime 对接 AI 推理框架（模型构造/编译/执行推理） | `neural-network-runtime-kit/` |
| Speech Kit | AI 字幕控件（语音实时转文本/翻译）、TextReader 朗读控件（文本转语音朗读） | `speech-kit/` |
| Vision Kit | 文档扫描、人脸活体检测、卡证识别、AI 识图 | `vision-kit/` |

## 图形

| Kit | 功能模块 | 路径 |
|-----|---------|------|
| AR Engine | 人体跟踪与骨骼关键点识别、人脸跟踪、高精几何重建（立方体体积测量）、运动跟踪（获取设备位姿） | `ar-engine/` |
| ArkGraphics 2D | 可变帧率绘制能力（动画/XComponent/DisplaySync/NativeDisplaySoloist）、图形缓冲区（NativeBuffer/NativeWindow/NativeImage/NativeFence）、添加图像效果（C/C++ 滤镜） | `arkgraphics-2d/` |
| ArkGraphics 3D | 资源创建与使用（着色器/图片贴图/材质/环境资源/场景搭建） | `arkgraphics-3d/` |
| Graphics Accelerate Kit | extension 系统托管下载、游戏启动加速、超帧外插模式（OpenGL ES）、超帧内插模式（OpenGL ES） | `graphics-accelerate-kit/` |
| Spatial Recon Kit | 重建三维场景（C/C++）、添加滤镜效果、加载 3DGS 模型 | `spatial-recon-kit/` |
| XEngine Kit | 空域 GPU 超分、空域 AI 超分、时域 AI 超分 | `xengine-kit/` |

## 媒体

| Kit | 功能模块 | 路径 |
|-----|---------|------|
| Audio Kit | 音频编创（空间渲染/离线编辑/实时预览）、音频焦点和会话管理 | `audio-kit/` |
| AVCodec Kit | Audio Vivid 编解码与播放、HDR Vivid 视频编解码（播放/录制/转 SDR）、视频解码 | `avcodec-kit/` |
| AVSession Kit | 分布式媒体会话（扩展屏投播/跨设备投播/通话设备切换） | `avsession-kit/` |
| Camera Kit | 多摄同开、分段式拍照、双路预览、HDR Vivid 相机拍照、HDR Vivid 相机录像、微距能力设置 | `camera-kit/` |
| DRM Kit | 数字版权保护（C/C++）、基于 AVCodec 播放 DRM 节目 | `drm-kit/` |
| Image Kit | 图片解码（基础/多图/RAW/区域下采样/内存优化）、图片编辑与处理（PixelMap 变换/位图操作/Exif/滤镜/HDR/色彩空间/缩放/元数据） | `image-kit/` |
| Media Kit | 使用 AVPlayer 播放音视频（音频/视频/流媒体/字幕/SoundPool）、使用 AVTranscoder 实现视频转码 | `media-kit/` |
| Media Library Kit | 动态照片访问管理与播放、使用 PhotoViewPicker 选择媒体库资源 | `media-library-kit/` |
| Ringtone Kit | 设置铃声（来电/短信/通知/闹钟） | `ringtone-kit/` |

## 系统

### 系统 - 安全

| Kit | 功能模块 | 路径 |
|-----|---------|------|
| Asset Store Kit | 关键资产存储管理（新增/查询/更新/删除/批量操作/群组管理/同步/用户认证查询） | `asset-store-kit/` |
| Confidential Space Kit | 运行数据应用处理数据（机密空间加载 DA/.so/双向通信） | `confidential-space-kit/` |
| Crypto Architecture Kit | 使用 ECDSA 密钥对签名验签、使用 RSA 密钥对（PKCS1 模式）签名验签 | `crypto-architecture-kit/` |
| Data Protection Kit | 数据防泄漏服务开发指导（ArkTS）、数据防泄漏服务开发指导（C/C++） | `data-protection-kit/` |
| Device Certificate Kit | 证书对象的创建解析和校验、证书链在线校验证书吊销状态 | `device-certificate-kit/` |
| Device Security Kit | 反诈选择器（诈骗应用/消息/通话记录）、超级隐私模式（状态查询/策略查询/状态订阅/策略订阅） | `device-security-kit/` |
| Enterprise Data Guard Kit | 文件分级管控（文件属性标签/文件扫描/安全管控策略/应用列表管理/HDC 鉴权/KIA 文件管理） | `enterprise-data-guard-kit/` |
| Enterprise Threat Protection Kit | 病毒检测与处置（开发准备/应用目录扫描/文件隔离/隔离删除/隔离恢复/隔离查询/威胁进程终止/打开文件） | `enterprise-threat-protection-kit/` |
| Online Authentication Kit | 免密身份认证（FIDO/IFAA/SOTER） | `online-authentication-kit/` |
| Universal Keystore Kit | 加解密（ArkTS）、签名/验签（本地密钥 ArkTS+C/C++/Ukey） | `universal-keystore-kit/` |
| User Authentication Kit | 发起认证（人脸/指纹/锁屏口令）、感知和调整认证过程 | `user-authentication-kit/` |

### 系统 - 调测调优

| Kit | 功能模块 | 路径 |
|-----|---------|------|
| Linx Kit | 启用热点加速（线程热点代码行为记录与重放） | `linx-kit/` |

### 系统 - 基础功能

| Kit | 功能模块 | 路径 |
|-----|---------|------|
| Desktop Extension Kit | 应用接入快捷栏（菜单分组/窗口分组管理）、应用接入状态栏（图标/弹窗/右键菜单） | `desktop-extension-kit/` |
| FAST Kit | DSP 向量计算 | `fast-kit/` |
| Function Flow Runtime Kit | 并发队列（C）、串行队列与同步原语（C） | `function-flow-runtime-kit/` |
| Input Kit | 输入设备管理（热插拔监听/设备信息查询/键盘类型判断）、鼠标光标开发（显示隐藏/样式设置/自定义光标） | `input-kit/` |
| Kernel Enhance Kit | Purgeable 内存管理、QoS 开发指导（线程优先级设置） | `kernel-enhance-kit/` |
| MDM Kit | EnterpriseAdminExtensionAbility 开发（设备管理激活/去激活/应用安装卸载通知） | `mdm-kit/` |

### 系统 - 网络

| Kit | 功能模块 | 路径 |
|-----|---------|------|
| Accessory Kit | 配件接入（设备关联唤醒/系统服务关联/按需调度/安全授信管理） | `accessory-kit/` |
| Connectivity Kit | 低功耗蓝牙（BLE 扫描/广播/GATT 连接）、传统蓝牙（设备发现/配对/SPP 数据传输/设置）、星闪数据传输、星闪设备发现、NFC 标签读写、WLAN（扫描/STA 连接/P2P） | `connectivity-kit/` |
| Distributed Service Kit | 跨设备连接 UIAbility（多端协同/跨设备数据传输）、分布式设备管理（设备发现/绑定/查询/监听） | `distributed-service-kit/` |
| Network Kit | 管理网络连接（ArkTS）、管理网络连接（C/C++）、Socket 连接（TCP/UDP/Multicast/LocalSocket/TLS） | `network-kit/` |
| Remote Communication Kit | 使用 HTTP 协议进行网络通信（请求发送/流式传输/HTTP 定制/文件上传下载） | `remote-communication-kit/` |
| Telephony Kit | 拨打电话（跳转拨号界面）、短信服务（跳转编辑/发送短信/SIM 卡信息） | `telephony-kit/` |

### 系统 - 硬件

| Kit | 功能模块 | 路径 |
|-----|---------|------|
| Car Kit | 导航流转至车机（碰一碰/上车自动/车内自动）、下车步行导航流转 | `car-kit/` |
| Driver Development Kit | 开发无 UI 界面基础驱动、开发带 UI 界面基础驱动 | `driver-development-kit/` |
| Mechanic Kit | 目标拍摄跟踪（机械体设备人脸/物体自动跟踪） | `mechanic-kit/` |
| Multimodal Awareness Kit | 获取用户动作（操作手/握持手状态感知） | `multimodal-awareness-kit/` |
| Sensor Service Kit | 传感器开发指导、振动开发 | `sensor-service-kit/` |
| Service Support Kit | 设备硬件一致性检测（屏幕/电池/主板正品校验） | `service-support-kit/` |
| Wear Engine Kit | 穿戴设备应用间消息通信（P2P 消息/文件传输）、已连接对端设备查询 | `wear-engine-kit/` |

---

## 功能路由速查

当用户描述功能需求但未提及 Kit 名称时，按以下映射定位：

| 用户需求关键词 | 推荐 Kit |
|-------------|---------|
| 未成年人模式、未成年人保护、家长控制 | Account Kit |
| 应用市场推荐、应用详情页、快捷方式、元服务卡片 | AppGallery Kit |
| 应用归因、归因登记、转化事件、归因验签 | AppGallery Kit |
| 应用市场跳转、应用下载页 | App Linking Kit |
| 日历账户、日程管理、日程提醒 | Calendar Kit |
| 通话、来电、去电、VoIP | Call Service Kit |
| 联系人、新建联系人、picker | Contacts Kit |
| 企业空间、文件外发、工作空间管理 | Enterprise Space Kit |
| 文件图标、文件快捷方式、回收站 | File Manager Service Kit |
| 游戏手柄、游戏控制器、设备上下线 | Game Controller Kit |
| 游戏场景感知、游戏登录、华为账号登录 | Game Service Kit |
| 运动健康、锻炼记录、健康记录、三环数据、采样数据 | Health Service Kit |
| 定位、获取位置、地理编码、地理围栏 | Location Kit |
| 地图、创建地图、地图类型、地图 Picker、地点详情、区划选择 | Map Kit |
| PDF 编辑、PDF 预览、pdfService、PdfView | PDF Kit |
| 文件打开加速、文件预加载 | Preview Kit |
| 电子书、阅读器、书籍排版、书籍解析 | Reader Kit |
| 系统信息、系统设置、手机号验证 | Scenario Fusion Kit |
| 屏幕时间守护、应用访问限制、守护策略 | Screen Time Guard Kit |
| 数字车钥匙、车钥匙开通 | Wallet Kit |
| 交通卡、充值、交通卡开通 | Wallet Kit |
| 天气、天气预报、实况天气 | Weather Service Kit |
| 智能体、A2A 协议、Agent、Function 组件 | Agent Framework Kit |
| 文本转语音、TTS、语音识别、语音转文字 | Core Speech Kit |
| 主体分割、人脸检测、OCR、文字识别 | Core Vision Kit |
| 意图框架、习惯推荐、意图注册、意图共享 | Intents Kit |
| MindSpore、图像分类、AI 推理、端侧模型 | MindSpore Lite Kit |
| 实体抽取、分词、自然语言处理 | Natural Language Kit |
| Neural Network、推理框架对接、模型编译 | Neural Network Runtime Kit |
| AI 字幕、语音转文本、TextReader、朗读 | Speech Kit |
| 文档扫描、活体检测、卡证识别、AI 识图 | Vision Kit |
| AR、人体跟踪、人脸跟踪、几何重建、运动跟踪、设备位姿 | AR Engine |
| 可变帧率、帧率控制、图形缓冲区、NativeBuffer、NativeWindow | ArkGraphics 2D |
| 图像效果、滤镜、EffectKit | ArkGraphics 2D |
| 3D 资源、着色器、材质、环境资源、3D 场景 | ArkGraphics 3D |
| 游戏加速、资源下载、超帧、内插、外插 | Graphics Accelerate Kit |
| 三维重建、3DGS、空间建模、3D 滤镜 | Spatial Recon Kit |
| GPU 超分、AI 超分、时域超分、空域超分 | XEngine Kit |
| 音频编创、空间渲染、音频焦点、音频会话 | Audio Kit |
| Audio Vivid、HDR Vivid、视频编解码、视频解码 | AVCodec Kit |
| 分布式媒体会话、扩展屏投播、跨设备投播 | AVSession Kit |
| 相机、多摄同开、分段式拍照、双路预览、HDR、微距 | Camera Kit |
| DRM、数字版权、版权保护 | DRM Kit |
| 图片解码、区域解码、下采样、图片编辑、图片处理、PixelMap、Exif、滤镜 | Image Kit |
| 音视频播放、AVPlayer、视频转码、AVTranscoder | Media Kit |
| 动态照片、MovingPhoto、媒体库资源、PhotoViewPicker | Media Library Kit |
| 铃声、来电铃声、闹钟铃声 | Ringtone Kit |
| 关键资产、Asset Store、资产存储、资产加密 | Asset Store Kit |
| 机密空间、数据应用、DA、可信执行 | Confidential Space Kit |
| 签名验签、ECDSA、RSA、PKCS1 | Crypto Architecture Kit |
| DLP、数据防泄漏、沙箱 | Data Protection Kit |
| 证书、X509、证书链、吊销状态 | Device Certificate Kit |
| 反诈、诈骗应用、诈骗消息、超级隐私模式 | Device Security Kit |
| 企业文件管控、文件分级、KIA 文件 | Enterprise Data Guard Kit |
| 病毒检测、文件隔离、威胁进程终止 | Enterprise Threat Protection Kit |
| 免密认证、FIDO、IFAA、SOTER、通行密钥 | Online Authentication Kit |
| HUKS、加解密、密钥管理、Ukey | Universal Keystore Kit |
| 用户认证、人脸认证、指纹认证、生物特征 | User Authentication Kit |
| 热点加速、Linx、线程优化 | Linx Kit |
| 桌面拓展、快捷栏、状态栏 | Desktop Extension Kit |
| DSP、向量计算、信号处理 | FAST Kit |
| 并发队列、串行队列、FFRT、同步原语 | Function Flow Runtime Kit |
| 输入设备、热插拔、鼠标光标 | Input Kit |
| Purgeable 内存、QoS、线程优先级 | Kernel Enhance Kit |
| MDM、企业设备管理、EnterpriseAdmin | MDM Kit |
| 配件接入、配件设备、华为分享生态 | Accessory Kit |
| 蓝牙、BLE、传统蓝牙、配对、GATT | Connectivity Kit |
| WLAN、Wi-Fi 扫描、P2P | Connectivity Kit |
| NFC、标签读写、HCE 卡模拟 | Connectivity Kit |
| 星闪、NearLink、星闪扫描、星闪数据传输 | Connectivity Kit |
| 跨设备、分布式设备、设备发现、设备绑定 | Distributed Service Kit |
| 网络连接、网络管理、Socket、TCP/UDP | Network Kit |
| HTTP 请求、网络通信、流式传输、文件上传下载 | Remote Communication Kit |
| 拨打电话、短信、SIM 卡 | Telephony Kit |
| 车机导航、导航流转、步行导航 | Car Kit |
| 驱动开发、DriverExtension、扩展外设 | Driver Development Kit |
| 机械体、目标跟踪、云台、拍摄跟踪 | Mechanic Kit |
| 多模态感知、操作手、握持手、动作识别 | Multimodal Awareness Kit |
| 传感器、加速度、计步、振动 | Sensor Service Kit |
| 设备硬件检测、正品检测、以旧换新 | Service Support Kit |
| 穿戴设备、Wear Engine、P2P 通信、对端设备查询 | Wear Engine Kit |
| 页签栏、悬浮样式、沉浸光感、HDS | UI Design Kit |
| 数据持久化、首选项、键值型数据库、关系型数据库、数据共享 | ArkData |
| 长时任务、后台任务、backgroundModes | Background Tasks Kit |
| 内容嵌入、OE 客户端、OE 服务端、文档嵌入 | Content Embed Kit |
| 数据检索、知识加工、RAG、端侧问答 | Data Augmentation Kit |
| IPC、RPC、进程间通信、跨设备通信 | IPC Kit |
| 国际化、本地化、多语言、i18n、时区、日历 | Localization Kit |
| 输入法、IME、沉浸模式 | IME Kit |
