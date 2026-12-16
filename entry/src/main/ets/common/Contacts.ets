// "Import events from contacts": the birthdays and anniversaries of the contacts the user picks in the system's
// contact picker. A normal app may not read the contacts by itself on OpenHarmony (READ_CONTACTS is for system
// apps), so the picker, which needs no permission, is the way in. With "Full names from contacts" the name keeps
// its prefix and middle name and the surname its suffix, as the original.
import { contact } from '@kit.ContactsKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Event } from '../model/Event';
import { EventStore } from '../model/EventStore';
import { SettingsStore } from '../model/SettingsStore';
import { BackupResult } from './Backup';
import { Day } from './EventFormat';
import { ImportOutcome } from './Exchange';

const TAG = 'Contacts';
/** The year an event without one is stored with (its year does not matter). */
const NO_YEAR = 1970;

function join(parts: (string | undefined)[]): string {
  return parts.filter((p: string | undefined) => p !== undefined && p.trim() !== '')
    .map((p: string | undefined) => (p as string).trim()).join(' ');
}

/** "1990-12-20", "--12-20" (no year) or "19901220" as [year or 0, month, day]; null when it is none of them. */
export function parseContactDate(raw: string): number[] | null {
  const s = raw.trim();
  let m = s.match(/^(\d{4})-(\d{1,2})-(\d{1,2})/);
  if (m === null) {
    m = s.match(/^(\d{4})(\d{2})(\d{2})$/);
  }
  if (m !== null) {
    return [Number(m[1]), Number(m[2]), Number(m[3])];
  }
  const noYear = s.match(/^--(\d{1,2})-?(\d{1,2})$/);
  if (noYear !== null) {
    return [0, Number(noYear[1]), Number(noYear[2])];
  }
  return null;
}

/** The events of one picked contact. */
export function contactEvents(c: contact.Contact, fullNames: boolean): Event[] {
  const n = c.name;
  let name = '';
  let surname = '';
  if (n !== undefined) {
    name = fullNames ? join([n.namePrefix, n.givenName, n.middleName]) : join([n.givenName]);
    surname = fullNames ? join([n.familyName, n.nameSuffix]) : join([n.familyName]);
    if (name === '' && surname === '') {
      name = n.fullName ?? '';
    }
  }
  const out: Event[] = [];
  if (name.trim() === '' || c.events === undefined) {
    return out;
  }
  for (const ev of c.events) {
    let type = '';
    if (ev.labelId === contact.Event.EVENT_BIRTHDAY) {
      type = 'BIRTHDAY';
    } else if (ev.labelId === contact.Event.EVENT_ANNIVERSARY) {
      type = 'ANNIVERSARY';
    } else if (ev.labelId === contact.Event.EVENT_OTHER) {
      type = 'OTHER';
    }
    const ymd = type === '' ? null : parseContactDate(ev.eventDate);
    if (ymd === null) {
      continue;
    }
    const day = Day.parse(`${ymd[0] === 0 ? NO_YEAR : ymd[0]}-${ymd[1] < 10 ? '0' : ''}${ymd[1]}-${ymd[2] < 10 ? '0' : ''}${ymd[2]}`);
    if (day === null) {
      continue;
    }
    const e = new Event();
    e.type = type;
    e.name = name.substring(0, 30);
    e.surname = surname.substring(0, 30);
    e.originalDate = day.iso();
    e.yearMatter = ymd[0] !== 0;
    out.push(e);
  }
  return out;
}

/** Lets the user pick contacts, and adds their events (a duplicate follows "Replace on conflict"). */
export async function importFromContacts(): Promise<ImportOutcome> {
  const outcome = new ImportOutcome();
  let picked: contact.Contact[];
  try {
    picked = await contact.selectContacts({ isMultiSelect: true });
  } catch (e) {
    hilog.error(0x0001, TAG, 'picker failed: %{public}s', JSON.stringify(e));
    outcome.result = BackupResult.FAILED;
    return outcome;
  }
  if (picked.length === 0) {
    outcome.result = BackupResult.CANCELLED;
    return outcome;
  }
  const settings = SettingsStore.getInstance();
  const events: Event[] = [];
  picked.forEach((c: contact.Contact) => {
    contactEvents(c, settings.getFlag('contacts_full_name')).forEach((e: Event) => {
      events.push(e);
    });
  });
  if (events.length === 0) {
    outcome.result = BackupResult.NOTHING;
    return outcome;
  }
  try {
    outcome.count = await EventStore.getInstance().importEvents(events, settings.getFlag('replace_on_conflict'));
  } catch (e) {
    hilog.error(0x0001, TAG, 'import failed: %{public}s', JSON.stringify(e));
    outcome.result = BackupResult.FAILED;
  }
  return outcome;
}
