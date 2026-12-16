// The quick-glance row of Favorites (the original's overview button): a calendar symbol and the next ten days
// from today, a day with an event drawn in a filled circle.
import { AppColors, Radius, Size, Space, Type } from '../../theme/Theme';
import { Icons } from '../../kit/Kit';

/** One day of the row: its number in the month and whether an event falls on it. */
export class GlanceDay {
  label: string = '';
  marked: boolean = false;
}

@ComponentV2
export struct GlanceRow {
  @Param days: GlanceDay[] = [];
  @Event onTap: () => void = () => {
  };

  build() {
    Row() {
      SymbolGlyph(Icons.calendar)
        .fontSize(Size.icon)
        .fontColor([AppColors.brand])
        .margin({ right: Space.xs })
        .accessibilityText($r('app.string.overview'))
      ForEach(this.days, (d: GlanceDay, i: number) => {
        Text(d.label)
          .id(`glance_day_${i}`)
          .layoutWeight(1)
          .height(32)
          .textAlign(TextAlign.Center)
          .fontSize(Type.secondary)
          .fontColor(AppColors.textPrimary)
          .borderRadius(16)
          .backgroundColor(d.marked ? AppColors.brandSoft : Color.Transparent)
      }, (d: GlanceDay, i: number) => `${i}_${d.label}_${d.marked}`)
    }
    .id('glance_row')
    .width('100%')
    .height(Size.row)
    .padding({ left: Space.m, right: Space.xs })
    .borderRadius(Radius.m)
    .backgroundColor(AppColors.surface)
    .border({ width: 2, color: AppColors.divider })
    .onClick(() => {
      this.onTap();
    })
  }
}
