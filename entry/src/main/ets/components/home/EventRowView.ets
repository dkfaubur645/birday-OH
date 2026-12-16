// One row of the home list (the original's event_row): the avatar, the name, the original date with the ages,
// the type's symbol for an event that is not a birthday, and the favorite star.
import { AppColors, Size, Space, Type } from '../../theme/Theme';
import { IconButton, Icons } from '../../kit/Kit';
import { typeSymbol } from '../../common/InsertEventSheet';

@ComponentV2
export struct EventRowView {
  @Param index: number = 0;
  @Param name: string = '';
  @Param dateLine: string = '';
  @Param type: string = 'BIRTHDAY';
  @Param favorite: boolean = false;
  /** "Hide images": the row without its avatar. */
  @Param hideImage: boolean = false;
  @Event onOpen: () => void = () => {
  };
  @Event onLongPress: () => void = () => {
  };
  @Event onStar: () => void = () => {
  };

  build() {
    Row({ space: Space.m }) {
      if (!this.hideImage) {
        Stack() {
          SymbolGlyph(Icons.person)
            .fontSize(Size.icon * 1.4)
            .fontColor([AppColors.textPrimary])
        }
        .id(`event_avatar_${this.index}`)
        .width(48)
        .height(48)
        .borderRadius(24)
        .backgroundColor(AppColors.field)
        .border({ width: 1.5, color: AppColors.iconSecondary, radius: 24 })
      }

      Column({ space: Space.xs }) {
        Row({ space: Space.s }) {
          Text(this.name)
            .id(`event_name_${this.index}`)
            .fontSize(Type.subtitle)
            .fontColor(AppColors.textPrimary)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .flexShrink(1)
          if (this.type !== 'BIRTHDAY') {
            SymbolGlyph(typeSymbol(this.type))
              .id(`event_type_${this.index}`)
              .fontSize(Type.body)
              .fontColor([AppColors.iconSecondary])
          }
        }
        Text(this.dateLine)
          .id(`event_date_${this.index}`)
          .fontSize(Type.secondary)
          .fontColor(AppColors.textPrimary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      IconButton({
        symbol: this.favorite ? Icons.starFilled : Icons.star,
        label: this.favorite ? $r('app.string.remove_favorite') : $r('app.string.add_favorite'),
        eid: `event_fav_${this.index}`,
        tint: this.favorite ? AppColors.iconSecondary : AppColors.brand,
        onTap: () => {
          this.onStar();
        }
      })
    }
    .id(`event_row_${this.index}`)
    .width('100%')
    .padding({ left: Space.l, right: Space.l, top: Space.m, bottom: Space.m })
    .onClick(() => {
      this.onOpen();
    })
    .gesture(LongPressGesture().onAction(() => {
      this.onLongPress();
    }))
  }
}

@ComponentV2
export struct MonthHeader {
  @Param index: number = 0;
  @Param title: string = '';

  build() {
    Row() {
      Row({ space: Space.m }) {
        Circle({ width: 10, height: 10 })
          .fill(AppColors.brand)
        Text(this.title)
          .id(`month_header_${this.index}`)
          .fontSize(Type.secondary)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.textSecondary)
      }
      .padding({ left: Space.l, right: Space.l, top: Space.s, bottom: Space.s })
      .backgroundColor(AppColors.field)
      .borderRadius(16)
    }
    .width('100%')
    .padding({ left: Space.l, top: Space.l, bottom: Space.xs })
  }
}
