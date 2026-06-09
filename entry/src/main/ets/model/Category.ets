/**
 * 分类初始化参数接口
 */
export interface CategoryInit {
  id?: number;
  name?: string;
  icon?: string;
  type?: number;
  sortOrder?: number;
  isDefault?: number;
}

/**
 * 分类数据模型
 * 使用 ArkUI V2 装饰器
 */
@ObservedV2
export class Category {
  @Trace id: number = 0;
  @Trace name: string = '';
  @Trace icon: string = '';
  @Trace type: number = 0;
  @Trace sortOrder: number = 0;
  @Trace isDefault: number = 0;

  constructor(init?: CategoryInit) {
    if (init) {
      if (init.id !== undefined) this.id = init.id;
      if (init.name !== undefined) this.name = init.name;
      if (init.icon !== undefined) this.icon = init.icon;
      if (init.type !== undefined) this.type = init.type;
      if (init.sortOrder !== undefined) this.sortOrder = init.sortOrder;
      if (init.isDefault !== undefined) this.isDefault = init.isDefault;
    }
  }
}
