import { sceneMap } from '@kit.MapKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';

@Entry
@Component
struct DistrictSelectSubwindow {
  @State selectedDistrict: string = '未选择';
  @State isTablet: boolean = false;

  aboutToAppear() {
    this.checkDeviceType();
  }

  build() {
    Column() {
      Text('区划选择 - 子窗模式')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 20 });

      if (this.isTablet) {
        Text('当前设备：宽屏设备')
          .fontSize(16)
          .fontColor('#007DFF')
          .margin({ bottom: 10 });
      } else {
        Text('当前设备：普通设备')
          .fontSize(16)
          .fontColor('#666666')
          .margin({ bottom: 10 }));
      }

      Button('选择地区（子窗模式）')
        .width('80%')
        .height(50)
        .fontSize(18)
        .onClick(() => {
          this.showDistrictSelectorSubwindow();
        });

      Text('已选择地区:')
        .fontSize(16)
        .margin({ top: 30 });

      Text(this.selectedDistrict)
        .fontSize(16)
        .fontColor('#007DFF')
        .margin({ top: 10 });
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .padding(20);
  }

  checkDeviceType() {
    const deviceInfo = deviceInfo;
    this.isTablet = deviceInfo.deviceType === 'tablet' || deviceInfo.deviceType === '2in1';
  }

  async showDistrictSelectorSubwindow() {
    let districtSelectOptions: sceneMap.DistrictSelectOptions = {
      countryCode: "CN",
      language: "zh",
      // 使用子窗拉起方式，默认false，5.0.3(15)起；为true时transitionDuration不生效
      subWindowEnabled: this.isTablet
    };

    try {
      // 拉起区划选择页
      const result = await sceneMap.selectDistrict(
        this.getUIContext().getHostContext(),
        districtSelectOptions
      );

      if (result.districts && result.districts.length > 0) {
        const districtNames = result.districts.map(d => d.name).join(' ');
        this.selectedDistrict = districtNames;

        console.info("SelectDistrict", `Selected districts: ${districtNames}`);
      }
    } catch (error) {
      const err = error as BusinessError;
      console.error("SelectDistrict", `Failed to select district, code: ${err.code}, message: ${err.message}`);
      this.selectedDistrict = `选择失败: ${err.message}`;
    }
  }
}