import { fileTransfer } from '@kit.EnterpriseSpaceKit';

interface AuditInfoDisplay {
  auditId: string;
  userId: string;
  userName: string;
  time: string;
  comments: string;
  status: string;
  statusText: string;
}

@Entry
@Component
struct AuditInfoManager {
  @State transactionNum: string = '';
  @State auditId: string = '';
  @State userId: string = '';
  @State userName: string = '';
  @State comments: string = '';
  @State selectedStatus: number = 0;
  @State displayInfo: AuditInfoDisplay | null = null;
  @State message: string = '';

  private statusOptions: Array<{ value: string; name: string }> = [
    { value: '1', name: '等待审批' },
    { value: '2', name: '取消审批' },
    { value: '3', name: '拒绝审批' },
    { value: '4', name: '同意审批' }
  ];

  build() {
    Column({ space: 20 }) {
      Text('审批信息管理')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20 });

      Divider();

      Column({ space: 10 }) {
        Text('设置审批信息')
          .fontSize(18)
          .fontWeight(FontWeight.Medium);

        TextInput({ placeholder: '传输编号（19位数字）' })
          .width('100%')
          .type(InputType.Number)
          .onChange((value: string) => {
            this.transactionNum = value;
          });

        TextInput({ placeholder: '审批ID（9位数字）' })
          .width('100%')
          .type(InputType.Number)
          .onChange((value: string) => {
            this.auditId = value;
          });

        TextInput({ placeholder: '用户ID' })
          .width('100%')
          .onChange((value: string) => {
            this.userId = value;
          });

        TextInput({ placeholder: '用户名称' })
          .width('100%')
          .onChange((value: string) => {
            this.userName = value;
          });

        TextInput({ placeholder: '审批评论' })
          .width('100%')
          .onChange((value: string) => {
            this.comments = value;
          });

        Text('审批状态:')
          .width('100%');

        Row() {
          ForEach(this.statusOptions, (item: { value: string; name: string }, index: number) => {
            Row() {
              Radio({ value: item.value, group: 'auditStatus' })
                .checked(index === this.selectedStatus)
                .onChange((isChecked: boolean) => {
                  if (isChecked) {
                    this.selectedStatus = index;
                  }
                });
              Text(item.name)
                .margin({ left: 8 });
            }
            .margin({ right: 20 });
          });
        }
        .width('100%');

        Button('设置审批信息')
          .width('100%')
          .height(50)
          .onClick(() => {
            this.setAuditInfo();
          });
      }
      .width('100%')
      .padding(10)
      .backgroundColor('#F5F5F5')
      .borderRadius(10);

      Divider();

      Column({ space: 10 }) {
        Text('获取审批信息')
          .fontSize(18)
          .fontWeight(FontWeight.Medium);

        TextInput({ placeholder: '传输编号（19位数字）' })
          .width('100%')
          .type(InputType.Number)
          .onChange((value: string) => {
            this.transactionNum = value;
          });

        Button('获取审批信息')
          .width('100%')
          .height(50)
          .onClick(() => {
            this.getAuditInfo();
          });
      }
      .width('100%')
      .padding(10)
      .backgroundColor('#F5F5F5')
      .borderRadius(10);

      if (this.displayInfo !== null) {
        Column({ space: 10 }) {
          Text('审批信息详情')
            .fontSize(18)
            .fontWeight(FontWeight.Medium);

          Text(`审批ID: ${this.displayInfo.auditId}`)
            .width('100%');
          Text(`用户ID: ${this.displayInfo.userId}`)
            .width('100%');
          Text(`用户名称: ${this.displayInfo.userName}`)
            .width('100%');
          Text(`审批时间: ${this.displayInfo.time}`)
            .width('100%');
          Text(`审批评论: ${this.displayInfo.comments}`)
            .width('100%');
          Text(`审批状态: ${this.displayInfo.statusText}`)
            .width('100%');
        }
        .width('100%')
        .padding(10)
        .backgroundColor('#E8F5E9')
        .borderRadius(10);
      }

      if (this.message !== '') {
        Text(this.message)
          .fontSize(14)
          .fontColor('#FF0000')
          .width('100%');
      }
    }
    .width('100%')
    .padding(20);
  }

  setAuditInfo() {
    if (!this.validateInput()) {
      return;
    }

    // 审批信息，status取值："1"等待审批、"2"取消审批、"3"拒绝审批、"4"同意审批
    const info: fileTransfer.AuditInfo = {
      auditId: this.auditId,
      userId: this.userId,
      userName: this.userName,
      time: Date.now(),
      comments: this.comments,
      status: this.statusOptions[this.selectedStatus].value
    };

    try {
      // 设置审批信息，将审批结果返回给空间互传应用，返回0代表设置成功
      const ret: number = fileTransfer.setAuditInfo(this.transactionNum, info);
      if (ret === 0) {
        this.message = '设置审批信息成功';
        console.info('Succeeded in setting audit info');
      } else {
        this.message = `设置审批信息返回非零值: ${ret}`;
        console.warn('Setting audit info returned non-zero value:', ret);
      }
    } catch (err) {
      const error = err as Error;
      this.message = `设置审批信息失败: ${error.message}`;
      console.error(`Failed to set audit info: ${error.message}`);
      this.handleAuditError(error);
    }
  }

  getAuditInfo() {
    if (!this.transactionNum || this.transactionNum.length !== 19) {
      this.message = '请输入正确的19位传输编号';
      return;
    }

    try {
      // 获取审批信息
      const auditInfo: fileTransfer.AuditInfo = fileTransfer.getAuditInfo(this.transactionNum);
      console.info('Succeeded in getting audit info:', JSON.stringify(auditInfo));

      const statusText = this.getStatusText(auditInfo.status);
      const timeDate = new Date(auditInfo.time);

      this.displayInfo = {
        auditId: auditInfo.auditId,
        userId: auditInfo.userId,
        userName: auditInfo.userName,
        time: timeDate.toLocaleString(),
        comments: auditInfo.comments,
        status: auditInfo.status,
        statusText: statusText
      };

      this.message = '';
    } catch (err) {
      const error = err as Error;
      this.message = `获取审批信息失败: ${error.message}`;
      console.error(`Failed to get audit info: ${error.message}`);
      this.handleAuditError(error);
    }
  }

  validateInput(): boolean {
    if (!this.transactionNum || this.transactionNum.length !== 19) {
      this.message = '请输入正确的19位传输编号';
      return false;
    }
    if (!this.auditId || this.auditId.length !== 9) {
      this.message = '请输入正确的9位审批ID';
      return false;
    }
    if (!this.userId) {
      this.message = '请输入用户ID';
      return false;
    }
    if (!this.userName) {
      this.message = '请输入用户名称';
      return false;
    }
    return true;
  }

  getStatusText(status: string): string {
    const statusItem = this.statusOptions.find(item => item.value === status);
    return statusItem ? statusItem.name : '未知状态';
  }

  handleAuditError(error: Error) {
    if (error.message.includes('201')) {
      this.message = '权限不足，请申请相应权限';
    } else if (error.message.includes('1020300001')) {
      this.message = '系统服务异常，请稍后重试';
    } else if (error.message.includes('1020300002')) {
      this.message = '参数错误，请检查输入格式';
    }
  }
}