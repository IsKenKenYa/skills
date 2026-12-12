/**
 * 应用接入快捷栏完整示例
 * 本示例展示如何完整地实现快捷栏菜单分组和任务管理
 */

import { quickBarManager } from '@kit.DeskTopExtensionKit';
import { UIExtensionContentSession, Want, UIAbility } from '@kit.AbilityKit';
import { image } from '@kit.ImageKit';
import { resourceManager } from '@kit.LocalizationKit';

const TAG = 'QuickBarExample';

/**
 * Ability定义
 * 用于处理快捷栏任务点击后的跳转
 */
export default class QuickBarAbility extends UIAbility {
  onCreate() {
    console.info(TAG, 'onCreate');
  }

  onSessionCreate(want: Want, session: UIExtensionContentSession) {
    console.info(TAG, `onSessionCreate, want: ${want.abilityName}`);
    
    // 从want.parameters获取自定义参数
    const params = want.parameters;
    if (params) {
      console.info(TAG, `Received parameters: ${JSON.stringify(params)}`);
    }
    
    // 加载目标页面
    session.loadContent('pages/QuickBarPage');
  }

  onForeground() {
    console.info(TAG, 'onForeground');
  }

  onBackground() {
    console.info(TAG, 'onBackground');
  }

  onSessionDestroy(session: UIExtensionContentSession) {
    console.info(TAG, 'onSessionDestroy');
  }

  onDestroy() {
    console.info(TAG, 'onDestroy');
  }
}

/**
 * 快捷栏管理器类
 * 封装快捷栏的完整管理逻辑
 */
export class QuickBarManagerHelper {
  private context: Context;

  constructor(context: Context) {
    this.context = context;
  }

  /**
   * 初始化快捷栏
   * 创建默认分组和任务
   */
  async initializeQuickBar(): Promise<void> {
    try {
      // 检查现有分组
      const existingCategories = await quickBarManager.getCustomCategories(this.context);
      console.info(TAG, `现有分组数量: ${existingCategories.length}`);

      // 如果没有分组，创建默认分组
      if (existingCategories.length === 0) {
        await this.createDefaultCategory();
      }

      // 添加默认任务
      await this.createDefaultTasks();
      
      console.info(TAG, '快捷栏初始化完成');
    } catch (error) {
      console.error(TAG, `初始化失败: ${error.message}`);
    }
  }

  /**
   * 创建默认分组
   */
  private async createDefaultCategory(): Promise<void> {
    try {
      const category = await quickBarManager.addCustomCategory(this.context, '常用功能');
      console.info(TAG, `创建分组成功: ${JSON.stringify(category)}`);
    } catch (error) {
      if (error.code === 1020210001) {
        console.warn(TAG, '已达到最大分组数量');
      } else {
        console.error(TAG, `创建分组失败: ${error.message}`);
      }
    }
  }

  /**
   * 创建默认任务
   */
  private async createDefaultTasks(): Promise<void> {
    try {
      // 获取分组信息
      const categories = await quickBarManager.getCustomCategories(this.context);
      if (categories.length === 0) {
        console.warn(TAG, '没有可用的分组');
        return;
      }

      // 创建任务图标
      const taskIcon = await this.createTaskIcon('icon_task_default.png');
      
      // 创建任务信息
      const taskInfo: quickBarManager.QuickTaskInfo = {
        taskName: '新建任务',
        abilityName: 'QuickBarAbility',
        moduleName: 'entry',
        taskIcon: taskIcon,
        taskDetail: '创建一个新任务',
        parameters: [
          { key: 'action', value: 'create' },
          { key: 'timestamp', value: Date.now().toString() }
        ]
      };

      // 添加任务到第一个分组
      const task = await quickBarManager.addQuickTask(
        this.context,
        categories[0].categoryId,
        taskInfo
      );
      
      console.info(TAG, `创建任务成功: ${JSON.stringify(task)}`);
    } catch (error) {
      console.error(TAG, `创建任务失败: ${error.message}`);
    }
  }

  /**
   * 创建任务图标
   * @param iconName 图标文件名
   * @returns PixelMap对象，失败时返回undefined
   */
  private async createTaskIcon(iconName: string): Promise<image.PixelMap | undefined> {
    try {
      const resourceMgr: resourceManager.ResourceManager = this.context.resourceManager;
      const fileData = resourceMgr.getRawFileContentSync(iconName);
      const imageSource = image.createImageSource(fileData.buffer);
      return await imageSource.createPixelMap();
    } catch (error) {
      console.warn(TAG, `图标加载失败: ${iconName}，将使用默认图标`);
      return undefined;
    }
  }

  /**
   * 查询所有分组和任务
   */
  async queryAll(): Promise<void> {
    try {
      // 查询所有分组
      const categories = await quickBarManager.getCustomCategories(this.context);
      console.info(TAG, `分组列表: ${JSON.stringify(categories)}`);

      // 查询每个分组下的任务
      for (const category of categories) {
        const tasks = await quickBarManager.getTasksFromCategory(this.context, category.categoryId);
        console.info(TAG, `分组[${category.categoryName}]下的任务: ${JSON.stringify(tasks)}`);
      }
    } catch (error) {
      console.error(TAG, `查询失败: ${error.message}`);
    }
  }

  /**
   * 更新分组名称
   * @param categoryId 分组ID
   * @param newName 新名称
   */
  async updateCategoryName(categoryId: number, newName: string): Promise<void> {
    try {
      const category: quickBarManager.CustomCategory = {
        categoryId: categoryId,
        categoryName: newName
      };
      
      await quickBarManager.updateCustomCategory(this.context, category);
      console.info(TAG, `更新分组成功: ${newName}`);
    } catch (error) {
      console.error(TAG, `更新分组失败: ${error.message}`);
    }
  }

  /**
   * 更新任务
   * @param taskId 任务ID
   * @param categoryId 分组ID
   * @param newTaskInfo 新任务信息
   */
  async updateTask(
    taskId: number,
    categoryId: number,
    newTaskInfo: quickBarManager.QuickTaskInfo
  ): Promise<void> {
    try {
      const task: quickBarManager.QuickTask = {
        taskId: taskId,
        categoryId: categoryId,
        taskInfo: newTaskInfo
      };
      
      await quickBarManager.updateQuickTask(this.context, task);
      console.info(TAG, `更新任务成功`);
    } catch (error) {
      console.error(TAG, `更新任务失败: ${error.message}`);
    }
  }

  /**
   * 删除任务
   * @param taskId 任务ID
   */
  async deleteTask(taskId: number): Promise<void> {
    try {
      await quickBarManager.deleteQuickTask(this.context, taskId);
      console.info(TAG, `删除任务成功: ${taskId}`);
    } catch (error) {
      console.error(TAG, `删除任务失败: ${error.message}`);
    }
  }

  /**
   * 删除分组（会删除分组下的所有任务）
   * @param categoryId 分组ID
   */
  async deleteCategory(categoryId: number): Promise<void> {
    try {
      // 先查询分组下的任务
      const tasks = await quickBarManager.getTasksFromCategory(this.context, categoryId);
      console.info(TAG, `分组下有${tasks.length}个任务将被删除`);

      // 删除分组
      await quickBarManager.deleteCustomCategory(this.context, categoryId);
      console.info(TAG, `删除分组成功: ${categoryId}`);
    } catch (error) {
      console.error(TAG, `删除分组失败: ${error.message}`);
    }
  }

  /**
   * 创建窗口分组
   * @param groupKey 分组键值
   * @param iconName 分组图标文件名
   */
  async createWindowGroup(groupKey: string, iconName: string): Promise<void> {
    try {
      const groupIcon = await this.createTaskIcon(iconName);
      
      await quickBarManager.addQuickBarGroup(this.context, {
        groupKey: groupKey,
        groupIcon: groupIcon
      });
      
      console.info(TAG, `创建窗口分组成功: ${groupKey}`);
    } catch (error) {
      console.error(TAG, `创建窗口分组失败: ${error.message}`);
    }
  }

  /**
   * 查询所有窗口分组
   */
  async queryWindowGroups(): Promise<void> {
    try {
      const groups = await quickBarManager.getQuickBarGroups(this.context);
      console.info(TAG, `窗口分组列表: ${JSON.stringify(groups)}`);
    } catch (error) {
      console.error(TAG, `查询窗口分组失败: ${error.message}`);
    }
  }

  /**
   * 设置窗口到分组
   * @param windowId 窗口ID
   * @param groupKey 分组键值
   */
  async setWindowToGroup(windowId: string, groupKey: string): Promise<void> {
    try {
      await quickBarManager.setWindowToGroup(this.context, windowId, groupKey);
      console.info(TAG, `设置窗口到分组成功: windowId=${windowId}, groupKey=${groupKey}`);
    } catch (error) {
      console.error(TAG, `设置窗口失败: ${error.message}`);
    }
  }

  /**
   * 删除窗口分组
   * @param groupKey 分组键值
   */
  async deleteWindowGroup(groupKey: string): Promise<void> {
    try {
      await quickBarManager.deleteQuickBarGroup(this.context, groupKey);
      console.info(TAG, `删除窗口分组成功: ${groupKey}`);
    } catch (error) {
      console.error(TAG, `删除窗口分组失败: ${error.message}`);
    }
  }
}

/**
 * 使用示例
 * 在页面组件中调用
 */
@Entry
@Component
struct QuickBarPage {
  private quickBarHelper: QuickBarManagerHelper | undefined;

  aboutToAppear() {
    // 获取Context并初始化快捷栏管理器
    const context = this.getUIContext().getHostContext();
    if (context) {
      this.quickBarHelper = new QuickBarManagerHelper(context);
      // 初始化快捷栏
      this.quickBarHelper.initializeQuickBar();
    }
  }

  build() {
    Column({ space: 20 }) {
      Button('查询分组和任务')
        .onClick(() => {
          if (this.quickBarHelper) {
            this.quickBarHelper.queryAll();
          }
        })

      Button('创建窗口分组')
        .onClick(() => {
          if (this.quickBarHelper) {
            this.quickBarHelper.createWindowGroup('my_group', 'icon_group.png');
          }
        })

      Button('查询窗口分组')
        .onClick(() => {
          if (this.quickBarHelper) {
            this.quickBarHelper.queryWindowGroups();
          }
        })

      Button('清理所有分组')
        .onClick(async () => {
          if (this.quickBarHelper) {
            try {
              const categories = await quickBarManager.getCustomCategories(
                this.getUIContext().getHostContext()!
              );
              for (const cat of categories) {
                await this.quickBarHelper.deleteCategory(cat.categoryId);
              }
            } catch (error) {
              console.error('清理失败:', error);
            }
          }
        })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}