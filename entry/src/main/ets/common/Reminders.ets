// The notifications of the original's daily check (EventWorker), planned ahead as calendar reminders.
// Android wakes a worker every day at the notification hour and decides then what to send; OpenHarmony has no such
// worker for a normal app, so the same decision is taken now for each of the coming days, and each notification is
// published as a reminderAgentManager calendar reminder. The plan is redone whenever the events or the settings
// change, and when the app starts. The system keeps at most 30 reminders an app: the nearest are kept.
import { reminderAgentManager } from '@kit.BackgroundTasksKit';
import { notificationManager } from '@kit.NotificationKit';
import { i18n } from '@kit.LocalizationKit';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Event } from '../model/Event';
import { Day, daysLeft, EventFormat, formatName, nextDate, originalDay } from './EventFormat';
import { daysLived, MILESTONE_STEP } from './Milestones';

const TAG = 'Reminders';
/** The system's limit of reminders an app keeps. */
export const MAX_REMINDERS = 30;
/** How far ahead the plan looks. */
const HORIZON_DAYS = 400;

/** The settings the plan depends on, as the SettingsStore keeps them. */
export class ReminderOptions {
  additionalDays: number[] = [];
  onlyFavorites: boolean = false;
  additionalOnlyFavorites: boolean = false;
  grouped: boolean = true;
  angryBird: boolean = false;
  weekend: boolean = false;
  /** "Days lived milestones": every 1000 days lived is notified like a birthday. */
  milestones: boolean = false;
  mainHour: number = 8;
  mainMinute: number = 0;
  additionalHour: number = 8;
  additionalMinute: number = 0;
}

/** One notification, on a day at a time. */
export class PlannedReminder {
  day: Day;
  hour: number;
  minute: number;
  title: string;
  content: string;
  upcoming: boolean;

  constructor(day: Day, hour: number, minute: number, title: string, content: string, upcoming: boolean) {
    this.day = day;
    this.hour = hour;
    this.minute = minute;
    this.title = title;
    this.content = content;
    this.upcoming = upcoming;
  }

  sortKey(): number {
    return this.day.epochDay() * 1440 + this.hour * 60 + this.minute;
  }
}

/** Whether a day is a weekend day where the user is (the region's calendar; Saturday and Sunday without one). */
export function isWeekend(d: Day): boolean {
  try {
    const cal = i18n.getCalendar(i18n.System.getSystemLocale());
    return cal.isWeekend(new Date(d.year, d.month - 1, d.day, 12, 0, 0));
  } catch (e) {
    return d.weekday() >= 6;
  }
}

/** The last working day before the weekend an event falls on, or null when it is not on a weekend. */
export function weekendReminderDay(eventDay: Day, weekend: (d: Day) => boolean = isWeekend): Day | null {
  if (!weekend(eventDay)) {
    return null;
  }
  let day = eventDay.plusDays(-1);
  for (let i = 0; i < 7; i++) {
    if (!weekend(day)) {
      return day;
    }
    day = day.plusDays(-1);
  }
  return null;
}

/** "Anna Rossi, 36 years", or for several "Anna, 36 years, Marco (Anniversary), Luca, 49 years, others". */
export function formatEventList(events: Event[], on: Day): string {
  let out = '';
  events.forEach((e: Event, i: number) => {
    if (i > 3) {
      return;
    }
    if (i === 3) {
      out += `, ${EventFormat.str('event_others')}`;
      return;
    }
    if (i > 0) {
      out += ', ';
    }
    out += events.length === 1 ? formatName(e) : e.name;
    if (e.type !== 'BIRTHDAY') {
      out += ` (${EventFormat.typeName(e.type)})`;
    }
    if (e.yearMatter) {
      const years = nextDate(originalDay(e), on).year - originalDay(e).year;
      out += `, ${EventFormat.plural('years', Math.max(years, 0))}`;
    }
  });
  return out;
}

function mainText(list: string, count: number, angryBird: boolean, ungrouped: boolean): string {
  if (angryBird || ungrouped) {
    return `${list}.`;
  }
  const head = `${EventFormat.str('notification_description_part_1')}: ${list}. `;
  return count === 1 ? `${head}${EventFormat.str('notification_description_part_2')}` : head;
}

function upcomingText(list: string, angryBird: boolean): string {
  return angryBird ? `${list}.` : `${EventFormat.str('additional_notification_text')} ${list}. `;
}

/** What the original's daily check would send on one day, in its order: the upcoming ones, then today's. */
export function planDay(events: Event[], day: Day, o: ReminderOptions): PlannedReminder[] {
  const anticipated: Event[] = [];
  const actual: Event[] = [];
  for (const e of events) {
    const original = originalDay(e);
    const next = nextDate(original, day);
    const left = daysLeft(original, day);
    const weekendDay = o.weekend && left > 0 ? weekendReminderDay(next) : null;
    const upcoming = o.additionalDays.indexOf(left) >= 0 ||
      (weekendDay !== null && weekendDay.epochDay() === day.epochDay());
    if (upcoming && !(o.additionalOnlyFavorites && !e.favorite)) {
      anticipated.push(e);
    }
    if (left === 0 && !(o.onlyFavorites && !e.favorite)) {
      actual.push(e);
    }
  }
  const out: PlannedReminder[] = [];
  const upcomingOne = (list: Event[]): PlannedReminder => {
    const first = nextDate(originalDay(list[0]), day);
    return new PlannedReminder(day, o.additionalHour, o.additionalMinute,
      EventFormat.daysRemaining(first.epochDay() - day.epochDay()),
      upcomingText(formatEventList(list, first), o.angryBird), true);
  };
  if (o.grouped) {
    const byDate = new Map<number, Event[]>();
    for (const e of anticipated) {
      const key = nextDate(originalDay(e), day).epochDay();
      const list = byDate.get(key) ?? [];
      list.push(e);
      byDate.set(key, list);
    }
    byDate.forEach((list: Event[]) => {
      out.push(upcomingOne(list));
    });
    if (actual.length > 0) {
      out.push(new PlannedReminder(day, o.mainHour, o.mainMinute, EventFormat.str('notification_title'),
        mainText(formatEventList(actual, day), actual.length, o.angryBird, false), false));
    }
  } else {
    for (const e of anticipated) {
      out.push(upcomingOne([e]));
    }
    for (const e of actual) {
      out.push(new PlannedReminder(day, o.mainHour, o.mainMinute, EventFormat.str('notification_title'),
        mainText(formatEventList([e], day), 1, o.angryBird, true), false));
    }
  }
  if (o.milestones) {
    const reached = events.filter((e: Event) => {
      const lived = daysLived(e, day);
      return lived > 0 && lived % MILESTONE_STEP === 0 && !(o.onlyFavorites && !e.favorite);
    });
    if (reached.length > 0) {
      out.push(new PlannedReminder(day, o.mainHour, o.mainMinute, EventFormat.str('days_lived'),
        milestoneText(reached, day), false));
    }
  }
  return out;
}

/** "Anna Rossi, 10000 days", as the original's milestone list: at most three, then "and others". */
export function milestoneText(list: Event[], day: Day): string {
  const parts = list.slice(0, 3).map((e: Event) =>
    `${list.length === 1 ? formatName(e) : e.name}, ${EventFormat.plural('days_lived_count', daysLived(e, day))}`);
  let text = parts.join(', ');
  if (list.length > 3) {
    text += `, ${EventFormat.str('event_others')}`;
  }
  return text;
}

/**
 * The reminders from now on, nearest first, at most MAX_REMINDERS. A notification of today whose time has passed
 * is not planned (the original's check of today has already run).
 */
export function planReminders(events: Event[], o: ReminderOptions, now: Date = new Date()): PlannedReminder[] {
  const today = new Day(now.getFullYear(), now.getMonth() + 1, now.getDate());
  const nowKey = today.epochDay() * 1440 + now.getHours() * 60 + now.getMinutes();
  const out: PlannedReminder[] = [];
  for (let i = 0; i < HORIZON_DAYS && out.length < MAX_REMINDERS * 2; i++) {
    for (const r of planDay(events, today.plusDays(i), o)) {
      if (r.sortKey() > nowKey) {
        out.push(r);
      }
    }
  }
  out.sort((a: PlannedReminder, b: PlannedReminder) => a.sortKey() - b.sortKey());
  return out.slice(0, MAX_REMINDERS);
}

/** Publishes the plan, in place of the earlier one. */
export class ReminderScheduler {
  private static ctx: common.Context | null = null;
  private static running: Promise<void> = Promise.resolve();

  static init(context: common.Context): void {
    ReminderScheduler.ctx = context;
  }

  /** Re-plans; calls run one after the other, so an older plan never lands after a newer one. */
  static sync(events: Event[], o: ReminderOptions): Promise<void> {
    const copy = events.slice();
    ReminderScheduler.running = ReminderScheduler.running
      .then(() => ReminderScheduler.publish(copy, o))
      .catch((e: Error) => {
        hilog.error(0x0001, TAG, 'plan not published: %{public}s', JSON.stringify(e));
      });
    return ReminderScheduler.running;
  }

  /** The system's notification settings of the app, where its sound is chosen ("Notification sound"). */
  static async openSoundSettings(): Promise<void> {
    const ctx = ReminderScheduler.ctx;
    if (ctx !== null) {
      await notificationManager.openNotificationSettings(ctx as common.UIAbilityContext);
    }
  }

  /** Whether the user lets the app notify (no question asked). */
  static async canNotify(): Promise<boolean> {
    try {
      return await notificationManager.isNotificationEnabled();
    } catch (e) {
      return false;
    }
  }

  /** Whether the user lets the app notify; asks once when it does not. */
  static async askToNotify(): Promise<boolean> {
    const ctx = ReminderScheduler.ctx;
    if (ctx === null) {
      return false;
    }
    if (await notificationManager.isNotificationEnabled()) {
      return true;
    }
    await notificationManager.requestEnableNotification(ctx as common.UIAbilityContext);
    return notificationManager.isNotificationEnabled();
  }

  private static async publish(events: Event[], o: ReminderOptions): Promise<void> {
    const ctx = ReminderScheduler.ctx;
    if (ctx === null) {
      return;
    }
    await reminderAgentManager.cancelAllReminders();
    const plan = planReminders(events, o);
    for (const r of plan) {
      const request: reminderAgentManager.ReminderRequestCalendar = {
        reminderType: reminderAgentManager.ReminderType.REMINDER_TYPE_CALENDAR,
        dateTime: { year: r.day.year, month: r.day.month, day: r.day.day, hour: r.hour, minute: r.minute },
        title: r.title,
        content: r.content,
        expiredContent: r.content,
        tapDismissed: !o.angryBird,
        slotType: notificationManager.SlotType.SOCIAL_COMMUNICATION,
        wantAgent: { pkgName: ctx.applicationInfo.name, abilityName: 'EntryAbility' },
        // As the original, only an angry bird's notification has a button, and only the button dismisses it
        actionButton: o.angryBird ?
          [{ title: EventFormat.str('dismiss'), type: reminderAgentManager.ActionButtonType.ACTION_BUTTON_TYPE_CLOSE }] : []
      };
      await reminderAgentManager.publishReminder(request);
    }
    hilog.info(0x0001, TAG, 'published %{public}d reminder(s)', plan.length);
  }
}
