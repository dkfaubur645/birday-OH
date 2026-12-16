// Screen "Overview": The yearly overview: 'Overview - 2026' and the twelve months of the year as small calendars (a header of week days, the days in a grid), each day that has an event drawn in a filled circle. With Advanced overview on, the title is the year alone, with buttons for the previous and next year.
// Keep the root id 'page_Overview', the pathStack consumer and this frame (Stack > Column > AppBar, then
// the content): the factory's walker and the navigation host rely on them. A floating button and the kit's
// overlay parts (ConfirmDialog, ContentDialog, BottomSheet, NavDrawer) go last in the Stack.
// Push other screens with this.pathStack.pushPathByName(<name>, <string param>).
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppColors, Size, Space, Type } from '../theme/Theme';
import { AppBar, IconButton, Icons, Snackbar } from '../kit/Kit';
import { Day, EventFormat, originalDay, withYear } from '../common/EventFormat';
import { Event } from '../model/Event';
import { EventStore } from '../model/EventStore';
import { SettingsStore } from '../model/SettingsStore';
import { OverviewMonth } from '../components/overview/OverviewMonth';

const MIN_YEAR: number = 1900;
const MAX_YEAR: number = 2100;

@ComponentV2
export struct OverviewPage {
  @Consumer('pathStack') pathStack: NavPathStack = new NavPathStack();
  @Local year: number = Day.today().year;
  @Local advanced: boolean = false;
  @Local failed: boolean = false;
  /** Per month (0..11), the number of events on each day, indexed by the day. */
  @Local counts: number[][] = [];
  private events: Event[] = [];

  aboutToAppear(): void {
    this.counts = this.countsFor(this.year);
  }

  private async reload(): Promise<void> {
    this.advanced = SettingsStore.getInstance().getFlag('advanced_overview');
    try {
      this.events = await EventStore.getInstance().list();
      this.failed = false;
    } catch (e) {
      hilog.error(0x0001, 'Overview', 'load failed: %{public}s', JSON.stringify(e));
      this.events = [];
      this.failed = true;
    }
    this.counts = this.countsFor(this.year);
  }

  private countsFor(year: number): number[][] {
    const out: number[][] = [];
    for (let m = 0; m < 12; m++) {
      const days: number[] = [];
      for (let d = 0; d <= 31; d++) {
        days.push(0);
      }
      out.push(days);
    }
    this.events.forEach((e: Event) => {
      const day = withYear(originalDay(e), year);
      out[day.month - 1][day.day] += 1;
    });
    return out;
  }

  private showYear(year: number): void {
    this.year = Math.min(MAX_YEAR, Math.max(MIN_YEAR, year));
    this.counts = this.countsFor(this.year);
  }

  private todayIn(month: number): number {
    const today = Day.today();
    return today.year === this.year && today.month === month ? today.day : 0;
  }

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.BottomEnd }) {
        Column() {
          AppBar({
            title: this.advanced ? $r('app.string.overview') :
              EventFormat.str('overview_title_year', EventFormat.str('overview'), this.year),
            titleId: this.advanced ? '' : 'overview_title',
            backId: 'overview_back',
            onBack: () => { this.pathStack.pop(); }
          })
          if (this.advanced) {
            Row() {
              IconButton({
                symbol: Icons.chevronLeft,
                label: `${this.year - 1}`,
                eid: 'ov_prev',
                onTap: () => { this.showYear(this.year - 1); }
              })
              Text(`${this.year}`)
                .id('overview_title')
                .layoutWeight(1)
                .height(Size.tap)
                .textAlign(TextAlign.Center)
                .fontSize(Type.title)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppColors.brand)
                .onClick(() => { this.showYear(Day.today().year); })
              IconButton({
                symbol: Icons.chevronRight,
                label: `${this.year + 1}`,
                eid: 'ov_next',
                onTap: () => { this.showYear(this.year + 1); }
              })
            }
            .width('100%')
            .padding({ left: Space.s, right: Space.s })
          }
          Scroll() {
            Column() {
              ForEach([0, 1, 2, 3], (r: number) => {
                Row() {
                  ForEach([0, 1, 2], (c: number) => {
                    OverviewMonth({
                      year: this.year,
                      month: r * 3 + c + 1,
                      counts: this.counts[r * 3 + c] ?? [],
                      todayDay: this.todayIn(r * 3 + c + 1)
                    })
                      .layoutWeight(1)
                  }, (c: number) => `${c}`)
                }
                .width('100%')
              }, (r: number) => `${r}`)
            }
            .width('100%')
            .padding({ left: Space.xs, right: Space.xs, bottom: Space.l })
            .constraintSize({ minHeight: '100%' })
            .justifyContent(FlexAlign.SpaceEvenly)
          }
          .align(Alignment.Top)
          .layoutWeight(1)
          .width('100%')
        }
        .width('100%')
        .height('100%')
        if (this.failed) {
          Snackbar({ message: $r('app.string.load_failed'), eid: 'overview_error', lifted: false })
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor(AppColors.background)
    }
    .hideTitleBar(true)
    .onShown(() => { this.reload(); })
    .id('page_Overview')
  }
}
