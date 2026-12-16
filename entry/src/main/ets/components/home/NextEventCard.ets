// The card at the top of Home (the original's homeCard): the next event's names, its date with the days left,
// and the years; with no event, "Next event" and what to do; with a search that finds nothing, that it found
// nothing. Under it, in the same outline, the search bar or the event-type selector.
import { AppColors, Radius, Size, Space, Type } from '../../theme/Theme';
import { IconButton, Icons } from '../../kit/Kit';
import { EVENT_TYPES, EventFormat } from '../../common/EventFormat';
import { typeSymbol } from '../../common/InsertEventSheet';

@ComponentV2
export struct NextEventCard {
  @Param title: string = '';
  @Param subtitle: string = '';
  @Param description: string = '';
  @Param symbol: Resource = Icons.person;
  @Param query: string = '';
  @Param selectorOpen: boolean = false;
  /** The type picked in the selector, '' for none. */
  @Param selectedType: string = '';
  @Event onQuery: (q: string) => void = (q: string) => {
  };
  @Event onOpenSelector: () => void = () => {
  };
  @Event onCloseSelector: () => void = () => {
  };
  @Event onPickType: (t: string) => void = (t: string) => {
  };

  @Builder
  searchBar() {
    Row({ space: Space.s }) {
      SymbolGlyph(Icons.search)
        .fontSize(Size.icon)
        .fontColor([AppColors.brand])
        .margin({ left: Space.m })
      TextInput({ text: this.query, placeholder: $r('app.string.search_event') })
        .id('search_input')
        .layoutWeight(1)
        .height(Size.button)
        .fontSize(Type.body)
        .backgroundColor(Color.Transparent)
        .placeholderColor(AppColors.textTertiary)
        .onChange((v: string) => {
          if (v !== this.query) {
            this.onQuery(v);
          }
        })
      if (this.query === '') {
        IconButton({
          symbol: Icons.chevronLeft,
          label: $r('app.string.event_type_hint'),
          eid: 'type_toggle',
          tint: AppColors.brand,
          onTap: () => {
            this.onOpenSelector();
          }
        })
      } else {
        IconButton({
          symbol: Icons.closeCircle,
          label: $r('app.string.cancel'),
          eid: 'search_clear',
          tint: AppColors.brand,
          onTap: () => {
            this.onQuery('');
          }
        })
      }
    }
    .width('100%')
    .height(Size.row)
    .padding({ right: Space.s })
  }

  @Builder
  typeSelector() {
    Row() {
      ForEach(EVENT_TYPES, (t: string) => {
        Button({ type: ButtonType.Normal }) {
          SymbolGlyph(typeSymbol(t))
            .fontSize(Size.icon)
            .fontColor([this.selectedType === t ? AppColors.textPrimary : AppColors.icon])
        }
        .id(`type_${t === 'DEATH' ? 'death' : t.toLowerCase()}`)
        .layoutWeight(1)
        .height('100%')
        .borderRadius(0)
        .backgroundColor(this.selectedType === t ? AppColors.brandSoft : Color.Transparent)
        .accessibilityText(EventFormat.typeName(t))
        .onClick(() => {
          this.onPickType(this.selectedType === t ? '' : t);
        })
      }, (t: string) => t)
      Button({ type: ButtonType.Normal }) {
        SymbolGlyph(Icons.chevronRight)
          .fontSize(Size.icon)
          .fontColor([AppColors.brand])
      }
      .id('type_close')
      .layoutWeight(1)
      .height('100%')
      .borderRadius(0)
      .backgroundColor(AppColors.field)
      .accessibilityText($r('app.string.cancel'))
      .onClick(() => {
        this.onCloseSelector();
      })
    }
    .width('100%')
    .height(Size.row)
  }

  build() {
    Column() {
      Row({ space: Space.m }) {
        Column({ space: Space.s }) {
          Text(this.title)
            .id('next_title')
            .fontSize(Type.title)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.textPrimary)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
            .constraintSize({ minHeight: 24 })
          Text(this.subtitle)
            .id('next_subtitle')
            .fontSize(Type.secondary)
            .fontColor(AppColors.textPrimary)
            .width('100%')
            .constraintSize({ minHeight: 20 })
          Text(this.description)
            .id('next_description')
            .fontSize(Type.secondary)
            .fontColor(AppColors.textPrimary)
            .width('100%')
            .constraintSize({ minHeight: 20 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        SymbolGlyph(this.symbol)
          .fontSize(Size.icon * 2.5)
          .fontColor([AppColors.iconSecondary])
      }
      .width('100%')
      .padding({ left: Space.l, right: Space.l, top: Space.xl, bottom: Space.l })

      Column() {
        if (this.selectorOpen) {
          this.typeSelector()
        } else {
          this.searchBar()
        }
      }
      .width('100%')
      .borderRadius(Radius.pill)
      .clip(true)
      .border({ width: 1.5, color: AppColors.divider, radius: Radius.pill })
    }
    .id('next_card')
    .width('100%')
    .borderRadius(Radius.pill)
    .border({ width: 1.5, color: AppColors.divider, radius: Radius.pill })
  }
}
