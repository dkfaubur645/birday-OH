// One label/value line of the details: the label right-aligned in the left half, the value left-aligned in the right.
import { AppColors, Space, Type } from '../../theme/Theme';

@ComponentV2
export struct InfoRow {
  @Param @Require label: ResourceStr;
  @Param value: string = '';
  @Param @Require eid: string;

  build() {
    Row({ space: Space.m }) {
      Text(this.label)
        .layoutWeight(1)
        .textAlign(TextAlign.End)
        .fontSize(Type.body)
        .fontColor(AppColors.textSecondary)
      Text(this.value)
        .id(this.eid)
        .layoutWeight(1)
        .textAlign(TextAlign.Start)
        .constraintSize({ minHeight: 24 })
        .fontSize(Type.body)
        .fontColor(AppColors.textPrimary)
    }
    .width('100%')
    .padding({ left: Space.l, right: Space.l })
  }
}
