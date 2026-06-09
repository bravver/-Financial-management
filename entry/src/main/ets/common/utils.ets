/**
 * 月份范围接口
 */
export interface MonthRange {
  startDate: string;
  endDate: string;
}

/**
 * 日期格式化工具函数
 */
export function formatDate(date: Date): string {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, '0');
  const day = String(date.getDate()).padStart(2, '0');
  return `${year}-${month}-${day}`;
}

/**
 * 获取当前月份 YYYY-MM
 */
export function getCurrentMonth(): string {
  const now = new Date();
  const year = now.getFullYear();
  const month = String(now.getMonth() + 1).padStart(2, '0');
  return `${year}-${month}`;
}

/**
 * 获取当前日期 YYYY-MM-DD
 */
export function getCurrentDate(): string {
  return formatDate(new Date());
}

/**
 * 获取月份的日期范围
 */
export function getMonthRange(yearMonth: string): MonthRange {
  const daysInMonth = getDaysInMonth(yearMonth);
  const range: MonthRange = {
    startDate: `${yearMonth}-01`,
    endDate: `${yearMonth}-${String(daysInMonth).padStart(2, '0')}`
  };
  return range;
}

/**
 * 生成唯一ID
 */
export function generateId(): number {
  return Date.now() + Math.floor(Math.random() * 10000);
}

/**
 * 获取月份天数
 */
export function getDaysInMonth(yearMonth: string): number {
  const parts = yearMonth.split('-');
  const year = parseInt(parts[0], 10);
  const month = parseInt(parts[1], 10);
  
  // 月份天数表（非闰年）
  const daysInMonth: number[] = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
  
  // 判断闰年
  if (month === 2) {
    const isLeapYear = (year % 4 === 0 && year % 100 !== 0) || (year % 400 === 0);
    return isLeapYear ? 29 : 28;
  }
  
  return daysInMonth[month - 1];
}
