// The content of the statistics sheet (the original's StatsBottomSheet): the title, the stats as one text with a
// blank line between them, and the number of events, which says what it counts when tapped.
import { AppColors, Radius, Space, Type } from '../../theme/Theme';
import { EventFormat } from '../../common/EventFormat';

@ComponentV2
export struct StatsSheetContent {
  @Param text: string = '';
  @Param count: number = 0;

  build() {
    Column({ space: Space.m }) {
      Text(this.text)
        .id('stats_sheet_text')
        .width('100%')
        .constraintSize({ minHeight: 24 })
        .fontSize(Type.body)
        .fontColor(AppColors.textPrimary)
      Row() {
        Blank()
        Text(`${this.count}`)
          .id('stats_sheet_count')
          .constraintSize({ minWidth: 80, minHeight: 80 })
          .textAlign(TextAlign.Center)
          .fontSize(Type.display)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.brand)
          .borderRadius(Radius.pill * 2)
          .backgroundColor(AppColors.brandSoft)
          .accessibilityText($r('app.string.event_details'))
          .onClick(() => {
            this.getUIContext().getPromptAction().showToast({
              message: EventFormat.plural('stats_total', this.count)
            });
          })
        Blank()
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: Space.l, right: Space.l })
  }
}
