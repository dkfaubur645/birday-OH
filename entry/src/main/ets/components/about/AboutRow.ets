// One row of the About screen: a symbol, a title with a line under it, and a chevron when it opens something.
import { AppColors, Size, Space, Type } from '../../theme/Theme';
import { Icons } from '../../kit/Kit';

@ComponentV2
export struct AboutRow {
  @Param @Require symbol: Resource;
  @Param title: ResourceStr = '';
  @Param subtitle: ResourceStr = '';
  /** The id of the line under the title, for a flow that reads it. */
  @Param subtitleId: string = '';
  @Param chevron: boolean = true;
  /** The row's id (the tap target). */
  @Param eid: string = '';
  @Event onTap: () => void = () => {
  };

  build() {
    Row({ space: Space.l }) {
      SymbolGlyph(this.symbol)
        .fontSize(Size.icon)
        .fontColor([AppColors.iconSecondary])
      Column({ space: Space.xs }) {
        Text(this.title)
          .fontSize(Type.body)
          .fontColor(AppColors.textPrimary)
          .width('100%')
        if (this.subtitle !== '') {
          Text(this.subtitle)
            .id(this.subtitleId)
            .fontSize(Type.secondary)
            .fontColor(AppColors.textSecondary)
            .width('100%')
            .constraintSize({ minHeight: 24 })
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      if (this.chevron) {
        SymbolGlyph(Icons.chevronRight)
          .fontSize(Size.icon - 4)
          .fontColor([AppColors.iconSecondary])
      }
    }
    .id(this.eid)
    .width('100%')
    .constraintSize({ minHeight: Size.row })
    .padding({ left: Space.l, right: Space.l, top: Space.s, bottom: Space.s })
    .onClick(() => {
      this.onTap();
    })
  }
}
