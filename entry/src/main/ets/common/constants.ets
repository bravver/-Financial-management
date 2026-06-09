/**
 * 应用颜色接口
 */
export interface AppColors {
  primary: string;
  expense: string;
  income: string;
  background: string;
  cardBackground: string;
  textPrimary: string;
  textSecondary: string;
  border: string;
}

/**
 * 应用颜色常量
 */
export const COLORS: AppColors = {
  primary: '#4A90D9',
  expense: '#E74C3C',
  income: '#2ECC71',
  background: '#F5F6FA',
  cardBackground: '#FFFFFF',
  textPrimary: '#1A1A2E',
  textSecondary: '#7F8C8D',
  border: '#E0E0E0'
};

/**
 * 饼图分类颜色（10种）
 */
export const CATEGORY_COLORS: string[] = [
  '#FF6B6B',
  '#4ECDC4',
  '#45B7D1',
  '#96CEB4',
  '#FFEAA7',
  '#DDA0DD',
  '#98D8C8',
  '#F7DC6F',
  '#BB8FCE',
  '#85C1E9'
];

/**
 * 月份中文简称
 */
export const MONTH_NAMES: string[] = [
  '1月', '2月', '3月', '4月', '5月', '6月',
  '7月', '8月', '9月', '10月', '11月', '12月'
];

/**
 * 金额表达正则模式（按优先级排序）
 * 1. ¥符号格式：¥12.5
 * 2. 元格式：12.5元、12元
 * 3. 块格式：12.5块、12块、12块钱
 * 4. 纯数字（最后出现的数字）
 */
export const AMOUNT_PATTERNS: string[] = [
  '¥\\s*(\\d+\\.?\\d*)',           // ¥12.5 或 ¥ 12.5
  '(\\d+\\.?\\d*)\\s*元',          // 12.5元 或 12 元
  '(\\d+\\.?\\d*)\\s*块(?:钱)?',   // 12.5块、12块、12块钱
  '(\\d+\\.?\\d*)'                 // 纯数字（作为兜底）
];
