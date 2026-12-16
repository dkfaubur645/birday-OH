// The data layer's contract, from the AppSpec: The settings, in Preferences under the original's keys; read
// synchronously by the formatting and the reminders.
// A screen calls SettingsStore.getInstance().<method>(...). The entry ability awaits init() before the first page shows.
// A method whose storage fails logs the error and rejects (throws).
import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { DisplayPrefs } from '../common/EventFormat';
import { ReminderOptions } from '../common/Reminders';
import { applyTheme } from '../common/Appearance';

const PREFS_NAME = 'birday_settings';
const TAG = 'SettingsStore';
const KEY_DAYS = 'multi_additional_notification';
/** The choices of the additional notification, as the original's list. */
export const ADDITIONAL_DAYS: number[] = [1, 2, 3, 4, 5, 6, 7, 10, 14, 21];
/** The switches that are on until the user turns them off. */
const ON_BY_DEFAULT: string[] = ['vibration', 'grouped_notifications'];
/** The switches the reminders depend on. */
const REMINDER_FLAGS: string[] = ['notification_only_favorites', 'additional_only_favorites',
  'grouped_notifications', 'angry_bird', 'additional_notification_separate', 'weekend_reminder', 'days_milestones'];

export class SettingsStore {
  private static instance: SettingsStore | null = null;
  private prefs: preferences.Preferences | null = null;
  private context: common.Context | null = null;
  private replan: () => void = () => {
  };

  static getInstance(): SettingsStore {
    if (SettingsStore.instance === null) {
      SettingsStore.instance = new SettingsStore();
    }
    return SettingsStore.instance;
  }

  /** Opens the preferences file. Awaited once by the entry ability; a second call does nothing. */
  async init(context: common.Context): Promise<void> {
    if (this.prefs !== null) {
      return;
    }
    try {
      this.prefs = preferences.getPreferencesSync(context, { name: PREFS_NAME });
      this.context = context;
      this.syncDisplay();
      applyTheme(context, this.getChoice('theme_color'), true);
    } catch (e) {
      hilog.error(0x0001, TAG, 'init failed: %{public}s', JSON.stringify(e));
    }
  }

  /** What to call when a setting of the reminders changes (the EventStore re-plans them). */
  onRemindersChanged(replan: () => void): void {
    this.replan = replan;
  }

  /** Plans the reminders again (after the user let the app notify). */
  requestReplan(): void {
    this.replan();
  }

  /** The value of a list setting ('theme_color': system | dark | light), its default when never set. */
  getChoice(key: string): string {
    const fallback = 'system';
    if (this.prefs === null) {
      return fallback;
    }
    return this.prefs.getSync(key, fallback) as string;
  }

  /** Stores a list setting and applies it at once (the theme). */
  async setChoice(key: string, value: string): Promise<void> {
    const prefs = this.prefs;
    if (prefs === null) {
      throw new Error('SettingsStore not initialised');
    }
    prefs.putSync(key, value);
    await prefs.flush();
    if (key === 'theme_color' && this.context !== null) {
      applyTheme(this.context, value, false);
    }
  }

  /** The switch under key (the original's preference key), or its default. */
  getFlag(key: string): boolean {
    const fallback = ON_BY_DEFAULT.indexOf(key) >= 0;
    if (this.prefs === null) {
      return fallback;
    }
    return this.prefs.getSync(key, fallback) as boolean;
  }

  /** Saves the switch, and re-plans the reminders when it is one of theirs. */
  async setFlag(key: string, value: boolean): Promise<void> {
    const p = this.requirePrefs();
    try {
      p.putSync(key, value);
      await p.flush();
    } catch (e) {
      hilog.error(0x0001, TAG, 'flag not saved: %{public}s', JSON.stringify(e));
      throw e as Error;
    }
    this.syncDisplay();
    if (REMINDER_FLAGS.indexOf(key) >= 0) {
      this.replan();
    }
  }

  /** [hour, minute] of 'main' (default 8:00) or 'additional' (default: the main time). */
  getTime(which: string): number[] {
    const p = this.prefs;
    const hour = p === null ? 8 : p.getSync('notification_hour', 8) as number;
    const minute = p === null ? 0 : p.getSync('notification_minute', 0) as number;
    if (which !== 'additional' || p === null) {
      return [hour, minute];
    }
    return [p.getSync('additional_notification_hour', hour) as number,
      p.getSync('additional_notification_minute', minute) as number];
  }

  /** Saves the time and re-plans the reminders. */
  async setTime(which: string, hour: number, minute: number): Promise<void> {
    const p = this.requirePrefs();
    const prefix = which === 'additional' ? 'additional_notification' : 'notification';
    try {
      p.putSync(`${prefix}_hour`, Math.max(0, Math.min(23, Math.floor(hour))));
      p.putSync(`${prefix}_minute`, Math.max(0, Math.min(59, Math.floor(minute))));
      await p.flush();
    } catch (e) {
      hilog.error(0x0001, TAG, 'time not saved: %{public}s', JSON.stringify(e));
      throw e as Error;
    }
    this.replan();
  }

  /** The days before an event an additional notification goes out, ascending; none by default. */
  getAdditionalDays(): number[] {
    if (this.prefs === null) {
      return [];
    }
    try {
      const parsed: Object = JSON.parse(this.prefs.getSync(KEY_DAYS, '[]') as string) as Object;
      if (!Array.isArray(parsed)) {
        return [];
      }
      return (parsed as number[]).filter((d: number) => ADDITIONAL_DAYS.indexOf(d) >= 0)
        .sort((a: number, b: number) => a - b);
    } catch (e) {
      return [];
    }
  }

  /** Saves them and re-plans the reminders. */
  async setAdditionalDays(days: number[]): Promise<void> {
    const p = this.requirePrefs();
    const clean = ADDITIONAL_DAYS.filter((d: number) => days.indexOf(d) >= 0);
    try {
      p.putSync(KEY_DAYS, JSON.stringify(clean));
      await p.flush();
    } catch (e) {
      hilog.error(0x0001, TAG, 'days not saved: %{public}s', JSON.stringify(e));
      throw e as Error;
    }
    this.replan();
  }

  /** The settings of the reminders, for the planner. */
  reminderOptions(): ReminderOptions {
    const o = new ReminderOptions();
    o.additionalDays = this.getAdditionalDays();
    o.onlyFavorites = this.getFlag('notification_only_favorites');
    o.additionalOnlyFavorites = this.getFlag('additional_only_favorites');
    o.grouped = this.getFlag('grouped_notifications');
    o.angryBird = this.getFlag('angry_bird');
    o.weekend = this.getFlag('weekend_reminder');
    o.milestones = this.getFlag('days_milestones');
    const main = this.getTime('main');
    const extra = this.getFlag('additional_notification_separate') ? this.getTime('additional') : main;
    o.mainHour = main[0];
    o.mainMinute = main[1];
    o.additionalHour = extra[0];
    o.additionalMinute = extra[1];
    return o;
  }

  private syncDisplay(): void {
    DisplayPrefs.surnameFirst = this.getFlag('surname_first');
    DisplayPrefs.feb28 = this.getFlag('leap_year_feb28');
  }

  private requirePrefs(): preferences.Preferences {
    if (this.prefs === null) {
      throw new Error('SettingsStore: storage did not open');
    }
    return this.prefs;
  }
}
