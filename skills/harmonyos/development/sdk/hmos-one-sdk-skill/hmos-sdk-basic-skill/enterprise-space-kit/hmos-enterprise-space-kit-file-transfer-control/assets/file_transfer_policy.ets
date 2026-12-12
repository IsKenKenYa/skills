import { fileTransfer } from '@kit.EnterpriseSpaceKit';

@Entry()
@Component
struct FileTransferPolicy {
  build() {
    Column({ space: 20 }) {
      Text('空间互传策略配置示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20 });

      Button('配置单通策略（仅允许个人向企业发送）')
        .width('80%')
        .height(50)
        .onClick(() => {
          this.configureSingleDirectionPolicy();
        });

      Button('配置双通策略（允许双向传输）')
        .width('80%')
        .height(50)
        .onClick(() => {
          this.configureDoubleDirectionPolicy();
        });

      Button('配置带审批的双通策略')
        .width('80%')
        .height(50)
        .onClick(() => {
          this.configurePolicyWithApproval();
        });
    }
    .width('100%')
    .padding(20);
  }

  // 单通模式：inEnable为"1"允许企业空间接收文件，outEnable为"0"禁止企业空间外发文件，仅允许个人空间向企业空间发送文件
  configureSingleDirectionPolicy() {
    const policyContext: string = JSON.stringify({
      config: {
        inEnable: "1",
        incoming_check: {
          data_list: [
            {
              check_point: "VirusCheck",
              check_point_name: "VirusCheck_in",
              check_sequence: "Serial",
              order: "0",
              allow: "VirusCheck.result == 0",
              forbidden: "VirusCheck.result == 1"
            }
          ]
        },
        outEnable: "0",
        outgoing_check: {
          data_list: []
        },
        checkpoint_config: {
          data_list: [
            {
              check_point_name: "VirusCheck",
              bundle_name: "com.example.enterprisespacekit_samplecode_clientdemo_arkts",
              ability_name: "TestScanAbility",
              func_code: "3",
              type: "1"
            }
          ]
        },
        approvalpoint_config: {
          data_list: []
        }
      }
    });

    try {
      // 配置工作空间互传单双通策略
      fileTransfer.policyPush(policyContext);
      console.info('Succeeded in pushing single-direction policy');
      AlertDialog.show({
        title: '成功',
        message: '单通策略配置成功'
      });
    } catch (err) {
      const error = err as Error;
      console.error(`Failed to push policy: ${error.message}`);
      this.handlePolicyError(error);
    }
  }

  // 双通模式：inEnable和outEnable均为"1"，允许个人空间与企业空间双向互发文件
  configureDoubleDirectionPolicy() {
    const policyContext: string = JSON.stringify({
      config: {
        inEnable: "1",
        incoming_check: {
          data_list: [
            {
              check_point: "VirusCheck",
              check_point_name: "VirusCheck_in",
              check_sequence: "Serial",
              order: "0",
              allow: "VirusCheck.result == 0",
              forbidden: "VirusCheck.result == 1"
            }
          ]
        },
        outEnable: "1",
        outgoing_check: {
          data_list: [
            {
              check_point: "SecurityCheck",
              check_point_name: "SecurityCheck_out",
              check_sequence: "Serial",
              order: "0",
              allow: "SecurityCheck.Result == 3 or SecurityCheck.Result == 4",
              forbidden: "SecurityCheck.Result == 0 or SecurityCheck.Result == 1"
            }
          ]
        },
        checkpoint_config: {
          data_list: [
            {
              check_point_name: "SecurityCheck",
              bundle_name: "com.example.enterprisespacekit_samplecode_clientdemo_arkts",
              ability_name: "TestScanAbility",
              func_code: "2",
              type: "2"
            },
            {
              check_point_name: "VirusCheck",
              bundle_name: "com.example.enterprisespacekit_samplecode_clientdemo_arkts",
              ability_name: "TestScanAbility",
              func_code: "3",
              type: "1"
            }
          ]
        },
        approvalpoint_config: {
          data_list: []
        }
      }
    });

    try {
      fileTransfer.policyPush(policyContext);
      console.info('Succeeded in pushing double-direction policy');
      AlertDialog.show({
        title: '成功',
        message: '双通策略配置成功'
      });
    } catch (err) {
      const error = err as Error;
      console.error(`Failed to push policy: ${error.message}`);
      this.handlePolicyError(error);
    }
  }

  // 带审批点的双通策略：outgoing_check中配置approval规则，approvalpoint_config配置审批点应用信息
  configurePolicyWithApproval() {
    const policyContext: string = JSON.stringify({
      config: {
        inEnable: "1",
        incoming_check: {
          data_list: [
            {
              check_point: "VirusCheck",
              check_point_name: "VirusCheck_in",
              check_sequence: "Serial",
              order: "0",
              allow: "VirusCheck.result == 0",
              forbidden: "VirusCheck.result == 1"
            }
          ]
        },
        outEnable: "1",
        outgoing_check: {
          data_list: [
            {
              check_point: "SecurityCheck",
              check_point_name: "SecurityCheck_out",
              check_sequence: "Serial",
              order: "0",
              allow: "SecurityCheck.Result == 3 or SecurityCheck.Result == 4",
              approval: "SecurityCheck.Result == 10",
              forbidden: "SecurityCheck.Result == 0 or SecurityCheck.Result == 1"
            }
          ]
        },
        checkpoint_config: {
          data_list: [
            {
              check_point_name: "SecurityCheck",
              bundle_name: "com.example.enterprisespacekit_samplecode_clientdemo_arkts",
              ability_name: "TestScanAbility",
              func_code: "2",
              type: "2"
            },
            {
              check_point_name: "VirusCheck",
              bundle_name: "com.example.enterprisespacekit_samplecode_clientdemo_arkts",
              ability_name: "TestScanAbility",
              func_code: "3",
              type: "1"
            }
          ]
        },
        approvalpoint_config: {
          data_list: [
            {
              bundle_name: "com.example.enterprisespacekit_samplecode_clientdemo_arkts",
              ability_name: "TestApprovalAbility"
            }
          ]
        }
      }
    });

    try {
      fileTransfer.policyPush(policyContext);
      console.info('Succeeded in pushing policy with approval');
      AlertDialog.show({
        title: '成功',
        message: '带审批的双通策略配置成功'
      });
    } catch (err) {
      const error = err as Error;
      console.error(`Failed to push policy: ${error.message}`);
      this.handlePolicyError(error);
    }
  }

  handlePolicyError(error: Error) {
    if (error.message.includes('201')) {
      AlertDialog.show({
        title: '权限错误',
        message: '请申请ohos.permission.ENTERPRISE_FILE_TRANSFER_AUDIT_POLICY_MANAGEMENT权限'
      });
    } else if (error.message.includes('1020300001')) {
      AlertDialog.show({
        title: '系统错误',
        message: '系统服务异常，请稍后重试'
      });
    } else if (error.message.includes('1020300002')) {
      AlertDialog.show({
        title: '参数错误',
        message: '策略配置格式错误，请检查JSON格式'
      });
    } else {
      AlertDialog.show({
        title: '未知错误',
        message: error.message
      });
    }
  }
}