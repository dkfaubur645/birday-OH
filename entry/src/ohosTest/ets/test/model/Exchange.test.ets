import { describe, expect, it } from '@ohos/hypium';
import { Event } from '../../../../main/ets/model/Event';
import { Day } from '../../../../main/ets/common/EventFormat';
import { fromCsv, fromJson, toCsv, toJson } from '../../../../main/ets/common/Exchange';
import { parseContactDate } from '../../../../main/ets/common/Contacts';
import { daysLived, nextMilestone, nextUnbirthday } from '../../../../main/ets/common/Milestones';

function ev(name: string, surname: string, date: string, yearMatter: boolean = true): Event {
  const e = new Event();
  e.name = name;
  e.surname = surname;
  e.originalDate = date;
  e.yearMatter = yearMatter;
  return e;
}

export default function exchangeTest() {
  describe('Exchange', () => {
    it('csvRoundTrip', 0, () => {
      const a = ev('Anna', 'Rossi, jr', '1990-12-20');
      a.notes = 'likes, cake';
      const text = toCsv([a, ev('Marco', '', '1985-01-05', false)]);
      expect(text.split('\n')[0]).assertEqual('type, name, surname, yearMatter, date, notes');
      const back = fromCsv(text);
      expect(back.length).assertEqual(2);
      expect(back[0].surname).assertEqual('Rossi  jr');
      expect(back[0].notes).assertEqual('likes  cake');
      expect(back[1].yearMatter).assertFalse();
      expect(back[1].originalDate).assertEqual('1985-01-05');
    });

    it('csvColumnsByName', 0, () => {
      const back = fromCsv('date,first name,last name\n2000-02-29,Leo,Bianchi\nbad,Nobody,X\n');
      expect(back.length).assertEqual(1);
      expect(back[0].name).assertEqual('Leo');
      expect(back[0].surname).assertEqual('Bianchi');
      expect(back[0].type).assertEqual('BIRTHDAY');
    });

    it('jsonRoundTripAndInvalid', 0, () => {
      const a = ev('Anna', 'Rossi', '1990-12-20');
      a.favorite = true;
      const back = fromJson(toJson([a]));
      expect(back !== null && back.length === 1 && back[0].favorite).assertTrue();
      expect(fromJson('{"app":"x"}')).assertNull();
      expect(fromJson('not json')).assertNull();
    });

    it('contactDates', 0, () => {
      expect(JSON.stringify(parseContactDate('1990-12-20'))).assertEqual('[1990,12,20]');
      expect(JSON.stringify(parseContactDate('--03-07'))).assertEqual('[0,3,7]');
      expect(JSON.stringify(parseContactDate('19900105'))).assertEqual('[1990,1,5]');
      expect(parseContactDate('soon')).assertNull();
    });

    it('daysLivedAndMilestone', 0, () => {
      const today = new Day(2026, 12, 11);
      const a = ev('Anna', '', '2024-03-16');
      expect(daysLived(a, today)).assertEqual(1000);
      expect(nextMilestone(a, today)?.iso()).assertEqual('2026-12-11');
      expect(daysLived(ev('Marco', '', '1990-01-01', false), today)).assertEqual(-1);
    });

    it('nextUnbirthday', 0, () => {
      // 1990-03-13 was a Tuesday: the next Tuesday the 13th from 2026-12-11 is 2027-04-13.
      const next = nextUnbirthday(ev('Anna', '', '1990-03-13'), new Day(2026, 12, 11));
      expect(next?.iso()).assertEqual('2027-04-13');
    });
  });
}
