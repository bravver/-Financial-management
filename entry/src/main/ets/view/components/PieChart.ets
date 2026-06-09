import { COLORS } from '../../common/constants';

/**
 * 饼图数据元素
 */
@ObservedV2
export class PieChartElement {
  @Trace value: number = 0;
  @Trace color: string = '#FF6B6B';
  @Trace label: string = '';

  constructor(value: number, color: string, label: string) {
    this.value = value;
    this.color = color;
    this.label = label;
  }
}

/**
 * 甜甜圈饼图组件
 * Canvas 绑制，从-π/2开始绘扇形
 */
@ComponentV2
export struct PieChart {
  @Param elements: PieChartElement[] = [];
  @Monitor('elements')
  onElementsChange(): void {
    this.needRedraw = true;
  }

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private context: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private canvasWidth: number = 0;
  private canvasHeight: number = 0;
  @Local needRedraw: boolean = true;

  @Computed
  get totalValue(): number {
    let total = 0;
    for (let i = 0; i < this.elements.length; i++) {
      total += this.elements[i].value;
    }
    return total;
  }

  build() {
    Column() {
      // Canvas 绑制区域
      Canvas(this.context)
        .width('100%')
        .height(280)
        .onReady(() => {
          this.drawChart();
        })
        .onAreaChange((_oldValue: Area, newValue: Area) => {
          this.canvasWidth = newValue.width as number;
          this.canvasHeight = newValue.height as number;
          if (this.needRedraw) {
            this.drawChart();
            this.needRedraw = false;
          }
        });

      // 图例
      this.LegendSection();
    }
    .width('100%');
  }

  private drawChart(): void {
    if (!this.context || this.elements.length === 0) {
      return;
    }

    const width = this.canvasWidth > 0 ? this.canvasWidth : 300;
    const height = 280;
    const centerX = width / 2;
    const centerY = height / 2 - 20;
    const radius = Math.min(centerX, centerY) - 20;
    const innerRadius = radius * 0.3;

    const total = this.totalValue;

    if (total === 0) {
      return;
    }

    // 清空画布
    this.context.clearRect(0, 0, width, height);

    // 绘制扇形
    let startAngle = -Math.PI / 2;
    const gap = 2;

    for (let i = 0; i < this.elements.length; i++) {
      const element = this.elements[i];
      const sweepAngle = (element.value / total) * 2 * Math.PI;

      // 绘制扇形
      this.context.beginPath();
      this.context.moveTo(centerX, centerY);
      this.context.arc(centerX, centerY, radius, startAngle, startAngle + sweepAngle);
      this.context.closePath();
      this.context.fillStyle = element.color;
      this.context.fill();

      // 绘制白色间隔
      if (gap > 0 && this.elements.length > 1) {
        this.context.beginPath();
        this.context.moveTo(centerX, centerY);
        this.context.arc(centerX, centerY, radius + 1, startAngle, startAngle + 0.02);
        this.context.closePath();
        this.context.fillStyle = '#FFFFFF';
        this.context.fill();
      }

      // 在65%半径处显示百分比
      const midAngle = startAngle + sweepAngle / 2;
      const labelRadius = radius * 0.65;
      const labelX = centerX + labelRadius * Math.cos(midAngle);
      const labelY = centerY + labelRadius * Math.sin(midAngle);
      const percentage = ((element.value / total) * 100).toFixed(1);

      if (sweepAngle > 0.3) {
        this.context.font = '12px sans-serif';
        this.context.fillStyle = '#FFFFFF';
        this.context.textAlign = 'center';
        this.context.textBaseline = 'middle';
        this.context.fillText(percentage + '%', labelX, labelY);
      }

      startAngle += sweepAngle;
    }

    // 绘制中心白色圆（甜甜圈效果）
    this.context.beginPath();
    this.context.arc(centerX, centerY, innerRadius, 0, 2 * Math.PI);
    this.context.fillStyle = '#FFFFFF';
    this.context.fill();

    // 中心显示总金额
    this.context.font = 'bold 18px sans-serif';
    this.context.fillStyle = COLORS.textPrimary;
    this.context.textAlign = 'center';
    this.context.textBaseline = 'middle';
    this.context.fillText('¥' + total.toFixed(0), centerX, centerY - 8);

    this.context.font = '12px sans-serif';
    this.context.fillStyle = COLORS.textSecondary;
    this.context.fillText('总支出', centerX, centerY + 12);
  }

  @Builder
  LegendSection() {
    Flex({ wrap: FlexWrap.Wrap }) {
      ForEach(this.elements, (element: PieChartElement, index: number) => {
        Row() {
          // 色块
          Column()
            .width(12)
            .height(12)
            .borderRadius(2)
            .backgroundColor(element.color);

          // 分类名
          Text(element.label)
            .fontSize(12)
            .fontColor(COLORS.textPrimary)
            .margin({ left: 6 });

          // 金额
          Text('¥' + element.value.toFixed(0))
            .fontSize(12)
            .fontColor(COLORS.textSecondary)
            .margin({ left: 6 });

          // 百分比
          if (this.totalValue > 0) {
            Text(((element.value / this.totalValue) * 100).toFixed(1) + '%')
              .fontSize(12)
              .fontColor(COLORS.textSecondary)
              .margin({ left: 4 });
          }
        }
        .margin({ right: 16, bottom: 8 });
      }, (_element: PieChartElement, index: number) => index.toString());
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12 });
  }
}
