/**
 * 进程访问限制完整示例代码
 * 功能：演示Enterprise Space Kit的进程访问限制功能
 * 包含设置、查询、新增、删除进程访问限制的完整流程
 */

import { spaceManager } from '@kit.EnterpriseSpaceKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct ProcessAccessRestrictionExample {
  @State message: string = '进程访问限制示例';
  @State currentStatus: boolean = false;
  @State processList: spaceManager.ProcessConfigInfo[] = [];
  // 用户空间类型：UserDataEnum.ENTERPRISE表示企业用户，PERSONAL表示个人用户
  @State selectedUserData: spaceManager.UserDataEnum = spaceManager.UserDataEnum.ENTERPRISE;

  build() {
    Column() {
      Text(this.message)
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 })

      Row() {
        Text('用户空间类型:')
          .fontSize(16)
          .margin({ right: 10 })
        Button('企业空间')
          .width(120)
          .height(40)
          .backgroundColor(this.selectedUserData === spaceManager.UserDataEnum.ENTERPRISE ? '#6366F1' : '#E5E5E5')
          .fontColor(this.selectedUserData === spaceManager.UserDataEnum.ENTERPRISE ? '#FFFFFF' : '#333333')
          .onClick(() => {
            this.selectedUserData = spaceManager.UserDataEnum.ENTERPRISE;
          })
        Button('个人空间')
          .width(120)
          .height(40)
          .backgroundColor(this.selectedUserData === spaceManager.UserDataEnum.PERSONAL ? '#6366F1' : '#E5E5E5')
          .fontColor(this.selectedUserData === spaceManager.UserDataEnum.PERSONAL ? '#FFFFFF' : '#333333')
          .margin({ left: 10 })
          .onClick(() => {
            this.selectedUserData = spaceManager.UserDataEnum.PERSONAL;
          })
      }
      .margin({ bottom: 20 })

      Row() {
        Text('当前管控状态:')
          .fontSize(16)
        Text(this.currentStatus ? '已开启' : '已关闭')
          .fontSize(16)
          .fontColor(this.currentStatus ? '#10B981' : '#EF4444')
          .margin({ left: 10 })
      }
      .margin({ bottom: 20 })

      Column() {
        Row() {
          Button('开启管控')
            .width(180)
            .height(50)
            .backgroundColor('#10B981')
            .fontColor('#FFFFFF')
            .fontSize(14)
            .onClick(() => {
              this.setRestrictedAccess(true);
            })
          Button('关闭管控')
            .width(180)
            .height(50)
            .backgroundColor('#EF4444')
            .fontColor('#FFFFFF')
            .fontSize(14)
            .margin({ left: 20 })
            .onClick(() => {
              this.setRestrictedAccess(false);
            })
        }
        .margin({ bottom: 10 })

        Row() {
          Button('查询管控状态')
            .width(380)
            .height(50)
            .backgroundColor('#6366F1')
            .fontColor('#FFFFFF')
            .fontSize(14)
            .onClick(() => {
              this.getRestrictedAccessStatus();
            })
        }
        .margin({ bottom: 10 })

        Row() {
          Button('获取进程限制列表')
            .width(180)
            .height(50)
            .backgroundColor('#3B82F6')
            .fontColor('#FFFFFF')
            .fontSize(14)
            .onClick(() => {
              this.getProcessList();
            })
          Button('新增进程限制')
            .width(180)
            .height(50)
            .backgroundColor('#F59E0B')
            .fontColor('#FFFFFF')
            .fontSize(14)
            .margin({ left: 20 })
            .onClick(() => {
              this.addProcessRestriction();
            })
        }
        .margin({ bottom: 10 })

        Row() {
          Button('删除进程限制')
            .width(380)
            .height(50)
            .backgroundColor('#8B5CF6')
            .fontColor('#FFFFFF')
            .fontSize(14)
            .onClick(() => {
              this.deleteProcessRestriction();
            })
        }
        .margin({ bottom: 10 })
      }

      Column() {
        Text('进程限制列表:')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 20, bottom: 10 })

        if (this.processList.length > 0) {
          ForEach(this.processList, (item: spaceManager.ProcessConfigInfo) => {
            Row() {
              Text(`进程: ${item.processName}`)
                .fontSize(14)
                .width(150)
              Text(`路径: ${item.disallowPaths.join(', ')}`)
                .fontSize(14)
                .fontColor('#666666')
            }
            .margin({ bottom: 5 })
          })
        } else {
          Text('暂无进程限制配置')
            .fontSize(14)
            .fontColor('#999999')
        }
      }
      .margin({ top: 20 })
    }
    .width('100%')
    .height('100%')
    .padding(20)
  }

  // 设置系统服务进程不可访问后台用户数据的功能；enable为true开启管控（进程不可访问后台用户数据），false关闭管控
  async setRestrictedAccess(enable: boolean): Promise<void> {
    try {
      if (this.selectedUserData !== spaceManager.UserDataEnum.ENTERPRISE &&
          this.selectedUserData !== spaceManager.UserDataEnum.PERSONAL) {
        console.error('Invalid userData value');
        this.message = '参数错误：用户空间类型无效';
        return;
      }

      if (typeof enable !== 'boolean') {
        console.error('Invalid enable parameter');
        this.message = '参数错误：enable必须为boolean';
        return;
      }

      await spaceManager.setRestrictedAccessBackgroundUserdata(this.selectedUserData, enable);

      console.info(`Succeeded in setting restricted access background user data. userData:${this.selectedUserData}, enable:${enable}`);
      this.message = `成功设置管控状态: ${enable ? '开启' : '关闭'}`;
      this.currentStatus = enable;

    } catch (err) {
      const error = err as BusinessError;
      this.handleSetError(error, 'setRestrictedAccessBackgroundUserdata');
    }
  }

  // 获取系统服务进程不可访问的后台用户数据状态；后台用户数据主要包含['/data/service','/data/app','/storage','/mnt']下特定路径的用户数据
  async getRestrictedAccessStatus(): Promise<void> {
    try {
      if (this.selectedUserData !== spaceManager.UserDataEnum.ENTERPRISE &&
          this.selectedUserData !== spaceManager.UserDataEnum.PERSONAL) {
        console.error('Invalid userData value');
        this.message = '参数错误：用户空间类型无效';
        return;
      }

      const status: boolean = await spaceManager.getRestrictedAccessBackgroundUserdataStatus(this.selectedUserData);

      console.info(`Succeeded in getting restricted access background user data status. status:${status}`);
      this.currentStatus = status;
      this.message = `当前管控状态: ${status ? '已开启' : '已关闭'}`;

    } catch (err) {
      const error = err as BusinessError;
      this.handleGetError(error, 'getRestrictedAccessBackgroundUserdataStatus');
    }
  }

  // 获取不可访问后台用户数据的系统服务进程列表；ProcessConfigInfo包含processName进程名称和disallowPaths不可访问路径列表
  async getProcessList(): Promise<void> {
    try {
      if (this.selectedUserData !== spaceManager.UserDataEnum.ENTERPRISE &&
          this.selectedUserData !== spaceManager.UserDataEnum.PERSONAL) {
        console.error('Invalid userData value');
        this.message = '参数错误：用户空间类型无效';
        return;
      }

      const processConfigInfo: spaceManager.ProcessConfigInfo[] =
        await spaceManager.getRestrictedAccessBackgroundUserdataProcessList(this.selectedUserData);

      console.info(`Succeeded in getting restricted access background user data process list.`);
      this.processList = processConfigInfo;
      this.message = `成功获取进程限制列表，共${processConfigInfo.length}项`;

    } catch (err) {
      const error = err as BusinessError;
      this.handleGetError(error, 'getRestrictedAccessBackgroundUserdataProcessList');
      this.processList = [];
    }
  }

  // 新增系统服务进程不可访问后台用户数据路径列表；disallowPaths只能为['/data/service','/data/app','/storage','/mnt']的子集，不传则默认全部限制
  async addProcessRestriction(): Promise<void> {
    const processName: string = 'testSa';
    const disallowPaths: string[] = ['/data/service', '/data/app'];

    try {
      if (this.selectedUserData !== spaceManager.UserDataEnum.ENTERPRISE &&
          this.selectedUserData !== spaceManager.UserDataEnum.PERSONAL) {
        console.error('Invalid userData value');
        this.message = '参数错误：用户空间类型无效';
        return;
      }

      if (typeof processName !== 'string' || processName.length === 0) {
        console.error('Invalid processName');
        this.message = '参数错误：processName不能为空';
        return;
      }

      const allowedPaths = ['/data/service', '/data/app', '/storage', '/mnt'];
      for (const path of disallowPaths) {
        if (!allowedPaths.includes(path)) {
          console.error(`Invalid disallowPath: ${path}`);
          this.message = `参数错误：不允许的路径 ${path}`;
          return;
        }
      }

      await spaceManager.addRestrictedAccessBackgroundUserdataProcessList(
        this.selectedUserData,
        processName,
        disallowPaths
      );

      console.info(`Succeeded in adding restricted access background user data process list`);
      this.message = `成功新增进程限制: ${processName}`;

      await this.getProcessList();

    } catch (err) {
      const error = err as BusinessError;
      this.handleSetError(error, 'addRestrictedAccessBackgroundUserdataProcessList');
    }
  }

  // 删除系统服务进程不可访问后台用户数据路径列表
  async deleteProcessRestriction(): Promise<void> {
    const processName: string = 'testSa';

    try {
      if (this.selectedUserData !== spaceManager.UserDataEnum.ENTERPRISE &&
          this.selectedUserData !== spaceManager.UserDataEnum.PERSONAL) {
        console.error('Invalid userData value');
        this.message = '参数错误：用户空间类型无效';
        return;
      }

      if (typeof processName !== 'string' || processName.length === 0) {
        console.error('Invalid processName');
        this.message = '参数错误：processName不能为空';
        return;
      }

      await spaceManager.deleteRestrictedAccessBackgroundUserdataProcessList(
        this.selectedUserData,
        processName
      );

      console.info(`Succeeded in deleting restricted access background user data process list`);
      this.message = `成功删除进程限制: ${processName}`;

      await this.getProcessList();

    } catch (err) {
      const error = err as BusinessError;
      this.handleSetError(error, 'deleteRestrictedAccessBackgroundUserdataProcessList');
    }
  }

  private handleSetError(err: BusinessError, functionName: string): void {
    const errorCode = err.code;
    const errorMessage = err.message;

    console.error(`Failed in ${functionName}. Code:${errorCode}, message:${errorMessage}`);

    switch (errorCode) {
      case 201:
        this.message = '权限不足：请申请ohos.permission.ENTERPRISE_MANAGE_LOCAL_PUBLICSPACES权限';
        break;
      case 1020400001:
        this.message = '系统服务异常：请稍后重试';
        break;
      case 1020400002:
        this.message = '参数错误：请检查参数类型和取值范围';
        break;
      case 1020400007:
        this.message = '企业空间未启用：请先调用enableWorkspace启用企业空间';
        break;
      default:
        this.message = `未知错误(${errorCode}): ${errorMessage}`;
        break;
    }
  }

  private handleGetError(err: BusinessError, functionName: string): void {
    const errorCode = err.code;
    const errorMessage = err.message;

    console.error(`Failed in ${functionName}. Code:${errorCode}, message:${errorMessage}`);

    switch (errorCode) {
      case 201:
        this.message = '权限不足：无法查询状态，请申请相应权限';
        break;
      case 1020400001:
        this.message = '系统服务异常：查询失败，请稍后重试';
        break;
      case 1020400002:
        this.message = '参数错误：无法查询，请检查参数';
        break;
      case 1020400007:
        this.message = '企业空间未启用：无法查询，请先启用企业空间';
        break;
      default:
        this.message = `查询失败(${errorCode}): ${errorMessage}`;
        break;
    }
  }
}
