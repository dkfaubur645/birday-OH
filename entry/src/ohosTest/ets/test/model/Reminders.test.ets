import { abilityDelegatorRegistry } from '@kit.TestKit';
import { beforeAll, describe, expect, it } from '@ohos/hypium';
import { Event } from '../../../../main/ets/model/Event';
import { Day, DisplayPrefs, EventFormat, formatName, nextDate } from '../../../../main/ets/common/EventFormat';
import {
  formatEventList, planDay, planReminders, PlannedReminder, ReminderOptions, weekendReminderDay
} from '../../../../main/ets/common/Reminders';
import { BackupResult, parseBackup, serializeBackup } from '../../../../main/ets/common/Backup';

const delegator = abilityDelegatorRegistry.getAbilityDelegator();

function ev(name: string, surname: string, date: string, favorite: boolean = false, type: string = 'BIRTHDAY'): Event {
  const e = new Event();
  e.name = name;
  e.surname = surname;
  e.originalDate = date;
  e.favorite = favorite;
  e.type = type;
  return e;
}

function satSun(d: Day): boolean {
  return d.weekday() >= 6;
}

export default function remindersTest() {
  describe('Reminders', () => {
    beforeAll(() => {
      EventFormat.init(delegator.getAppContext());
      DisplayPrefs.surnameFirst = false;
      DisplayPrefs.feb28 = false;
    });

    it('notifiesOnTheDay', 0, () => {
      const o = new ReminderOptions();
      const day = new Day(2026, 12, 20);
      const plan = planDay([ev('Anna', 'Rossi', '1990-12-20')], day, o);
      expect(plan.length).assertEqual(1);
      expect(plan[0].title).assertEqual('Birday Reminder');
      expect(plan[0].content).assertEqual('Today\'s events are: Anna Rossi, 36 years. Have a great day!');
      expect(plan[0].hour).assertEqual(8);
    });

    it('groupsOrSplitsTheDay', 0, () => {
      const o = new ReminderOptions();
      const day = new Day(2026, 12, 20);
      const both = [ev('Anna', 'Rossi', '1990-12-20'), ev('Marco', 'Bianchi', '1985-12-20')];
      const grouped = planDay(both, day, o);
      expect(grouped.length).assertEqual(1);
      expect(grouped[0].content).assertEqual('Today\'s events are: Anna, 36 years, Marco, 41 years. ');
      o.grouped = false;
      const single = planDay(both, day, o);
      expect(single.length).assertEqual(2);
      expect(single[0].content).assertEqual('Anna Rossi, 36 years.');
    });

    it('additionalDaysBefore', 0, () => {
      const o = new ReminderOptions();
      o.additionalDays = [7];
      o.additionalHour = 9;
      const plan = planDay([ev('Anna', 'Rossi', '1990-12-20')], new Day(2026, 12, 13), o);
      expect(plan.length).assertEqual(1);
      expect(plan[0].upcoming).assertTrue();
      expect(plan[0].title).assertEqual('7 days left');
      expect(plan[0].content).assertEqual('Upcoming events! Anna Rossi, 36 years. ');
      expect(plan[0].hour).assertEqual(9);
    });

    it('favoritesOnly', 0, () => {
      const o = new ReminderOptions();
      o.onlyFavorites = true;
      const day = new Day(2026, 12, 20);
      expect(planDay([ev('Anna', '', '1990-12-20')], day, o).length).assertEqual(0);
      expect(planDay([ev('Anna', '', '1990-12-20', true)], day, o).length).assertEqual(1);
    });

    it('angryBirdShortText', 0, () => {
      const o = new ReminderOptions();
      o.angryBird = true;
      const plan = planDay([ev('Anna', 'Rossi', '1990-12-20')], new Day(2026, 12, 20), o);
      expect(plan[0].content).assertEqual('Anna Rossi, 36 years.');
    });

    it('weekendDay', 0, () => {
      // Sunday, December 20, 2026: reminded on Friday the 18th
      const friday = weekendReminderDay(new Day(2026, 12, 20), satSun) as Day;
      expect(friday.iso()).assertEqual('2026-12-18');
      expect(weekendReminderDay(new Day(2026, 12, 17), satSun) === null).assertTrue();
    });

    it('typesInTheList', 0, () => {
      const list = formatEventList([ev('Anna', '', '1990-12-20'), ev('Leo', '', '2010-12-20', false, 'ANNIVERSARY')],
        new Day(2026, 12, 20));
      expect(list).assertEqual('Anna, 36 years, Leo (Anniversary), 16 years');
    });

    it('planIsNearestFirstAndCapped', 0, () => {
      const o = new ReminderOptions();
      o.additionalDays = [1, 2, 3, 4, 5, 6, 7, 10, 14, 21];
      o.grouped = false;
      const events: Event[] = [];
      for (let m = 1; m <= 12; m++) {
        events.push(ev(`P${m}`, '', `1990-${m < 10 ? '0' : ''}${m}-15`));
      }
      const plan = planReminders(events, o, new Date(2026, 11, 11, 10, 0, 0));
      expect(plan.length).assertEqual(30);
      for (let i = 1; i < plan.length; i++) {
        expect(plan[i - 1].sortKey() <= plan[i].sortKey()).assertTrue();
      }
      expect(plan[0].day.iso() >= '2026-12-11').assertTrue();
    });

    it('todayAfterTheHourIsSkipped', 0, () => {
      const o = new ReminderOptions();
      const late = planReminders([ev('Anna', '', '1990-12-11')], o, new Date(2026, 11, 11, 10, 0, 0));
      expect(late.length > 0).assertTrue();
      expect((late[0] as PlannedReminder).day.iso()).assertEqual('2027-12-11');
      const early = planReminders([ev('Anna', '', '1990-12-11')], o, new Date(2026, 11, 11, 7, 0, 0));
      expect(early[0].day.iso()).assertEqual('2026-12-11');
    });
  });

  describe('Settings effects', () => {
    it('leapDay', 0, () => {
      const today = new Day(2027, 1, 10);
      DisplayPrefs.feb28 = false;
      expect(nextDate(new Day(2000, 2, 29), today).iso()).assertEqual('2027-03-01');
      DisplayPrefs.feb28 = true;
      expect(nextDate(new Day(2000, 2, 29), today).iso()).assertEqual('2027-02-28');
      DisplayPrefs.feb28 = false;
    });

    it('surnameFirst', 0, () => {
      DisplayPrefs.surnameFirst = true;
      expect(formatName(ev('Anna', 'Rossi', '1990-12-20'))).assertEqual('Rossi Anna');
      expect(formatName(ev('Anna', '', '1990-12-20'))).assertEqual('Anna');
      DisplayPrefs.surnameFirst = false;
      expect(formatName(ev('Anna', 'Rossi', '1990-12-20'))).assertEqual('Anna Rossi');
    });
  });

  describe('Backup', () => {
    it('roundTrip', 0, () => {
      const a = ev('Anna', 'Rossi', '1990-12-20', true);
      a.notes = 'Likes roses';
      const back = parseBackup(serializeBackup([a, ev('Leo', '', '2000-02-29', false, 'NAME_DAY')])) as Event[];
      expect(back.length).assertEqual(2);
      expect(back[0].name).assertEqual('Anna');
      expect(back[0].favorite).assertTrue();
      expect(back[0].notes).assertEqual('Likes roses');
      expect(back[1].type).assertEqual('NAME_DAY');
      expect(back[1].originalDate).assertEqual('2000-02-29');
    });

    it('rejectsOtherFiles', 0, () => {
      expect(parseBackup('not json') as BackupResult).assertEqual(BackupResult.INVALID);
      expect(parseBackup('{"events":[]}') as BackupResult).assertEqual(BackupResult.INVALID);
      expect(parseBackup('{"app":"Birday","version":99,"events":[]}') as BackupResult).assertEqual(BackupResult.NEWER);
    });

    it('skipsBrokenRows', 0, () => {
      const text = '{"app":"Birday","version":1,"events":[{"name":"","originalDate":"1990-01-01"},' +
        '{"name":"Ok","originalDate":"1990-13-01"},{"name":"Fine","originalDate":"1990-01-01","type":"WHAT"}]}';
      const back = parseBackup(text) as Event[];
      expect(back.length).assertEqual(1);
      expect(back[0].type).assertEqual('BIRTHDAY');
      expect(back[0].yearMatter).assertTrue();
    });
  });
}
