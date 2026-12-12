import { sceneMap } from '@kit.MapKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';

interface DistrictInfo {
  name: string;
  adminLevel: string;
  adminCode: string;
  cityCode: string;
  countryCode: string;
  latitude?: number;
  longitude?: number;
}

@Entry
@Component
struct DistrictSelectComplete {
  @State selectedDistrict: string = '未选择';
  @State districtInfo: DistrictInfo[] = [];
  @State addressDescription: string = '';
  @State showDetails: boolean = false;

  build() {
    Column() {
      Text('区划选择 - 完整功能示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 20 });

      Row() {
        Button('基础选择')
          .width('45%')
          .onClick(() => {
            this.showBasicSelector();
          });

        Button('限制层级')
          .width('45%')
          .onClick(() => {
            this.showLimitedLevelSelector();
          });
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .margin({ bottom: 10 });

      Row() {
        Button('指定地址')
          .width('45%')
          .onClick(() => {
            this.showAddressSelector();
          });

        Button('子窗模式')
          .width('45%')
          .onClick(() => {
            this.showSubwindowSelector();
          });
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .margin({ bottom: 20 });

      Text('选择结果:')
        .fontSize(16)
        .margin({ top: 20 });

      Text(this.selectedDistrict)
        .fontSize(18)
        .fontColor('#007DFF')
        .margin({ top: 10 });

      if (this.addressDescription) {
        Text('完整地址:')
          .fontSize(16)
          .margin({ top: 10 });

        Text(this.addressDescription)
          .fontSize(16)
          .fontColor('#666666')
          .margin({ top: 5 });
      }

      if (this.showDetails && this.districtInfo.length > 0) {
        Text('详细信息:')
          .fontSize(16)
          .margin({ top: 20 });

        ForEach(this.districtInfo, (district: DistrictInfo, index: number) => {
          Column() {
            Text(`层级 ${index + 1}: ${district.name}`)
              .fontSize(14)
              .fontColor('#333333')
              .margin({ top: 5 });

            Text(`行政级别: ${district.adminLevel}`)
              .fontSize(12)
              .fontColor('#666666')
              .margin({ top: 2 });

            Text(`行政区划码: ${district.adminCode}`)
              .fontSize(12)
              .fontColor('#666666')
              .margin({ top: 2 });

            if (district.latitude && district.longitude) {
              Text(`坐标: (${district.latitude}, ${district.longitude})`)
                .fontSize(12)
                .fontColor('#666666')
                .margin({ top: 2 });
            }
          }
          .width('100%')
          .padding(10)
          .backgroundColor('#F5F5F5')
          .borderRadius(5)
          .margin({ top: 5 });
        });
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
    .padding(20);
  }

  async showBasicSelector() {
    let districtSelectOptions: sceneMap.DistrictSelectOptions = {
      countryCode: "CN",
      language: "zh"
    };

    await this.selectDistrict(districtSelectOptions);
  }

  async showLimitedLevelSelector() {
    let districtSelectOptions: sceneMap.DistrictSelectOptions = {
      countryCode: "CN",
      language: "zh",
      // 区划选择控件的最大显示层级，取值1-5，6.1.1(24)起
      maxAdminLevel: 3
    };

    await this.selectDistrict(districtSelectOptions);
  }

  async showAddressSelector() {
    let districtSelectOptions: sceneMap.DistrictSelectOptions = {
      countryCode: "CN",
      language: "zh",
      // 指定地址查询，长度不超过200字符
      address: "河南省"
    };

    await this.selectDistrict(districtSelectOptions);
  }

  async showSubwindowSelector() {
    let districtSelectOptions: sceneMap.DistrictSelectOptions = {
      countryCode: "CN",
      language: "zh",
      // 使用子窗拉起方式，默认false，5.0.3(15)起；为true时transitionDuration不生效
      subWindowEnabled: true
    };

    await this.selectDistrict(districtSelectOptions);
  }

  async selectDistrict(options: sceneMap.DistrictSelectOptions) {
    try {
      // 拉起区划选择页
      const result = await sceneMap.selectDistrict(
        this.getUIContext().getHostContext(),
        options
      );

      // districts数组按层级顺序排列（省->市->区/县->街道）
      if (result.districts && result.districts.length > 0) {
        const districtNames = result.districts.map(d => d.name).join(' ');
        this.selectedDistrict = districtNames;

        this.districtInfo = result.districts.map(d => ({
          name: d.name || '',
          adminLevel: d.adminLevel || '',
          adminCode: d.adminCode || '',
          cityCode: d.cityCode || '',
          countryCode: d.countryCode || '',
          latitude: d.location?.latitude,
          longitude: d.location?.longitude
        }));

        if (result.addressDescription) {
          this.addressDescription = result.addressDescription;
        }

        this.showDetails = true;

        console.info("SelectDistrict", `Selected districts: ${districtNames}`);
      }
    } catch (error) {
      const err = error as BusinessError;
      console.error("SelectDistrict", `Failed to select district, code: ${err.code}, message: ${err.message}`);
      this.selectedDistrict = `选择失败: ${err.message}`;
      this.showDetails = false;
    }
  }
}