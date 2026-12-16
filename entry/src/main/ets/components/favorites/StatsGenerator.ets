// The statistics of the events, as the original's StatsGenerator writes them (the highlighting of the values
// is left out: the texts are plain). Pure functions over the events; every text comes from the string
// resources by name. Birthdays are what the stats are about; only the type recap looks at the other types.
import { Day, EventFormat, originalDay, yearsNext, yearsNow, zodiacIndex } from '../../common/EventFormat';
import { Event } from '../../model/Event';

/** How many times generateRandomStat() rolls again before it admits these events give no stat. */
const MAX_RANDOM_STAT_ATTEMPTS = 24;
/** The upcoming birthdays worth a mention: 1, 10, 18, 20, 30, 40 … */
const SPECIAL_AGES: number[] = [1, 10, 18, 20, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120, 130];

function ofType(events: Event[], type: string): Event[] {
  return events.filter((e: Event) => e.type === type);
}

function years(amount: number): string {
  return EventFormat.plural('years', amount);
}

/** The key that occurs most often; blank when two keys share the top (or there is none). */
function mostCommon(keys: string[]): string {
  const counts = new Map<string, number>();
  keys.forEach((key: string) => {
    counts.set(key, (counts.get(key) ?? 0) + 1);
  });
  let maxValue = 0;
  let result = '';
  counts.forEach((count: number, key: string) => {
    if (count > maxValue) {
      maxValue = count;
      result = key;
    }
  });
  let top = 0;
  counts.forEach((count: number) => {
    if (count === maxValue) {
      top++;
    }
  });
  return top > 1 ? '' : result;
}

/** The age range of the original: the difference of calendar years rounded down to the decade (40 for 40 to 49). */
function ageRange(d: Day): number {
  return Math.trunc((Day.today().year - d.year) / 10) * 10;
}

function withYear(birthdays: Event[]): Event[] {
  return birthdays.filter((e: Event) => e.yearMatter);
}

function ageAverage(birthdays: Event[]): string {
  const ages = new Map<string, number>();
  withYear(birthdays).forEach((e: Event) => {
    ages.set(e.name, yearsNow(originalDay(e)));
  });
  let sum = 0;
  ages.forEach((age: number) => {
    sum += age;
  });
  const average = ages.size === 0 ? 0 : Math.trunc(sum / ages.size);
  return EventFormat.str('age_average', years(average));
}

function oldestPerson(birthdays: Event[]): string {
  const today = Day.today();
  let oldestDate = today;
  let oldestName = '';
  let oldestAge = 0;
  birthdays.forEach((e: Event) => {
    const d = originalDay(e);
    if (oldestDate.epochDay() > d.epochDay() && e.yearMatter && d.isBefore(today)) {
      oldestName = e.name;
      oldestDate = d;
      oldestAge = yearsNow(d);
    }
  });
  if (oldestName.trim() === '') {
    return '';
  }
  return `${EventFormat.str('oldest_person', oldestName)}, ${years(oldestAge)}`;
}

/** The whole months between a day and today, within the year (java.time Period.months). */
function monthsSince(d: Day): number {
  const today = Day.today();
  let months = (today.year - d.year) * 12 + (today.month - d.month);
  if (today.day < d.day) {
    months--;
  }
  return ((months % 12) + 12) % 12;
}

function youngestPerson(birthdays: Event[]): string {
  const today = Day.today();
  let youngestDate = new Day(0, 1, 1);
  let youngestName = '';
  let youngestAge = 0;
  birthdays.forEach((e: Event) => {
    const d = originalDay(e);
    if (youngestDate.epochDay() < d.epochDay() && e.yearMatter && d.isBefore(today)) {
      youngestName = e.name;
      youngestDate = d;
      youngestAge = yearsNow(d);
    }
  });
  if (youngestName.trim() === '') {
    return '';
  }
  const common = EventFormat.str('youngest_person', youngestName);
  if (youngestAge === 0) {
    return `${common}, ${EventFormat.plural('months', monthsSince(youngestDate))}`;
  }
  return `${common}, ${years(youngestAge)}`;
}

function mostCommonMonth(birthdays: Event[]): string {
  const common = mostCommon(birthdays.map((e: Event) => EventFormat.monthName(originalDay(e).month)));
  return common === '' ? '' : EventFormat.str('most_common_month', common);
}

function mostCommonAgeRange(birthdays: Event[]): string {
  const common = mostCommon(withYear(birthdays).map((e: Event) => `${ageRange(originalDay(e))}`));
  return common === '' ? '' : EventFormat.str('most_common_age_range', common, `${Number(common) + 10}`);
}

function mostCommonDecade(birthdays: Event[]): string {
  const common = mostCommon(withYear(birthdays).map((e: Event) => `${Math.trunc(originalDay(e).year / 10) * 10}`));
  return common === '' ? '' : EventFormat.str('most_common_decade', common);
}

function weekdayName(d: Day): string {
  return EventFormat.str(`weekday_${d.weekday()}`);
}

function mostCommonDayOfWeek(birthdays: Event[]): string {
  const common = mostCommon(withYear(birthdays).map((e: Event) => weekdayName(originalDay(e))));
  return common === '' ? '' : EventFormat.str('most_common_day_of_week', common);
}

/** A person whose next birthday is an age worth celebrating, picked at random. */
function specialAges(birthdays: Event[]): string {
  const persons = new Map<string, number>();
  withYear(birthdays).forEach((e: Event) => {
    const nextAge = yearsNext(originalDay(e));
    if (SPECIAL_AGES.indexOf(nextAge) >= 0) {
      persons.set(e.name, nextAge);
    }
  });
  if (persons.size === 0) {
    return '';
  }
  const names: string[] = Array.from(persons.keys());
  const chosen = names[Math.floor(Math.random() * names.length)];
  return `${EventFormat.str('special_ages', chosen)}, ${years(persons.get(chosen) ?? 0)}`;
}

function zodiacSign(person: Event): string {
  return EventFormat.str('random_zodiac_sign', person.name, EventFormat.zodiac(originalDay(person)));
}

function mostCommonZodiacSign(birthdays: Event[]): string {
  const counts = new Map<number, number>();
  birthdays.forEach((e: Event) => {
    const sign = zodiacIndex(originalDay(e));
    counts.set(sign, (counts.get(sign) ?? 0) + 1);
  });
  let maxValue = 0;
  counts.forEach((count: number) => {
    maxValue = Math.max(maxValue, count);
  });
  let winners = 0;
  let winner = -1;
  counts.forEach((count: number, sign: number) => {
    if (count === maxValue) {
      winners++;
      winner = sign;
    }
  });
  if (winners !== 1) {
    return '';
  }
  return EventFormat.str('most_common_zodiac_sign', EventFormat.str(`zodiac_${winner}`));
}

function mostCommonChineseSign(birthdays: Event[]): string {
  const common = mostCommon(birthdays.map((e: Event) => EventFormat.chinese(originalDay(e))));
  return common === '' ? '' : EventFormat.str('most_common_chinese_sign', common);
}

function dayOfWeek(person: Event): string {
  if (!person.yearMatter) {
    return '';
  }
  return EventFormat.str('random_day_of_week', person.name, weekdayName(originalDay(person)));
}

function chineseSign(person: Event): string {
  if (!person.yearMatter) {
    return '';
  }
  return EventFormat.str('random_chinese_year', person.name, EventFormat.chinese(originalDay(person)));
}

function leapYearTotal(birthdays: Event[]): string {
  const total = withYear(birthdays).filter((e: Event) => Day.isLeap(originalDay(e).year)).length;
  return EventFormat.plural('leap_year_total', total);
}

/** The number of events of each type, or nothing when there are only birthdays. */
function eventTypesNumbers(events: Event[]): string {
  const others = events.filter((e: Event) => e.type !== 'BIRTHDAY');
  if (others.length === 0) {
    return '';
  }
  const parts: string[] = [];
  const types: string[] = ['BIRTHDAY', 'ANNIVERSARY', 'DEATH', 'NAME_DAY', 'OTHER'];
  types.forEach((type: string) => {
    const amount = ofType(events, type).length;
    if (type === 'BIRTHDAY' || amount > 0) {
      parts.push(`${EventFormat.typeName(type)}: ${amount}`);
    }
  });
  return parts.join(', ');
}

/** One stat at random, rolled again while it comes out blank; blank when there is no birthday or no stat. */
export function generateRandomStat(events: Event[], astrologyDisabled: boolean): string {
  const birthdays = ofType(events, 'BIRTHDAY');
  if (birthdays.length === 0) {
    return '';
  }
  const person = birthdays[Math.floor(Math.random() * birthdays.length)];
  let response = '';
  let attempts = 0;
  while (response.trim() === '' && attempts < MAX_RANDOM_STAT_ATTEMPTS) {
    attempts++;
    switch (Math.floor(Math.random() * 12)) {
      case 1:
        response = ageAverage(birthdays);
        break;
      case 2:
        response = mostCommonMonth(birthdays);
        break;
      case 3:
        response = mostCommonDecade(birthdays);
        break;
      case 4:
        response = mostCommonAgeRange(birthdays);
        break;
      case 5:
        response = specialAges(birthdays);
        break;
      case 6:
        response = leapYearTotal(birthdays);
        break;
      case 7:
        response = astrologyDisabled ? dayOfWeek(person) : mostCommonZodiacSign(birthdays);
        break;
      case 8:
        response = mostCommonDayOfWeek(birthdays);
        break;
      case 9:
        response = dayOfWeek(person);
        break;
      case 10:
        response = astrologyDisabled ? dayOfWeek(person) : zodiacSign(person);
        break;
      case 11:
        response = astrologyDisabled ? dayOfWeek(person) : chineseSign(person);
        break;
      default:
        response = ageAverage(birthdays);
        break;
    }
  }
  return response;
}

/** The summary of the cumulative stats, one line each, in the original's order; a line with nothing to say is left out. */
export function generateFullStats(events: Event[], astrologyDisabled: boolean): string[] {
  const birthdays = ofType(events, 'BIRTHDAY');
  const lines: string[] = [];
  if (birthdays.length > 0) {
    lines.push(ageAverage(birthdays));
    lines.push(oldestPerson(birthdays));
    lines.push(youngestPerson(birthdays));
    lines.push(mostCommonAgeRange(birthdays));
    lines.push(mostCommonDayOfWeek(birthdays));
    lines.push(mostCommonDecade(birthdays));
    lines.push(mostCommonMonth(birthdays));
    lines.push(leapYearTotal(birthdays));
    if (!astrologyDisabled) {
      lines.push(mostCommonZodiacSign(birthdays));
      lines.push(mostCommonChineseSign(birthdays));
    }
  }
  lines.push(eventTypesNumbers(events));
  return lines.filter((line: string) => line.trim() !== '');
}
