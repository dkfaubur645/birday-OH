// One small calendar of the yearly overview: the month's name, the week days' initials (Sunday first) and the days,
// a day with events drawn in a filled circle (in the accent; bold for two or more), today outlined.
import { AppColors, Space, Type } from '../../theme/Theme';
import { Day, EventFormat } from '../../common/EventFormat';

const CELL_SIZE: number = 16;
const WEEK_ROWS: number = 6;

@ComponentV2
export struct OverviewMonth {
  @Param year: number = 2026;
  /** 1..12 */
  @Param month: number = 1;
  /** The number of events on each day of the month, indexed by the day (index 0 unused). */
  @Param counts: number[] = [];
  /** The day of the month that is today, 0 when today is not in this month. */
  @Param todayDay: number = 0;

  /** The weeks of the month as day numbers, 0 for an empty cell; always six weeks so the months line up. */
  private weeks(): number[][] {
    const offset = new Day(this.year, this.month, 1).weekday() % 7;
    const length = Day.daysInMonth(this.year, this.month);
    const out: number[][] = [];
    for (let w = 0; w < WEEK_ROWS; w++) {
      const row: number[] = [];
      for (let c = 0; c < 7; c++) {
        const day = w * 7 + c - offset + 1;
        row.push(day >= 1 && day <= length ? day : 0);
      }
      out.push(row);
    }
    return out;
  }

  private countOf(day: number): number {
    return day >= 1 && day < this.counts.length ? this.counts[day] : 0;
  }

  build() {
    Column() {
      Text(EventFormat.monthName(this.month))
        .id(`ov_month_${this.month - 1}`)
        .width('100%')
        .constraintSize({ minHeight: 20 })
        .textAlign(TextAlign.Center)
        .fontSize(Type.caption)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.brand)
        .maxLines(1)
      Row() {
        ForEach([0, 1, 2, 3, 4, 5, 6], (c: number) => {
          Text(EventFormat.str(`overview_weekday_${c}`))
            .layoutWeight(1)
            .height(CELL_SIZE)
            .textAlign(TextAlign.Center)
            .fontSize($r('app.float.overview_day_size'))
            .fontColor(AppColors.textSecondary)
        }, (c: number) => `${c}`)
      }
      .width('100%')
      ForEach(this.weeks(), (week: number[], w: number) => {
        Row() {
          ForEach(week, (day: number, c: number) => {
            this.dayCell(day)
          }, (day: number, c: number) => `${w}_${c}_${day}_${this.countOf(day)}_${this.todayDay === day}`)
        }
        .width('100%')
      }, (week: number[], w: number) => `${this.year}_${this.month}_${w}_${week.join(',')}_${this.todayDay}_${this.counts.join('')}`)
    }
    .width('100%')
    .padding({ left: Space.xs, right: Space.xs, top: Space.xs, bottom: Space.xs })
  }

  @Builder
  dayCell(day: number) {
    Stack() {
      if (day > 0) {
        Text(`${day}`)
          .width(CELL_SIZE)
          .height(CELL_SIZE)
          .textAlign(TextAlign.Center)
          .fontSize($r('app.float.overview_day_size'))
          .fontColor(this.countOf(day) >= 1 ? AppColors.onBrand : AppColors.textPrimary)
          .fontWeight(this.countOf(day) >= 2 ? FontWeight.Bold : FontWeight.Normal)
          .borderRadius(CELL_SIZE / 2)
          .backgroundColor(this.countOf(day) >= 1 ? AppColors.brand : Color.Transparent)
          .border({ width: this.todayDay === day ? 1 : 0, color: AppColors.brand })
          .id(this.countOf(day) >= 1 ? `ov_event_${this.month}_${day}` : '')
      }
    }
    .layoutWeight(1)
    .height(CELL_SIZE)
  }
}
