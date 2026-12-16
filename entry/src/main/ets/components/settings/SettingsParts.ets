// The parts of the Settings screen: a section header that folds, a row of a title and its description, and a
// switch row (a tap anywhere on it toggles).
import { AppColors, Size, Space, Type } from '../../theme/Theme';
import { Icons } from '../../kit/Kit';
import { vibrateTap } from '../../common/Haptics';
import { SwitchDef } from './SettingsDefs';

@ComponentV2
export struct SettingsSectionHeader {
  @Param @Require symbol: Resource;
  @Param title: ResourceStr = '';
  @Param eid: string = '';
  @Param isOpen: boolean = false;
  @Event onTap: () => void = () => {
  };

  build() {
    Row({ space: Space.m }) {
      SymbolGlyph(this.symbol)
        .fontSize(Size.icon)
        .fontColor([AppColors.brand])
      Text(this.title)
        .fontSize(Type.subtitle)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.brand)
        .layoutWeight(1)
      SymbolGlyph(this.isOpen ? Icons.chevronUp : Icons.chevronDown)
        .fontSize(Size.icon)
        .fontColor([AppColors.iconSecondary])
    }
    .id(this.eid)
    .width('100%')
    .height(40)
    .padding({ left: Space.l, right: Space.l })
    .onClick(() => {
      vibrateTap();
      this.onTap();
    })
  }
}

@ComponentV2
export struct SettingsTextRow {
  @Param title: ResourceStr = '';
  @Param description: ResourceStr = '';
  @Param eid: string = '';
  /** The id of the description's text, when a flow reads it. */
  @Param valueId: string = '';
  @Event onTap: () => void = () => {
  };

  build() {
    Column({ space: 2 }) {
      Text(this.title)
        .fontSize(Type.body)
        .fontColor(AppColors.textPrimary)
        .width('100%')
      Text(this.description)
        .id(this.valueId)
        .fontSize(Type.caption)
        .fontColor(AppColors.textSecondary)
        .width('100%')
        .constraintSize({ minHeight: 16 })
    }
    .id(this.eid)
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .constraintSize({ minHeight: 48 })
    .padding({ left: Space.l, right: Space.l, top: Space.xs, bottom: Space.xs })
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      vibrateTap();
      this.onTap();
    })
  }
}

@ComponentV2
export struct SettingsSwitchRow {
  @Param @Require def: SwitchDef;
  @Event onToggle: (isOn: boolean) => void = (isOn: boolean) => {
  };

  build() {
    Row({ space: Space.m }) {
      Column({ space: 2 }) {
        Text(this.def.title)
          .fontSize(Type.body)
          .fontColor(AppColors.textPrimary)
          .width('100%')
        Text(this.def.on ? this.def.descOn : this.def.descOff)
          .fontSize(Type.caption)
          .fontColor(AppColors.textSecondary)
          .width('100%')
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Toggle({ type: ToggleType.Switch, isOn: this.def.on })
        .size({ width: Size.switchWidth, height: Size.switchHeight })
        .selectedColor(AppColors.brand)
        .responseRegion({ x: -Space.s, y: -Space.m, width: Size.switchWidth + 2 * Space.s,
          height: Size.switchHeight + 2 * Space.m })
        .onChange((isOn: boolean) => {
          if (isOn !== this.def.on) {
            this.onToggle(isOn);
          }
        })
    }
    .id(this.def.eid)
    .width('100%')
    .constraintSize({ minHeight: 48 })
    .padding({ left: Space.l, right: Space.l, top: Space.xs, bottom: Space.xs })
    .onClick(() => {
      this.onToggle(!this.def.on);
    })
  }
}
