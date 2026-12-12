import { geoLocationManager } from '@kit.LocationKit';
import { GeocodeService } from './geocode_example';

@Entry
@Component
struct Index {
  @State resultText: string = '点击下方按钮执行地理编码操作';
  @State isAvailable: boolean = false;
  private geocodeService: GeocodeService = new GeocodeService();

  aboutToAppear(): void {
    this.isAvailable = this.geocodeService.checkGeocoderAvailable();
    this.resultText = `地理编码服务状态: ${this.isAvailable ? '可用' : '不可用'}\n设备需联网且支持地理编码能力`;
  }

  build() {
    Column() {
      Text('地理编码示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 8 })

      Text(`服务可用: ${this.isAvailable ? '是' : '否'}`)
        .fontSize(14)
        .fontColor(this.isAvailable ? Color.Green : Color.Red)
        .margin({ bottom: 16 })

      Button('1. 检查服务可用性')
        .width('90%')
        .margin({ bottom: 8 })
        .onClick(() => {
          this.isAvailable = this.geocodeService.checkGeocoderAvailable();
          this.resultText = `地理编码服务状态: ${this.isAvailable ? '可用' : '不可用'}`;
        })

      Button('2. 逆地理编码(坐标转地址)')
        .width('90%')
        .margin({ bottom: 8 })
        .onClick(() => {
          this.doReverseGeocode();
        })

      Button('3. 正地理编码(地址转坐标)')
        .width('90%')
        .margin({ bottom: 8 })
        .onClick(() => {
          this.doForwardGeocode();
        })

      Button('4. 带范围的精准查询')
        .width('90%')
        .margin({ bottom: 16 })
        .onClick(() => {
          this.doForwardGeocodeWithRange();
        })

      Scroll() {
        Text(this.resultText)
          .fontSize(14)
          .fontFamily('monospace')
          .width('100%')
          .padding(12)
      }
      .layoutWeight(1)
      .width('90%')
      .backgroundColor('#F5F5F5')
      .borderRadius(8)
      .padding(8)
    }
    .width('100%')
    .height('100%')
    .alignItems(HorizontalAlign.Center)
  }

  private async doReverseGeocode(): Promise<void> {
    // 调用前必须先通过 isGeocoderAvailable() 判断服务可用性，不可用时禁止调用转化接口
    if (!this.geocodeService.checkGeocoderAvailable()) {
      this.resultText = '地理编码服务不可用，无法进行逆地理编码';
      return;
    }
    this.resultText = '逆地理编码执行中...';
    let results: Array<geoLocationManager.GeoAddress> =
      await this.geocodeService.reverseGeocode(31.12, 121.11, 1);
    if (results.length === 0) {
      // X86模拟器不支持逆地理编码功能，逆地理编码需在真机验证
      this.resultText = '逆地理编码无结果（设备需联网，X86模拟器不支持，建议真机验证）';
      return;
    }
    let lines: string[] = [`逆地理编码成功，结果数量: ${results.length}`];
    for (let addr of results) {
      lines.push(this.geocodeService.formatGeoAddress(addr));
    }
    this.resultText = lines.join('\n---\n');
  }

  private async doForwardGeocode(): Promise<void> {
    if (!this.geocodeService.checkGeocoderAvailable()) {
      this.resultText = '地理编码服务不可用，无法进行正地理编码';
      return;
    }
    this.resultText = '正地理编码执行中...';
    let results: Array<geoLocationManager.GeoAddress> =
      await this.geocodeService.forwardGeocode('上海市浦东新区世纪大道1号', 1);
    if (results.length === 0) {
      this.resultText = '正地理编码无结果（请检查网络或地址描述是否合法）';
      return;
    }
    let lines: string[] = [`正地理编码成功，结果数量: ${results.length}`];
    for (let addr of results) {
      lines.push(this.geocodeService.formatGeoAddress(addr));
    }
    this.resultText = lines.join('\n---\n');
  }

  private async doForwardGeocodeWithRange(): Promise<void> {
    if (!this.geocodeService.checkGeocoderAvailable()) {
      this.resultText = '地理编码服务不可用';
      return;
    }
    this.resultText = '范围精准查询执行中...';
    let results: Array<geoLocationManager.GeoAddress> =
      await this.geocodeService.forwardGeocodeWithRange('南京路', 30.0, 120.0, 32.0, 122.0, 5);
    if (results.length === 0) {
      this.resultText = '在指定范围内未找到匹配的地址';
      return;
    }
    let lines: string[] = [`范围查询成功，结果数量: ${results.length}`];
    for (let addr of results) {
      lines.push(this.geocodeService.formatGeoAddress(addr));
    }
    this.resultText = lines.join('\n---\n');
  }
}
