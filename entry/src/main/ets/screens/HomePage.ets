// Screen "Home": Every event in one list grouped by the month of its next occurrence (a pill header 'DECEMBER - 2026' per month), each row with the person's name, the original date with the age now and next, and a star to make it a favorite. Above the list the next-event card (names, date and days left, years) and a search bar whose end icon opens the event-type selector. The New event button opens the insert sheet. Before there is an event: the card says 'No events to show!' and the list's place says 'No events! Start adding one using the button below!'.
// Keep the root id 'page_Home', the pathStack consumer and this frame (Stack > Column > AppBar, then
// the content): the factory's walker and the navigation host rely on them. A floating button and the kit's
// overlay parts (ConfirmDialog, ContentDialog, BottomSheet, NavDrawer) go last in the Stack.
// The original has no title bar on Home: the AppBar is left out, as the guide says for a port.
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppColors, Size, Space } from '../theme/Theme';
import { ConfirmDialog, EmptyState, Icons, Snackbar } from '../kit/Kit';
import { HomeShown } from '../common/BackBridge';
import { BottomNav } from '../common/BottomNav';
import { InsertEventSheet, typeSymbol } from '../common/InsertEventSheet';
import {
  alphabetically, Day, daysLeft, EventFormat, formatName, letterHeader, originalDay, rowDateLine, yearsNext
} from '../common/EventFormat';
import { Event } from '../model/Event';
import { EventStore } from '../model/EventStore';
import { SettingsStore } from '../model/SettingsStore';
import { watchAutoExport } from '../common/Backup';
import { vibrateTap } from '../common/Haptics';
import { EventRowView, MonthHeader } from '../components/home/EventRowView';
import { NextEventCard } from '../components/home/NextEventCard';

/** One line of the list: a month header or an event. */
class HomeItem {
  key: string = '';
  header: string = '';
  event: Event | null = null;
  /** The index among the headers, or among the events. */
  index: number = 0;
  name: string = '';
  dateLine: string = '';
}

@ComponentV2
export struct HomePage {
  @Consumer('pathStack') pathStack: NavPathStack = new NavPathStack();
  @Local items: HomeItem[] = [];
  @Local total: number = 0;
  @Local shown: number = 0;
  @Local query: string = '';
  @Local typeFilter: string = '';
  @Local selectorOpen: boolean = false;
  @Local collapsed: boolean = false;
  @Local sheetShown: boolean = false;
  @Local cardTitle: string = '';
  @Local cardSubtitle: string = '';
  @Local cardDescription: string = '';
  @Local cardSymbol: Resource = Icons.person;
  @Local snackMessage: string = '';
  @Local snackAction: string = '';
  @Local snackIsUndo: boolean = false;
  @Local pending: Event | null = null;
  @Local hideImages: boolean = false;
  private alphabetical: boolean = false;
  @Local deleteSearch: boolean = false;
  @Local hideScroll: boolean = false;
  @Local navHidden: boolean = false;
  @Local confirmDelete: boolean = false;
  private shownIds: number[] = [];
  private settings: SettingsStore = SettingsStore.getInstance();
  private snackTimer: number = -1;
  private store: EventStore = EventStore.getInstance();

  aboutToAppear(): void {
    this.collapsed = this.store.isCardCollapsed();
    const ctx = this.getUIContext().getHostContext();
    if (ctx !== undefined) {
      watchAutoExport(ctx, () => this.settings.getFlag('auto_export'));
    }
    HomeShown.set(() => {
      this.reload();
    });
    this.reload();
  }

  aboutToDisappear(): void {
    HomeShown.set(null);
    clearTimeout(this.snackTimer);
  }

  private async reload(): Promise<void> {
    try {
      const all = await this.store.list();
      const filtered = (this.query === '' && this.typeFilter === '') ? all :
        await this.store.search(this.query, this.typeFilter);
      this.hideImages = this.settings.getFlag('hide_images');
      this.alphabetical = this.settings.getFlag('order_alphabetically');
      this.deleteSearch = this.settings.getFlag('delete_search');
      this.hideScroll = this.settings.getFlag('hide_scroll');
      this.navHidden = false;
      this.total = all.length;
      this.shown = filtered.length;
      this.shownIds = filtered.map((e: Event) => e.id);
      this.items = this.buildItems(this.alphabetical ? alphabetically(filtered) : filtered);
      this.fillCard(filtered);
    } catch (e) {
      hilog.error(0x0001, 'Home', 'load failed: %{public}s', JSON.stringify(e));
      this.showSnack(EventFormat.str('load_failed'), '', false);
    }
    if (this.store.lastDeleted() !== null) {
      this.showSnack(EventFormat.str('deleted'), EventFormat.str('cancel'), true);
    }
  }

  private buildItems(events: Event[]): HomeItem[] {
    const out: HomeItem[] = [];
    const today = Day.today();
    let lastHeader = '';
    let headers = 0;
    events.forEach((e: Event, i: number) => {
      const header = this.alphabetical ? letterHeader(e) : EventFormat.monthHeader(EventStore.nextOf(e));
      if (header !== lastHeader) {
        const h = new HomeItem();
        h.header = header;
        h.index = headers++;
        h.key = `h_${h.index}_${header}`;
        out.push(h);
        lastHeader = header;
      }
      const item = new HomeItem();
      item.event = e;
      item.index = i;
      item.name = formatName(e);
      item.dateLine = rowDateLine(e, today);
      item.key = `e_${i}_${e.id}_${item.name}_${item.dateLine}_${e.favorite}_${e.type}`;
      out.push(item);
    });
    return out;
  }

  private ageText(e: Event): string {
    if (e.type === 'NAME_DAY') {
      return EventFormat.str('name_day');
    }
    if (!e.yearMatter) {
      return EventFormat.str('unknown');
    }
    return `${yearsNext(originalDay(e))}`;
  }

  private fillCard(events: Event[]): void {
    if (events.length === 0) {
      this.cardSymbol = Icons.person;
      if (this.total > 0) {
        this.cardTitle = EventFormat.str('search_no_result_title');
        this.cardSubtitle = EventFormat.str('search_no_result_description');
        this.cardDescription = '';
      } else {
        this.cardTitle = EventFormat.str('next_event');
        this.cardSubtitle = EventFormat.str('no_next_event');
        this.cardDescription = EventFormat.str('no_next_event_description');
      }
      return;
    }
    const first = EventStore.nextOf(events[0]);
    const next = events.filter((e: Event) => EventStore.nextOf(e).epochDay() === first.epochDay());
    let names = '';
    let ages = '';
    next.forEach((e: Event, i: number) => {
      if (i === 0) {
        names = formatName(e);
        ages = this.ageText(e);
      } else if (i <= 2) {
        names += `, ${formatName(e)}`;
        ages += `, ${this.ageText(e)}`;
      } else if (i === 3) {
        names += ` ${EventFormat.str('event_others')}`;
        ages += '...';
      }
    });
    this.cardTitle = names;
    this.cardSubtitle = EventFormat.str('next_date_line', EventFormat.fullDate(first),
      EventFormat.daysRemaining(daysLeft(originalDay(next[0]))));
    this.cardDescription = EventFormat.str('years_line', ages);
    this.cardSymbol = next.every((e: Event) => e.type === next[0].type) ? typeSymbol(next[0].type) : Icons.gift;
  }

  private showSnack(message: string, action: string, isUndo: boolean): void {
    clearTimeout(this.snackTimer);
    this.snackMessage = message;
    this.snackAction = action;
    this.snackIsUndo = isUndo;
    this.snackTimer = setTimeout(() => {
      this.hideSnack();
    }, 6000);
  }

  private hideSnack(): void {
    clearTimeout(this.snackTimer);
    if (this.snackIsUndo) {
      this.store.clearLastDeleted();
    }
    this.snackMessage = '';
    this.snackAction = '';
    this.snackIsUndo = false;
    this.pending = null;
  }

  private async onSnackAction(): Promise<void> {
    try {
      if (this.snackIsUndo) {
        await this.store.undoDelete();
        this.hideSnack();
      } else if (this.pending !== null) {
        const target = this.pending;
        this.hideSnack();
        await this.store.remove(target.id);
        this.showSnack(EventFormat.str('deleted'), EventFormat.str('cancel'), true);
      }
      await this.reload();
    } catch (e) {
      hilog.error(0x0001, 'Home', 'action failed: %{public}s', JSON.stringify(e));
      this.showSnack(EventFormat.str('save_failed'), '', false);
    }
  }

  /** "Delete search selection": every result of the search, with undo. */
  private async deleteResults(): Promise<void> {
    try {
      await this.store.removeMany(this.shownIds);
      await this.reload();
      this.showSnack(EventFormat.str('deleted'), EventFormat.str('cancel'), true);
    } catch (e) {
      hilog.error(0x0001, 'Home', 'delete failed: %{public}s', JSON.stringify(e));
      this.showSnack(EventFormat.str('save_failed'), '', false);
    }
  }

  private async toggleFavorite(e: Event): Promise<void> {
    try {
      await this.store.setFavorite(e.id, !e.favorite);
      await this.reload();
    } catch (err) {
      hilog.error(0x0001, 'Home', 'favorite failed: %{public}s', JSON.stringify(err));
      this.showSnack(EventFormat.str('save_failed'), '', false);
    }
  }

  private openDetails(e: Event): void {
    this.hideSnack();
    this.pathStack.pushPathByName('Details', `${e.id}`);
  }

  private quickStat(e: Event): void {
    this.pending = e;
    this.showSnack(EventFormat.daysRemaining(daysLeft(originalDay(e))), EventFormat.str('delete_event'), false);
  }

  private async toggleCards(): Promise<void> {
    vibrateTap();
    this.collapsed = !this.collapsed;
    try {
      await this.store.setCardCollapsed(this.collapsed);
    } catch (e) {
      hilog.error(0x0001, 'Home', 'collapse not saved: %{public}s', JSON.stringify(e));
      this.showSnack(EventFormat.str('save_failed'), '', false);
    }
  }

  @Builder
  cardToggle() {
    Button({ type: ButtonType.Circle }) {
      SymbolGlyph(this.collapsed ? Icons.chevronDown : Icons.chevronUp)
        .fontSize(Size.icon)
        .fontColor([AppColors.onBrand])
    }
    .id('card_toggle')
    .width(Size.tap)
    .height(Size.tap)
    .backgroundColor(AppColors.brand)
    .border({ width: 4, color: AppColors.background })
    .accessibilityText($r('app.string.hide_cards'))
    .onClick(() => {
      this.toggleCards();
    })
  }

  @Builder
  eventList() {
    List() {
      Repeat<HomeItem>(this.items)
        .each((ri: RepeatItem<HomeItem>) => {
          ListItem() {
            if (ri.item.event === null) {
              MonthHeader({ index: ri.item.index, title: ri.item.header })
            } else {
              EventRowView({
                index: ri.item.index,
                name: ri.item.name,
                dateLine: ri.item.dateLine,
                type: ri.item.event.type,
                favorite: ri.item.event.favorite,
                hideImage: this.hideImages,
                onOpen: () => {
                  const ev = ri.item.event;
                  if (ev !== null) {
                    this.openDetails(ev);
                  }
                },
                onLongPress: () => {
                  const ev = ri.item.event;
                  if (ev !== null) {
                    this.quickStat(ev);
                  }
                },
                onStar: () => {
                  const ev = ri.item.event;
                  if (ev !== null) {
                    this.toggleFavorite(ev);
                  }
                }
              })
            }
          }
        })
        .key((item: HomeItem) => item.key)
        .virtualScroll()
    }
    .id('event_list')
    .onDidScroll((offset: number) => {
      if (this.hideScroll && Math.abs(offset) > 2) {
        this.navHidden = offset > 0;
      }
    })
    .width('100%')
    .layoutWeight(1)
    .padding({ bottom: Space.l })
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        Stack({ alignContent: Alignment.Top }) {
          if (!this.collapsed) {
            NextEventCard({
              title: this.cardTitle,
              subtitle: this.cardSubtitle,
              description: this.cardDescription,
              symbol: this.cardSymbol,
              query: this.query,
              selectorOpen: this.selectorOpen,
              selectedType: this.typeFilter,
              onQuery: (q: string) => {
                this.query = q;
                this.reload();
              },
              onOpenSelector: () => {
                this.selectorOpen = true;
              },
              onCloseSelector: () => {
                this.selectorOpen = false;
                this.typeFilter = '';
                this.reload();
              },
              onPickType: (t: string) => {
                this.typeFilter = t;
                this.reload();
              }
            })
              .margin({ top: Size.tap / 2 })
          }
          this.cardToggle()
        }
        .width('100%')
        .padding({ left: Space.l, right: Space.l, top: Space.s })

        if (this.total === 0) {
          EmptyState({ symbol: Icons.closeCircle, title: $r('app.string.no_events'), eid: 'empty_state' })
        } else {
          this.eventList()
        }
        if (!this.navHidden) {
          BottomNav({
            current: 'home',
            deleteMode: this.deleteSearch && (this.query !== '' || this.typeFilter !== '') && this.shown > 0,
            onHome: () => {
            },
            onFavorites: () => {
              this.hideSnack();
              this.pathStack.pushPathByName('Favorites', '');
            },
            onSettings: () => {
              this.hideSnack();
              this.pathStack.pushPathByName('Settings', '');
            },
            onAdd: () => {
              this.sheetShown = true;
            },
            onDelete: () => {
              this.confirmDelete = true;
            }
          })
        }
      }
      .width('100%')
      .height('100%')
      .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])

      if (this.snackMessage !== '') {
        Snackbar({
          message: this.snackMessage,
          actionLabel: this.snackAction,
          eid: 'snackbar',
          messageId: 'snackbar_text',
          actionId: this.snackIsUndo ? 'undo_action' : 'snackbar_action',
          onAction: () => {
            this.onSnackAction();
          }
        })
      }
      ConfirmDialog({
        shown: this.confirmDelete,
        title: $r('app.string.delete_db_dialog_title'),
        message: $r('app.string.delete_search_confirm'),
        destructive: true,
        onConfirm: () => {
          this.confirmDelete = false;
          this.deleteResults();
        },
        onCancel: () => {
          this.confirmDelete = false;
        }
      })
      InsertEventSheet({
        shown: this.sheetShown,
        editing: null,
        onClose: () => {
          this.sheetShown = false;
        },
        onSaved: (ev: Event) => {
          this.sheetShown = false;
          this.query = '';
          this.typeFilter = '';
          this.selectorOpen = false;
          this.reload();
        }
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppColors.background)
    .id('page_Home')
  }
}
