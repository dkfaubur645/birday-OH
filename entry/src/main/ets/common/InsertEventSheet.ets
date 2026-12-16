// The insert sheet of the original (InsertEventBottomSheet): the type, the first and last name, the date and
// whether the year counts. Home opens it empty (Insert event); Details opens it with the event (Update event).
// The date is typed as mm/dd/yyyy (the original's picker has the same text mode) or picked from the calendar.
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppColors, Radius, Size, Space, Type } from '../theme/Theme';
import { IconButton, Icons, PrimaryButton, TextButton, TextField } from '../kit/Kit';
import { Event as BirdayEvent } from '../model/Event';
import { SymbolGlyphModifier } from '@kit.ArkUI';
import { EventStore } from '../model/EventStore';
import { Day, EVENT_TYPES, EventFormat, pad2 } from './EventFormat';

/** The symbol the original shows for a type. */
export function typeSymbol(type: string): Resource {
  switch (type) {
    case 'ANNIVERSARY': return Icons.heart;
    case 'DEATH': return Icons.flag;
    case 'NAME_DAY': return Icons.person;
    case 'OTHER': return Icons.star;
    default: return Icons.gift;
  }
}

/** "12201990" or "12/20/1990" as the field shows it: "12/20/1990". */
export function formatDateDigits(raw: string): string {
  const digits = raw.replace(/[^0-9]/g, '').substring(0, 8);
  if (digits.length <= 2) {
    return digits;
  }
  if (digits.length <= 4) {
    return `${digits.substring(0, 2)}/${digits.substring(2)}`;
  }
  return `${digits.substring(0, 2)}/${digits.substring(2, 4)}/${digits.substring(4)}`;
}

/** The day of a field written mm/dd/yyyy, or null while it is not a valid date. */
export function parseDateField(text: string): Day | null {
  const digits = text.replace(/[^0-9]/g, '');
  if (digits.length !== 8) {
    return null;
  }
  const month = Number(digits.substring(0, 2));
  const day = Number(digits.substring(2, 4));
  const year = Number(digits.substring(4));
  if (!Day.isValid(year, month, day) || year < 1000) {
    return null;
  }
  return new Day(year, month, day);
}

@ComponentV2
export struct InsertEventSheet {
  @Param @Require shown: boolean;
  /** The event to edit; null inserts a new one. */
  @Param editing: BirdayEvent | null = null;
  @Event onClose: () => void = () => {
  };
  /** After a save: the event as stored. */
  @Event onSaved: (ev: BirdayEvent) => void = (ev: BirdayEvent) => {
  };
  @Local type: string = 'BIRTHDAY';
  @Local name: string = '';
  @Local surname: string = '';
  @Local dateText: string = '';
  @Local yearMatter: boolean = true;
  @Local saving: boolean = false;
  @Local typeMenuShown: boolean = false;
  @Local dateTouched: boolean = false;

  @Monitor('shown')
  onShownChange(): void {
    if (this.shown) {
      this.reset();
    }
  }

  aboutToAppear(): void {
    this.reset();
  }

  private reset(): void {
    const ev = this.editing;
    this.saving = false;
    this.dateTouched = false;
    if (ev === null) {
      this.type = 'BIRTHDAY';
      this.name = '';
      this.surname = '';
      this.dateText = '';
      this.yearMatter = true;
      return;
    }
    this.type = ev.type;
    this.name = ev.name;
    this.surname = ev.surname;
    this.yearMatter = ev.yearMatter;
    const d = Day.parse(ev.originalDate);
    this.dateText = d === null ? '' : `${pad2(d.month)}/${pad2(d.day)}/${d.year}`;
  }

  private canSave(): boolean {
    return this.name.trim() !== '' && parseDateField(this.dateText) !== null && !this.saving;
  }

  private dateError(): ResourceStr {
    if (!this.dateTouched || this.dateText === '') {
      return '';
    }
    const digits = this.dateText.replace(/[^0-9]/g, '');
    if (digits.length < 8) {
      return '';
    }
    return parseDateField(this.dateText) === null ? $r('app.string.invalid_date') : '';
  }

  private async save(): Promise<void> {
    const day = parseDateField(this.dateText);
    if (day === null || this.name.trim() === '') {
      return;
    }
    this.saving = true;
    const store = EventStore.getInstance();
    try {
      const editing = this.editing;
      let saved: BirdayEvent;
      if (editing === null) {
        saved = await store.add(this.type, this.name, this.surname, day.iso(), this.yearMatter);
      } else {
        const next = BirdayEvent.fromJSON(editing.toJSON());
        next.type = this.type;
        next.name = this.name;
        next.surname = this.surname;
        next.originalDate = day.iso();
        next.yearMatter = this.yearMatter;
        await store.update(next);
        saved = (await store.getById(next.id)) ?? next;
      }
      this.saving = false;
      this.getUIContext().getFocusController().clearFocus();
      this.onSaved(saved);
    } catch (e) {
      this.saving = false;
      hilog.error(0x0001, 'InsertEvent', 'save failed: %{public}s', JSON.stringify(e));
      this.getUIContext().getPromptAction().showToast({ message: $r('app.string.save_failed') });
    }
  }

  private pickDate(): void {
    const current = parseDateField(this.dateText) ?? Day.today();
    this.getUIContext().showDatePickerDialog({
      start: new Date(1900, 0, 1),
      end: new Date(2100, 11, 31),
      selected: new Date(current.year, current.month - 1, current.day),
      onDateAccept: (value: Date) => {
        this.dateText = `${pad2(value.getMonth() + 1)}/${pad2(value.getDate())}/${value.getFullYear()}`;
        this.dateTouched = true;
      }
    });
  }

  @Builder
  typeMenu() {
    Menu() {
      ForEach(EVENT_TYPES, (t: string) => {
        MenuItem({ symbolStartIcon: new SymbolGlyphModifier(typeSymbol(t)), content: EventFormat.typeName(t) })
          .id(`insert_type_${t.toLowerCase()}`)
          .onClick(() => {
            this.typeMenuShown = false;
            this.type = t;
          })
      }, (t: string) => t)
    }
  }

  @Builder
  form() {
    Column({ space: Space.m }) {
      Row({ space: Space.m }) {
        SymbolGlyph(Icons.document)
          .fontSize(Size.icon)
          .fontColor([AppColors.brand])
        Text(this.editing === null ? $r('app.string.insert_event') : $r('app.string.edit_event'))
          .fontSize(Type.title)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.textPrimary)
      }
      .width('100%')
      .padding({ bottom: Space.s })

      Row({ space: Space.m }) {
        Stack() {
          SymbolGlyph(typeSymbol(this.type))
            .fontSize(Size.icon * 1.5)
            .fontColor([AppColors.brand])
        }
        .width(56)
        .height(56)
        .borderRadius(28)
        .backgroundColor(AppColors.brandSoft)

        Column({ space: Space.xs }) {
          Text($r('app.string.event_type_hint'))
            .fontSize(Type.caption)
            .fontColor(AppColors.textSecondary)
          Row({ space: Space.s }) {
            Text(EventFormat.typeName(this.type))
              .id('insert_type')
              .fontSize(Type.body)
              .fontColor(AppColors.textPrimary)
              .layoutWeight(1)
              .constraintSize({ minHeight: 24 })
            SymbolGlyph(Icons.chevronDown)
              .fontSize(Size.icon)
              .fontColor([AppColors.iconSecondary])
          }
          .width('100%')
          .height(Size.button)
          .padding({ left: Space.m, right: Space.s })
          .backgroundColor(AppColors.field)
          .borderRadius(Radius.m)
          .onClick(() => {
            this.typeMenuShown = true;
          })
          .bindMenu(this.typeMenuShown, this.typeMenu(), {
            onDisappear: () => {
              this.typeMenuShown = false;
            }
          })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width('100%')

      TextField({
        text: this.name,
        placeholder: $r('app.string.insert_name_hint'),
        eid: 'name_input',
        onChange: (v: string) => {
          this.name = v;
        }
      })
      TextField({
        text: this.surname,
        placeholder: $r('app.string.insert_surname_hint'),
        eid: 'surname_input',
        onChange: (v: string) => {
          this.surname = v;
        }
      })
      Row({ space: Space.s }) {
        Column() {
          TextField({
            label: $r('app.string.insert_date_hint'),
            text: this.dateText,
            placeholder: $r('app.string.date_format_hint'),
            inputType: InputType.Number,
            error: this.dateError(),
            errorId: 'date_error',
            eid: 'date_input',
            onChange: (v: string) => {
              this.dateText = formatDateDigits(v);
              this.dateTouched = true;
            }
          })
        }
        .layoutWeight(1)

        IconButton({
          symbol: Icons.calendar,
          label: $r('app.string.pick_date'),
          eid: 'date_pick',
          tint: AppColors.brand,
          onTap: () => {
            this.pickDate();
          }
        })
        .margin({ top: Space.l })
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      Row({ space: Space.m }) {
        SymbolGlyph(Icons.calendar)
          .fontSize(Size.icon)
          .fontColor([AppColors.icon])
        Text($r('app.string.consider_year'))
          .fontSize(Type.body)
          .fontColor(AppColors.textPrimary)
          .layoutWeight(1)
        Toggle({ type: ToggleType.Switch, isOn: this.yearMatter })
          .id('year_toggle')
          .selectedColor(AppColors.brand)
          .onChange((on: boolean) => {
            this.yearMatter = on;
          })
      }
      .width('100%')
      .height(Size.row)

      Row({ space: Space.s }) {
        Blank()
        TextButton({
          label: $r('app.string.cancel'),
          eid: 'insert_cancel',
          onTap: () => {
            this.onClose();
          }
        })
        PrimaryButton({
          label: this.editing === null ? $r('app.string.insert_event') : $r('app.string.update_event'),
          eid: 'insert_confirm',
          isEnabled: this.canSave(),
          fill: false,
          busy: this.saving,
          onTap: () => {
            this.save();
          }
        })
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: Space.xl, right: Space.xl, top: Space.s })
  }

  @Builder
  sheetBody() {
    Column() {
      this.form()
    }
    .id('insert_sheet')
    .width('100%')
    .padding({ bottom: Space.xl })
  }

  build() {
    // The system's sheet, as the kit's BottomSheet, but tall: a sheet as tall as its content sits on the bottom
    // edge, where the keyboard of the name field covers the date field under it
    Column()
      .width(0)
      .height(0)
      .bindSheet(this.shown, this.sheetBody(), {
        height: SheetSize.LARGE,
        preferType: SheetType.BOTTOM,
        dragBar: true,
        showClose: false,
        onDisappear: () => {
          this.onClose();
        }
      })
  }
}
