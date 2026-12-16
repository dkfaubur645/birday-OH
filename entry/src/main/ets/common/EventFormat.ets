// The dates, ages, countdowns and signs of an event, as the original Birday computes and writes them.
// Every text a user reads comes from the string resources by name (the unit tests run in the test HAP, which
// numbers resources differently). Dates are plain calendar days: no time of day, no time zone.
import { common } from '@kit.AbilityKit';
import { i18n } from '@kit.LocalizationKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Event } from '../model/Event';

/**
 * The settings the texts and dates depend on, kept in step by the SettingsStore (so this file reads no storage).
 * feb28: a Feb 29 event falls on Feb 28 in a non-leap year (otherwise on March 1st, the original's default).
 */
export class DisplayPrefs {
  static surnameFirst: boolean = false;
  static feb28: boolean = false;
}

/** A calendar day. month is 1..12. */
export class Day {
  year: number;
  month: number;
  day: number;

  constructor(year: number, month: number, day: number) {
    this.year = year;
    this.month = month;
    this.day = day;
  }

  /** Days since 1970-01-01, for differences that ignore daylight saving. */
  epochDay(): number {
    return Math.round(Date.UTC(this.year, this.month - 1, this.day) / 86400000);
  }

  /** 1 = Monday … 7 = Sunday. */
  weekday(): number {
    const d = new Date(Date.UTC(this.year, this.month - 1, this.day)).getUTCDay();
    return d === 0 ? 7 : d;
  }

  iso(): string {
    return `${this.year}-${pad2(this.month)}-${pad2(this.day)}`;
  }

  isBefore(other: Day): boolean {
    return this.epochDay() < other.epochDay();
  }

  plusDays(n: number): Day {
    const date = new Date(Date.UTC(this.year, this.month - 1, this.day) + n * 86400000);
    return new Day(date.getUTCFullYear(), date.getUTCMonth() + 1, date.getUTCDate());
  }

  static today(): Day {
    const now = new Date();
    return new Day(now.getFullYear(), now.getMonth() + 1, now.getDate());
  }

  /** From yyyy-mm-dd; null for anything else. */
  static parse(iso: string): Day | null {
    const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(iso);
    if (m === null) {
      return null;
    }
    const y = Number(m[1]);
    const mo = Number(m[2]);
    const d = Number(m[3]);
    if (!Day.isValid(y, mo, d)) {
      return null;
    }
    return new Day(y, mo, d);
  }

  static isLeap(year: number): boolean {
    return (year % 4 === 0 && year % 100 !== 0) || year % 400 === 0;
  }

  static daysInMonth(year: number, month: number): number {
    const lengths: number[] = [31, Day.isLeap(year) ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    return lengths[month - 1];
  }

  static isValid(year: number, month: number, day: number): boolean {
    return year >= 1 && month >= 1 && month <= 12 && day >= 1 && day <= Day.daysInMonth(year, month);
  }
}

export function pad2(n: number): string {
  return n < 10 ? `0${n}` : `${n}`;
}

/** The types of event, in the order of the original's selector. */
export const EVENT_TYPES: string[] = ['BIRTHDAY', 'ANNIVERSARY', 'DEATH', 'NAME_DAY', 'OTHER'];

/** The same day of the month in another year; February 29 becomes February 28 in a common year, as java.time does. */
export function withYear(d: Day, year: number): Day {
  if (d.month === 2 && d.day === 29 && !Day.isLeap(year)) {
    return DisplayPrefs.feb28 ? new Day(year, 2, 28) : new Day(year, 3, 1);
  }
  return new Day(year, d.month, d.day);
}

/** The next occurrence of an event's day, today included. */
export function nextDate(original: Day, today: Day = Day.today()): Day {
  const thisYear = withYear(original, today.year);
  if (thisYear.isBefore(today)) {
    return withYear(original, today.year + 1);
  }
  return thisYear;
}

/** Days from today to the next occurrence (0 today). */
export function daysLeft(original: Day, today: Day = Day.today()): number {
  return nextDate(original, today).epochDay() - today.epochDay();
}

/** The age now: the years before the next occurrence, never below 0. */
export function yearsNow(original: Day, today: Day = Day.today()): number {
  const years = nextDate(original, today).year - original.year - 1;
  return years < 0 ? 0 : years;
}

/** The age at the next occurrence, never below 0. */
export function yearsNext(original: Day, today: Day = Day.today()): number {
  const years = nextDate(original, today).year - original.year;
  return years < 0 ? 0 : years;
}

/** 0 sagittarius … 11 scorpio, by the original's day boundaries. */
export function zodiacIndex(d: Day): number {
  const day = d.day;
  switch (d.month) {
    case 12: return day <= 21 ? 0 : 1;
    case 1: return day <= 20 ? 1 : 2;
    case 2: return day <= 18 ? 2 : 3;
    case 3: return day <= 20 ? 3 : 4;
    case 4: return day <= 20 ? 4 : 5;
    case 5: return day <= 20 ? 5 : 6;
    case 6: return day <= 21 ? 6 : 7;
    case 7: return day <= 22 ? 7 : 8;
    case 8: return day <= 23 ? 8 : 9;
    case 9: return day <= 22 ? 9 : 10;
    case 10: return day <= 22 ? 10 : 11;
    default: return day <= 22 ? 11 : 0;
  }
}

/** 0 rat … 11 pig: the animal of the Chinese lunar year the day falls in (a day before the lunar new year takes the year before). */
export function chineseIndex(d: Day): number {
  try {
    const cal = i18n.getCalendar('zh-Hans-CN', 'chinese');
    cal.setTime(new Date(d.year, d.month - 1, d.day, 12, 0, 0));
    const cycleYear = cal.get('year');
    return ((cycleYear - 1) % 12 + 12) % 12;
  } catch (e) {
    hilog.warn(0x0001, 'Format', 'chinese calendar failed: %{public}s', JSON.stringify(e));
    const fallback = (d.year - 4) % 12;
    return (fallback + 12) % 12;
  }
}

/** Texts of the events, from the string resources. init once with the ability's context. */
export class EventFormat {
  private static ctx: common.Context | null = null;

  static init(context: common.Context): void {
    EventFormat.ctx = context;
  }

  static str(name: string, ...args: (string | number)[]): string {
    const ctx = EventFormat.ctx;
    if (ctx === null) {
      return '';
    }
    try {
      if (args.length === 0) {
        return ctx.resourceManager.getStringByNameSync(name);
      }
      return ctx.resourceManager.getStringByNameSync(name, ...args);
    } catch (e) {
      hilog.error(0x0001, 'Format', 'missing string %{public}s: %{public}s', name, JSON.stringify(e));
      return '';
    }
  }

  static plural(name: string, n: number): string {
    const ctx = EventFormat.ctx;
    if (ctx === null) {
      return '';
    }
    try {
      return ctx.resourceManager.getIntPluralStringByNameSync(name, n, n);
    } catch (e) {
      hilog.error(0x0001, 'Format', 'missing plural %{public}s: %{public}s', name, JSON.stringify(e));
      return '';
    }
  }

  static monthName(month: number): string {
    return EventFormat.str(`month_${month}`);
  }

  /** "December 20, 1990" */
  static longDate(d: Day): string {
    return EventFormat.str('date_long', EventFormat.monthName(d.month), d.day, d.year);
  }

  /** "Thursday, December 20, 1990" */
  static fullDate(d: Day): string {
    return EventFormat.str('date_full', EventFormat.str(`weekday_${d.weekday()}`), EventFormat.monthName(d.month), d.day,
      d.year);
  }

  /** "December 20" */
  static monthDay(d: Day): string {
    return EventFormat.str('date_month_day', EventFormat.monthName(d.month), d.day);
  }

  /** "DECEMBER - 2026" */
  static monthHeader(d: Day): string {
    return EventFormat.str('month_header', EventFormat.monthName(d.month).toUpperCase(), d.year);
  }

  /** "9 days left", "Today!", "Tomorrow!" */
  static daysRemaining(days: number): string {
    if (days === 0) {
      return EventFormat.str('today');
    }
    if (days === 1) {
      return EventFormat.str('tomorrow');
    }
    if (days < 0) {
      return EventFormat.str('yesterday');
    }
    return EventFormat.plural('days_left', days);
  }

  static typeName(type: string): string {
    switch (type) {
      case 'BIRTHDAY': return EventFormat.str('birthday');
      case 'ANNIVERSARY': return EventFormat.str('anniversary');
      case 'DEATH': return EventFormat.str('death_anniversary');
      case 'NAME_DAY': return EventFormat.str('name_day');
      case 'OTHER': return EventFormat.str('other');
      default: return EventFormat.str('unknown');
    }
  }

  static zodiac(d: Day): string {
    return EventFormat.str(`zodiac_${zodiacIndex(d)}`);
  }

  static chinese(d: Day): string {
    return EventFormat.str(`chinese_${chineseIndex(d)}`);
  }
}

/** "Anna Rossi" ("Rossi Anna" with Surname first), or "Anna" without a surname. */
/** The events by name (by surname with Surname first), for Alphabetical order; the header of each row is the
 * first letter of that name, '?' when there is none, as the original. */
export function alphabetically(events: Event[]): Event[] {
  return events.slice().sort((a: Event, b: Event) => {
    const first = DisplayPrefs.surnameFirst ? a.surname.localeCompare(b.surname) : a.name.localeCompare(b.name);
    if (first !== 0) {
      return first;
    }
    return DisplayPrefs.surnameFirst ? a.name.localeCompare(b.name) : a.surname.localeCompare(b.surname);
  });
}

/** The letter header of a row in alphabetical order. */
export function letterHeader(e: Event): string {
  const key = DisplayPrefs.surnameFirst ? e.surname : e.name;
  return key.trim() === '' ? '?' : key.trim().charAt(0).toUpperCase();
}

export function formatName(e: Event): string {
  const surname = e.surname.trim();
  if (surname === '') {
    return e.name;
  }
  return DisplayPrefs.surnameFirst ? `${surname} ${e.name}` : `${e.name} ${surname}`;
}

/** The original date of the event, or today when it cannot be read. */
export function originalDay(e: Event): Day {
  return Day.parse(e.originalDate) ?? Day.today();
}

/** The second line of a row of the home list: "December 20, 1990 - 35▶36 years", or "June 15" without the year. */
export function rowDateLine(e: Event, today: Day = Day.today()): string {
  const d = originalDay(e);
  if (!e.yearMatter) {
    return EventFormat.monthDay(d);
  }
  return EventFormat.str('date_line', EventFormat.longDate(d), `${yearsNow(d, today)}`,
    EventFormat.plural('years', yearsNext(d, today)));
}

/** The countdown of a favorite: "-9", or "! !" on the day. */
export function countdownText(e: Event, today: Day = Day.today()): string {
  const days = daysLeft(originalDay(e), today);
  return days > 0 ? `-${days}` : EventFormat.str('exclamation');
}
