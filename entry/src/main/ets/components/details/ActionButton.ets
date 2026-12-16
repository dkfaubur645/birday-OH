// A full-width outlined button of the details screen: the icon at its start, the label centred.
import { AppColors, Radius, Size, Space, Type } from '../../theme/Theme';

@ComponentV2
export struct ActionButton {
  @Param @Require symbol: Resource;
  @Param @Require label: ResourceStr;
  @Param @Require eid: string;
  @Event onTap: () => void = () => {
  };

  build() {
    Button() {
      Row() {
        SymbolGlyph(this.symbol)
          .fontSize(Size.icon)
          .fontColor([AppColors.brand])
        Text(this.label)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
          .fontSize(Type.body)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.brand)
        Blank()
          .width(Size.icon)
      }
      .width('100%')
      .padding({ left: Space.l, right: Space.l })
    }
    .id(this.eid)
    .type(ButtonType.Normal)
    .width('100%')
    .height(Size.button)
    .backgroundColor(AppColors.surface)
    .borderRadius(Radius.pill)
    .border({ width: 1, color: AppColors.brand, radius: Radius.pill })
    .onClick(() => {
      this.onTap();
    })
  }
}
