// The experimental "Days lived milestones" and "Unbirthdays" of the original, for birthdays with a known year:
// the days lived since the birth (every 1000 days is a milestone, celebrated like a birthday), and the next day
// that falls on the same day of the month and the same weekday as the birth (like Friday the 13th).
import { Event } from '../model/Event';
import { Day, originalDay } from './EventFormat';

/** How many months ahead the next unbirthday is looked for, as the original. */
const UNBIRTHDAY_SEARCH_MONTHS = 400;
export const MILESTONE_STEP = 1000;

function counts(e: Event, today: Day): boolean {
  return e.type === 'BIRTHDAY' && e.yearMatter && !today.isBefore(originalDay(e));
}

/** The days lived until today; -1 when it does not apply (no year, not a birthday, born in the future). */
export function daysLived(e: Event, today: Day = Day.today()): number {
  return counts(e, today) ? today.epochDay() - originalDay(e).epochDay() : -1;
}

/** The next unbirthday from today (today included), or null when there is none to show. */
export function nextUnbirthday(e: Event, today: Day = Day.today()): Day | null {
  if (!counts(e, today)) {
    return null;
  }
  const birth = originalDay(e);
  let year = today.year;
  let month = today.month;
  for (let i = 0; i < UNBIRTHDAY_SEARCH_MONTHS; i++) {
    if (Day.isValid(year, month, birth.day)) {
      const candidate = new Day(year, month, birth.day);
      if (!candidate.isBefore(today) && candidate.weekday() === birth.weekday()) {
        return candidate;
      }
    }
    month++;
    if (month > 12) {
      month = 1;
      year++;
    }
  }
  return null;
}

/** The next day lived that is a multiple of 1000 days, from today (today included); null when it does not apply. */
export function nextMilestone(e: Event, today: Day = Day.today()): Day | null {
  const lived = daysLived(e, today);
  if (lived < 0) {
    return null;
  }
  const next = Math.ceil(Math.max(lived, 1) / MILESTONE_STEP) * MILESTONE_STEP;
  return originalDay(e).plusDays(next);
}
