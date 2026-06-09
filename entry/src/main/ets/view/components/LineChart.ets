import { COLORS } from '../../common/constants';

/**
 * 点坐标接口
 */
interface ChartPoint {
  x: number;
  y: number;
}

/**
 * 折线图组件
 * Canvas 绑制，显示31天数据
 */
@ComponentV2
export struct LineChart {
  @Param data: number[] = [];
  @Param monthDays: number = 31;
  @Monitor('data')
  onDataChange(): void {
    this.needRedraw = true;
  }

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private context: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private canvasWidth: number = 0;
  private canvasHeight: number = 0;
  @Local needRedraw: boolean = true;

  build() {
    Column() {
      Canvas(this.context)
        .width('100%')
        .height(260)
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
    }
    .width('100%');
  }

  private drawChart(): void {
    if (!this.context || this.data.length === 0) {
      return;
    }

    const width = this.canvasWidth > 0 ? this.canvasWidth : 300;
    const height = 260;
    const padding = 40;
    const chartWidth = width - padding * 2;
    const chartHeight = height - padding * 2;
    
    // 防止除零：月份天数至少为1
    const safeMonthDays = Math.max(this.monthDays, 1);

    // 清空画布
    this.context.clearRect(0, 0, width, height);

    // 计算数据范围
    let maxValue = 0;
    let maxIndex = 0;
    for (let i = 0; i < this.data.length; i++) {
      if (this.data[i] > maxValue) {
        maxValue = this.data[i];
        maxIndex = i;
      }
    }

    if (maxValue === 0) {
      maxValue = 100;
    }

    // Y轴分4档
    const yStep = maxValue / 4;
    const ySteps: number[] = [0, yStep, yStep * 2, yStep * 3, maxValue];

    // 绘制浅灰虚线网格
    this.context.strokeStyle = '#E0E0E0';
    this.context.lineWidth = 1;
    this.context.setLineDash([5, 5]);

    // 水平网格线
    for (let i = 0; i <= 4; i++) {
      const y = padding + chartHeight - (i / 4) * chartHeight;
      this.context.beginPath();
      this.context.moveTo(padding, y);
      this.context.lineTo(width - padding, y);
      this.context.stroke();
    }

    // 垂直网格线
    const xLabels = [1, 5, 10, 15, 20, 25, 30];
    for (const day of xLabels) {
      if (day <= safeMonthDays) {
        const x = padding + ((day - 1) / Math.max(safeMonthDays - 1, 1)) * chartWidth;
        this.context.beginPath();
        this.context.moveTo(x, padding);
        this.context.lineTo(x, height - padding);
        this.context.stroke();
      }
    }

    this.context.setLineDash([]);

    // 绘制Y轴标签
    this.context.font = '10px sans-serif';
    this.context.fillStyle = COLORS.textSecondary;
    this.context.textAlign = 'right';
    this.context.textBaseline = 'middle';

    for (let i = 0; i <= 4; i++) {
      const y = padding + chartHeight - (i / 4) * chartHeight;
      const value = ySteps[i];
      this.context.fillText('¥' + value.toFixed(0), padding - 5, y);
    }

    // 绘制X轴标签
    this.context.textAlign = 'center';
    this.context.textBaseline = 'top';

    for (const day of xLabels) {
      if (day <= safeMonthDays) {
        const x = padding + ((day - 1) / Math.max(safeMonthDays - 1, 1)) * chartWidth;
        this.context.fillText(day.toString(), x, height - padding + 5);
      }
    }

    // 计算数据点坐标
    const points: ChartPoint[] = [];
    for (let i = 0; i < this.data.length; i++) {
      const x = padding + (i / Math.max(safeMonthDays - 1, 1)) * chartWidth;
      const y = padding + chartHeight - (this.data[i] / maxValue) * chartHeight;
      const point: ChartPoint = { x: x, y: y };
      points.push(point);
    }

    // 绘制折线下方渐变区域
    if (points.length > 1) {
      this.context.beginPath();
      this.context.moveTo(points[0].x, height - padding);
      for (let i = 0; i < points.length; i++) {
        this.context.lineTo(points[i].x, points[i].y);
      }
      this.context.lineTo(points[points.length - 1].x, height - padding);
      this.context.closePath();

      // 创建渐变
      const gradient = this.context.createLinearGradient(0, padding, 0, height - padding);
      gradient.addColorStop(0, 'rgba(74, 144, 217, 0.3)');
      gradient.addColorStop(1, 'rgba(74, 144, 217, 0)');
      this.context.fillStyle = gradient;
      this.context.fill();
    }

    // 绘制蓝色折线
    if (points.length > 1) {
      this.context.beginPath();
      this.context.moveTo(points[0].x, points[0].y);
      for (let i = 1; i < points.length; i++) {
        this.context.lineTo(points[i].x, points[i].y);
      }
      this.context.strokeStyle = COLORS.primary;
      this.context.lineWidth = 2;
      this.context.stroke();
    }

    // 绘制数据点
    for (let i = 0; i < points.length; i++) {
      const point = points[i];

      // 绘制圆角数据点
      this.context.beginPath();
      this.context.arc(point.x, point.y, 5, 0, 2 * Math.PI);
      this.context.fillStyle = COLORS.primary;
      this.context.fill();

      // 最高点标注金额
      if (i === maxIndex && this.data[i] > 0) {
        this.context.font = 'bold 12px sans-serif';
        this.context.fillStyle = COLORS.primary;
        this.context.textAlign = 'center';
        this.context.textBaseline = 'bottom';
        this.context.fillText('¥' + this.data[i].toFixed(0), point.x, point.y - 10);
      }
    }
  }
}
