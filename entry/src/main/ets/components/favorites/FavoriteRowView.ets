// A favorite event of Favorites: the name, the next date, the years and, large at the end, the countdown.
import { AppColors, Size, Space, Type } from '../../theme/Theme';

@ComponentV2
export struct FavoriteRowView {
  @Param index: number = 0;
  @Param name: string = '';
  @Param date: string = '';
  /** The years line; '' for an event without a year. */
  @Param years: string = '';
  @Param countdown: string = '';
  @Event onOpen: () => void = () => {
  };

  build() {
    Row({ space: Space.m }) {
      Column({ space: Space.xs }) {
        Text(this.name)
          .id(`fav_name_${this.index}`)
          .width('100%')
          .constraintSize({ minHeight: 24 })
          .fontSize(Type.subtitle)
          .fontColor(AppColors.textPrimary)
        Text(this.date)
          .id(`fav_date_${this.index}`)
          .width('100%')
          .constraintSize({ minHeight: 24 })
          .fontSize(Type.body)
          .fontColor(AppColors.textPrimary)
        if (this.years !== '') {
          Text(this.years)
            .id(`fav_years_${this.index}`)
            .width('100%')
            .constraintSize({ minHeight: 24 })
            .fontSize(Type.secondary)
            .fontColor(AppColors.textSecondary)
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Text(this.countdown)
        .id(`fav_countdown_${this.index}`)
        .constraintSize({ minWidth: Size.tap, minHeight: 24 })
        .textAlign(TextAlign.End)
        .fontSize(Type.display)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.textTertiary)
    }
    .id(`fav_row_${this.index}`)
    .width('100%')
    .constraintSize({ minHeight: Size.row })
    .padding({ left: Space.l, right: Space.l, top: Space.m, bottom: Space.m })
    .onClick(() => {
      this.onOpen();
    })
  }
}
