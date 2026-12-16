// The statistics card of Favorites (the original's favoritesCard): a title, the most common age range or the
// reason there is none, and the number of events.
import { AppColors, Radius, Space, Type } from '../../theme/Theme';

@ComponentV2
export struct StatsCard {
  @Param title: string = '';
  @Param subtitle: string = '';
  @Param description: string = '';
  @Event onTap: () => void = () => {
  };

  build() {
    Column({ space: Space.s }) {
      Text(this.title)
        .id('stats_title')
        .width('100%')
        .constraintSize({ minHeight: 24 })
        .fontSize(Type.display)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.textPrimary)
      Text(this.subtitle)
        .id('stats_subtitle')
        .width('100%')
        .constraintSize({ minHeight: 24 })
        .fontSize(Type.subtitle)
        .fontColor(AppColors.textPrimary)
      if (this.description !== '') {
        Text(this.description)
          .id('stats_description')
          .width('100%')
          .constraintSize({ minHeight: 24 })
          .fontSize(Type.subtitle)
          .fontColor(AppColors.textSecondary)
      }
    }
    .id('stats_card')
    .width('100%')
    .padding({ left: Space.l, right: Space.l, top: Space.xl, bottom: Space.l })
    .borderRadius(Radius.m)
    .backgroundColor(AppColors.surface)
    .border({ width: 2, color: AppColors.divider })
    .onClick(() => {
      this.onTap();
    })
  }
}
