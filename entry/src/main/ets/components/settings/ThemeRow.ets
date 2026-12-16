// "App theme" of the Customization section: System default, Dark or Light, picked in a sheet of options
// (theme_opt_<value>); the row's description is the theme in use (set_theme_value).
import { AppColors, Size, Space, Type } from '../../theme/Theme';
import { Icons } from '../../kit/Kit';
import { SettingsStore } from '../../model/SettingsStore';
import { THEME_VALUES } from '../../common/Appearance';
import { SettingsTextRow } from './SettingsParts';

const THEME_LABELS: Resource[] = [$r('app.string.system_theme'), $r('app.string.dark_theme'),
  $r('app.string.light_theme')];

@ComponentV2
export struct ThemeRow {
  @Local value: string = 'system';
  @Local shown: boolean = false;
  private store: SettingsStore = SettingsStore.getInstance();

  aboutToAppear(): void {
    this.value = this.store.getChoice('theme_color');
  }

  private label(value: string): Resource {
    const i = THEME_VALUES.indexOf(value);
    return THEME_LABELS[i < 0 ? 0 : i];
  }

  private pick(value: string): void {
    this.shown = false;
    this.value = value;
    this.store.setChoice('theme_color', value).catch(() => {
      this.getUIContext().getPromptAction().showToast({ message: $r('app.string.save_failed') });
    });
  }

  @Builder
  options() {
    Column() {
      Text($r('app.string.theme_name'))
        .fontSize(Type.title)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.textPrimary)
        .width('100%')
        .padding({ left: Space.l, right: Space.l, bottom: Space.s })
      ForEach(THEME_VALUES, (v: string) => {
        Row({ space: Space.m }) {
          Text(this.label(v))
            .fontSize(Type.body)
            .fontColor(AppColors.textPrimary)
            .layoutWeight(1)
          if (v === this.value) {
            SymbolGlyph(Icons.check)
              .fontSize(Size.icon)
              .fontColor([AppColors.brand])
          }
        }
        .id(`theme_opt_${v}`)
        .width('100%')
        .height(Size.row)
        .padding({ left: Space.l, right: Space.l })
        .onClick(() => {
          this.pick(v);
        })
      }, (v: string) => v)
    }
    .width('100%')
    .padding({ top: Space.s, bottom: Space.xl })
  }

  build() {
    Column() {
      SettingsTextRow({
        title: $r('app.string.theme_name'),
        description: this.label(this.value),
        eid: 'set_theme',
        valueId: 'set_theme_value',
        onTap: () => {
          this.shown = true;
        }
      })
    }
    .width('100%')
    .bindSheet(this.shown, this.options(), {
      height: SheetSize.FIT_CONTENT,
      preferType: SheetType.BOTTOM,
      dragBar: true,
      showClose: false,
      onDisappear: () => {
        this.shown = false;
      }
    })
  }
}
