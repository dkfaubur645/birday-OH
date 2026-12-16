// Screen "Details": One event: its name, its original date, the countdown to the next occurrence with its date, the next age, the zodiac and Chinese signs, and the actions Edit event (the insert sheet filled in), Delete event (back to the list, with Undo), Share event (the system share panel) and Notes (a dialog with the event's note).
// Keep the root id 'page_Details', the pathStack consumer and this frame (Stack > Column > the content): the
// factory's walker and the navigation host rely on them. The original has no title bar here: the AppBar is left
// out and the system's Back pops. The kit's overlay parts (ContentDialog) go last in the Stack.
import { common, Want, wantConstant } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { AppColors, Radius, Size, Space, Type } from '../theme/Theme';
import { ContentDialog, Icons } from '../kit/Kit';
import { InsertEventSheet } from '../common/InsertEventSheet';
import { BottomNav } from '../common/BottomNav';
import { daysLeft, EventFormat, formatName, originalDay, yearsNext } from '../common/EventFormat';
import { Event as BirdayEvent } from '../model/Event';
import { EventStore } from '../model/EventStore';
import { SettingsStore } from '../model/SettingsStore';
import { ActionButton } from '../components/details/ActionButton';
import { InfoRow } from '../components/details/InfoRow';
import { daysLived, nextUnbirthday } from '../common/Milestones';
import { shareText } from '../components/details/ShareText';

@ComponentV2
export struct DetailsPage {
  @Consumer('pathStack') pathStack: NavPathStack = new NavPathStack();
  @Local newShown: boolean = false;
  @Local routeParam: string = '';
  @Local loaded: boolean = false;
  @Local event: BirdayEvent | null = null;
  @Local name: string = '';
  @Local birthCaption: string = '';
  @Local birthDate: string = '';
  @Local countdown: string = '';
  @Local nextAge: string = '';
  @Local zodiac: string = '';
  @Local chinese: string = '';
  @Local yearMatter: boolean = true;
  /** "Disable astrology": the zodiac signs are hidden. */
  @Local astrology: boolean = true;
  /** "Days lived milestones" and "Unbirthdays": '' when off or when they do not apply. */
  @Local lived: string = '';
  @Local unbirthday: string = '';
  @Local sheetShown: boolean = false;
  @Local notesShown: boolean = false;
  @Local notesTitle: string = '';
  @Local noteText: string = '';
  private store: EventStore = EventStore.getInstance();

  private async load(): Promise<void> {
    if (this.routeParam === '') {
      return;
    }
    try {
      const found = await this.store.getById(Number(this.routeParam));
      this.event = found;
      if (found !== null) {
        this.fill(found);
      }
    } catch (e) {
      hilog.error(0x0001, 'Details', 'load failed: %{public}s', JSON.stringify(e));
      this.event = null;
      this.toast($r('app.string.load_failed'));
    }
    this.loaded = true;
  }

  private fill(e: BirdayEvent): void {
    const original = originalDay(e);
    this.yearMatter = e.yearMatter;
    this.astrology = !SettingsStore.getInstance().getFlag('disable_astrology');
    this.name = formatName(e);
    this.birthCaption = EventFormat.str(e.type === 'BIRTHDAY' ? 'birth_date' : 'event_date');
    this.birthDate = e.yearMatter ? EventFormat.fullDate(original) : EventFormat.monthDay(original);
    this.countdown = `${EventFormat.daysRemaining(daysLeft(original))}\n${EventFormat.fullDate(EventStore.nextOf(e))}`;
    this.nextAge = `${yearsNext(original)}`;
    this.zodiac = EventFormat.zodiac(original);
    this.chinese = EventFormat.chinese(original);
    const settings = SettingsStore.getInstance();
    const days = settings.getFlag('days_milestones') ? daysLived(e) : -1;
    this.lived = days < 0 ? '' : EventFormat.plural('days_lived_count', days);
    const unb = settings.getFlag('unbirthdays') ? nextUnbirthday(e) : null;
    this.unbirthday = unb === null ? '' : EventFormat.fullDate(unb);
  }

  private toast(message: Resource): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  private async remove(e: BirdayEvent): Promise<void> {
    try {
      await this.store.remove(e.id);
      this.pathStack.pop();
    } catch (err) {
      hilog.error(0x0001, 'Details', 'delete failed: %{public}s', JSON.stringify(err));
      this.toast($r('app.string.save_failed'));
    }
  }

  // OpenHarmony has no system share panel outside HarmonyOS' ShareKit: the text goes to the apps that take
  // 'ohos.want.action.sendData' (the system lets the user pick among them), and to the clipboard when none does.
  private async share(e: BirdayEvent): Promise<void> {
    const text = shareText(e);
    try {
      const params: Record<string, string> = {};
      params[wantConstant.Params.CONTENT_TITLE_KEY] = EventFormat.str('share_event');
      params[wantConstant.Params.SHARE_ABSTRACT_KEY] = text;
      params['ohos.extra.text'] = text;
      const want: Want = {
        action: 'ohos.want.action.sendData',
        type: 'text/plain',
        parameters: params
      };
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      await context.startAbility(want);
    } catch (err) {
      hilog.warn(0x0001, 'Details', 'no app takes the text: %{public}s', JSON.stringify(err));
      await this.copyText(text);
    }
  }

  private async copyText(text: string): Promise<void> {
    try {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
      await pasteboard.getSystemPasteboard().setData(data);
      this.toast($r('app.string.details_copied'));
    } catch (err) {
      hilog.error(0x0001, 'Details', 'share failed: %{public}s', JSON.stringify(err));
      this.toast($r('app.string.share_failed'));
    }
  }

  private openNotes(e: BirdayEvent): void {
    this.noteText = e.notes;
    this.notesTitle = EventFormat.str('notes_title', e.name);
    this.notesShown = true;
  }

  private async saveNotes(e: BirdayEvent): Promise<void> {
    try {
      await this.store.setNotes(e.id, this.noteText.trim());
      this.notesShown = false;
      await this.load();
    } catch (err) {
      hilog.error(0x0001, 'Details', 'notes not saved: %{public}s', JSON.stringify(err));
      this.toast($r('app.string.save_failed'));
    }
  }

  @Builder
  notesContent() {
    Column({ space: Space.xs }) {
      TextArea({ text: this.noteText, placeholder: $r('app.string.write_something') })
        .id('notes_input')
        .maxLength(500)
        .fontSize(Type.body)
        .fontColor(AppColors.textPrimary)
        .backgroundColor(AppColors.field)
        .borderRadius(Radius.m)
        .width('100%')
        .height(140)
        .onChange((value: string) => {
          this.noteText = value;
        })
      Text($r('app.string.notes_counter', this.noteText.length))
        .fontSize(Type.caption)
        .fontColor(AppColors.textSecondary)
        .width('100%')
        .textAlign(TextAlign.End)
    }
    .width('100%')
  }

  @Builder
  header() {
    Row({ space: Space.s }) {
      SymbolGlyph(Icons.gift)
        .fontSize(Size.icon * 1.4)
        .fontColor([AppColors.brand])
      Text(this.name)
        .id('details_name')
        .fontSize(Type.display)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.textPrimary)
        .textAlign(TextAlign.Center)
        .constraintSize({ minHeight: 24, maxWidth: '80%' })
    }
    .justifyContent(FlexAlign.Center)
    .padding({ left: Space.l, right: Space.l })

    Stack() {
      Stack() {
        SymbolGlyph(Icons.person)
          .fontSize(Size.icon * 2.6)
          .fontColor([AppColors.textPrimary])
      }
      .width(84)
      .height(84)
      .borderRadius(42)
      .backgroundColor(AppColors.field)
      .border({ width: 1.5, color: AppColors.iconSecondary, radius: 42 })
    }
    .width(120)
    .height(120)
    .borderRadius(60)
    .backgroundColor(AppColors.brandSoft)
    .border({ width: 4, color: AppColors.brand, radius: 60 })
    .margin({ top: Space.s })

    Text(this.birthCaption)
      .fontSize(Type.body)
      .fontColor(AppColors.textSecondary)
      .margin({ top: Space.s })
    Text(this.birthDate)
      .id('details_birth_date')
      .width('100%')
      .textAlign(TextAlign.Center)
      .constraintSize({ minHeight: 24 })
      .fontSize(Type.subtitle)
      .fontColor(AppColors.textPrimary)
      .margin({ top: Space.xs })
    Divider()
      .color(AppColors.divider)
      .margin({ top: Space.m, left: Space.l, right: Space.l })
    Text(this.countdown)
      .id('details_countdown')
      .width('100%')
      .textAlign(TextAlign.Center)
      .constraintSize({ minHeight: 24 })
      .fontSize(Type.title)
      .fontWeight(FontWeight.Bold)
      .fontColor(AppColors.brand)
      .maxLines(2)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
      .margin({ top: Space.m })
  }

  @Builder
  details() {
    Column({ space: Space.s }) {
      if (this.lived !== '') {
        InfoRow({ label: $r('app.string.days_lived'), value: this.lived, eid: 'details_days_lived' })
      }
      if (this.unbirthday !== '') {
        InfoRow({ label: $r('app.string.next_unbirthday'), value: this.unbirthday, eid: 'details_unbirthday' })
      }
      if (this.yearMatter) {
        InfoRow({ label: $r('app.string.next_age'), value: this.nextAge, eid: 'details_next_age' })
      }
      if (this.astrology) {
        InfoRow({ label: $r('app.string.zodiac_sign'), value: this.zodiac, eid: 'details_zodiac' })
      }
      if (this.yearMatter && this.astrology) {
        InfoRow({ label: $r('app.string.chinese_zodiac_sign'), value: this.chinese, eid: 'details_chinese' })
      }
    }
    .width('100%')
    .margin({ top: Space.s })

    Column({ space: Space.s }) {
      ActionButton({
        symbol: Icons.edit, label: $r('app.string.edit_event'), eid: 'details_edit',
        onTap: () => {
          this.sheetShown = true;
        }
      })
      ActionButton({
        symbol: Icons.delete, label: $r('app.string.delete_event'), eid: 'details_delete',
        onTap: () => {
          const e = this.event;
          if (e !== null) {
            this.remove(e);
          }
        }
      })
      ActionButton({
        symbol: $r('sys.symbol.arrowshape_turn_up_right'), label: $r('app.string.share_event'), eid: 'details_share',
        onTap: () => {
          const e = this.event;
          if (e !== null) {
            this.share(e);
          }
        }
      })
      ActionButton({
        symbol: $r('sys.symbol.doc_text'), label: $r('app.string.notes'), eid: 'details_notes',
        onTap: () => {
          const e = this.event;
          if (e !== null) {
            this.openNotes(e);
          }
        }
      })
    }
    .width('100%')
    .padding({ left: Space.xl, right: Space.xl, top: Space.l, bottom: Space.l })
  }

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.BottomEnd }) {
        Column() {
          if (this.loaded && this.event === null) {
            Text($r('app.string.details_not_found'))
              .id('details_not_found')
              .fontSize(Type.body)
              .fontColor(AppColors.textSecondary)
              .width('100%')
              .textAlign(TextAlign.Center)
              .margin({ top: Space.xxl })
          } else if (this.event !== null) {
            Scroll() {
              Column() {
                this.header()
                this.details()
              }
              .width('100%')
              .padding({ top: Space.s })
            }
            .layoutWeight(1)
            .width('100%')
            .align(Alignment.Top)
            .scrollBar(BarState.Off)
          } else {
            Blank()
              .layoutWeight(1)
          }
          BottomNav({
            current: 'home',
            onHome: () => {
              this.pathStack.pop();
            },
            onSettings: () => {
              this.pathStack.pushPathByName('Settings', '');
            },
            onFavorites: () => {
              this.pathStack.pushPathByName('Favorites', '');
            },
            onAdd: () => {
              this.newShown = true;
            }
          })
        }
        .width('100%')
        .height('100%')
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])

        InsertEventSheet({
          shown: this.newShown,
          editing: null,
          onClose: () => {
            this.newShown = false;
          },
          onSaved: (ev: BirdayEvent) => {
            this.newShown = false;
          }
        })

        InsertEventSheet({
          shown: this.sheetShown,
          editing: this.event,
          onClose: () => {
            this.sheetShown = false;
          },
          onSaved: (ev: BirdayEvent) => {
            this.sheetShown = false;
            this.load();
          }
        })
        ContentDialog({
          shown: this.notesShown,
          title: this.notesTitle,
          confirmLabel: $r('app.string.kit_ok'),
          onConfirm: () => {
            const e = this.event;
            if (e !== null) {
              this.saveNotes(e);
            }
          },
          onClose: () => {
            this.notesShown = false;
          },
          content: () => {
            this.notesContent();
          }
        })
      }
      .width('100%')
      .height('100%')
      .backgroundColor(AppColors.background)
    }
    .hideTitleBar(true)
    .id('page_Details')
    .onReady((ctx: NavDestinationContext) => {
      this.routeParam = ctx.pathInfo.param as string;
      this.load();
    })
    .onShown(() => {
      this.load();
    })
  }
}
