// The original's bottom bar: the tabs (Home, Favorites, Settings) and, at its end, the New event button, which
// becomes a delete button while a search is on and "Delete search selection" is (deleting every result).
// The selected tab shows its icon in a pill with its label under it; the others show the icon alone.
import { AppColors, Radius, Size, Space, Type } from '../theme/Theme';
import { Icons } from '../kit/Kit';
import { vibrateTap } from './Haptics';

@ComponentV2
struct NavTab {
  @Param @Require symbol: Resource;
  @Param label: ResourceStr = '';
  @Param selected: boolean = false;
  @Param eid: string = '';
  @Event onTap: () => void = () => {
  };

  build() {
    Column({ space: Space.xs }) {
      Stack() {
        SymbolGlyph(this.symbol)
          .fontSize(Size.icon)
          .fontColor([this.selected ? AppColors.textPrimary : AppColors.icon])
      }
      .width(64)
      .height(32)
      .borderRadius(16)
      .backgroundColor(this.selected ? AppColors.brandSoft : Color.Transparent)

      if (this.selected) {
        Text(this.label)
          .fontSize(Type.caption)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.textPrimary)
      }
    }
    .id(this.eid)
    .layoutWeight(1)
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .accessibilityText(this.label as string)
    .onClick(() => {
      vibrateTap();
      this.onTap();
    })
  }
}

@ComponentV2
export struct BottomNav {
  /** 'home', 'favorites' or 'settings'. */
  @Param current: string = 'home';
  /** Shows the delete button (id delete_results) in place of New event. */
  @Param deleteMode: boolean = false;
  @Event onSettings: () => void = () => {
  };
  @Event onDelete: () => void = () => {
  };
  @Event onHome: () => void = () => {
  };
  @Event onFavorites: () => void = () => {
  };
  @Event onAdd: () => void = () => {
  };

  build() {
    Row() {
      NavTab({
        symbol: Icons.gift,
        label: $r('app.string.title_home'),
        selected: this.current === 'home',
        eid: 'nav_home',
        onTap: () => {
          this.onHome();
        }
      })
      NavTab({
        symbol: Icons.starFilled,
        label: $r('app.string.title_favorites'),
        selected: this.current === 'favorites',
        eid: 'nav_favorites',
        onTap: () => {
          this.onFavorites();
        }
      })
      NavTab({
        symbol: Icons.settings,
        label: $r('app.string.title_settings'),
        selected: this.current === 'settings',
        eid: 'nav_settings',
        onTap: () => {
          this.onSettings();
        }
      })
      Blank()
        .layoutWeight(1)
      if (this.deleteMode) {
        Button({ type: ButtonType.Normal }) {
          SymbolGlyph(Icons.delete)
            .fontSize(Size.icon * 1.4)
            .fontColor([AppColors.danger])
        }
        .id('delete_results')
        .width(Size.row)
        .height(Size.row)
        .borderRadius(Radius.l)
        .backgroundColor(AppColors.brandSoft)
        .accessibilityText($r('app.string.delete_search_title'))
        .margin({ right: Space.l })
        .onClick(() => {
          vibrateTap();
          this.onDelete();
        })
      } else {
        this.addButton()
      }
    }
    .width('100%')
    .height(80)
    .backgroundColor(AppColors.surface)
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
  }

  @Builder
  addButton() {
      Button({ type: ButtonType.Normal }) {
        SymbolGlyph(Icons.add)
          .fontSize(Size.icon * 1.4)
          .fontColor([AppColors.textPrimary])
      }
      .id('fab_add')
      .width(Size.row)
      .height(Size.row)
      .borderRadius(Radius.l)
      .backgroundColor(AppColors.brandSoft)
      .accessibilityText($r('app.string.new_event'))
      .margin({ right: Space.l })
      .onClick(() => {
        vibrateTap();
        this.onAdd();
      })
  }
}
