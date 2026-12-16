import { abilityDelegatorRegistry } from '@kit.TestKit';
import { common } from '@kit.AbilityKit';
import { afterEach, beforeAll, describe, expect, it } from '@ohos/hypium';
import { EventStore } from '../../../../main/ets/model/EventStore';
import { Event } from '../../../../main/ets/model/Event';
import {
  chineseIndex, Day, daysLeft, EventFormat, nextDate, yearsNext, yearsNow, zodiacIndex
} from '../../../../main/ets/common/EventFormat';
import { formatDateDigits, parseDateField } from '../../../../main/ets/common/InsertEventSheet';

const delegator = abilityDelegatorRegistry.getAbilityDelegator();

export default function eventStoreTest() {
  describe('EventStore', () => {
    const store: EventStore = EventStore.getInstance();
    let added: number[] = [];
    let context: common.Context;

    beforeAll(async () => {
      context = delegator.getAppContext();
      await store.init(context);
    });

    afterEach(async () => {
      for (const id of added) {
        await store.remove(id);
      }
      store.clearLastDeleted();
      added = [];
    });

    it('addsAndReadsBack', 0, async () => {
      const ev = await store.add('BIRTHDAY', '  TestAnna ', 'TestRossi', '1990-12-20', true);
      added.push(ev.id);
      const back = await store.getById(ev.id);
      expect(back === null).assertFalse();
      expect((back as Event).name).assertEqual('TestAnna');
      expect((back as Event).surname).assertEqual('TestRossi');
      expect((back as Event).originalDate).assertEqual('1990-12-20');
      expect((back as Event).yearMatter).assertTrue();
      expect((back as Event).favorite).assertFalse();
    });

    it('unknownIdIsNull', 0, async () => {
      const back = await store.getById(987654321);
      expect(back === null).assertTrue();
    });

    it('sameNameAndDateReplaces', 0, async () => {
      const a = await store.add('BIRTHDAY', 'TestDup', '', '2000-01-01', true);
      added.push(a.id);
      const b = await store.add('ANNIVERSARY', 'TestDup', '', '2000-01-01', true);
      expect(b.id).assertEqual(a.id);
      const all = await store.search('TestDup', '');
      expect(all.length).assertEqual(1);
      expect(all[0].type).assertEqual('ANNIVERSARY');
    });

    it('updatesName', 0, async () => {
      const ev = await store.add('BIRTHDAY', 'TestLuca', 'Verdi', '1978-03-02', true);
      added.push(ev.id);
      ev.name = 'TestLuke';
      await store.update(ev);
      const back = await store.getById(ev.id);
      expect((back as Event).name).assertEqual('TestLuke');
    });

    it('removesAndUndoes', 0, async () => {
      const ev = await store.add('BIRTHDAY', 'TestGone', '', '1985-12-15', true);
      added.push(ev.id);
      await store.remove(ev.id);
      expect((await store.getById(ev.id)) === null).assertTrue();
      expect((store.lastDeleted() as Event).id).assertEqual(ev.id);
      await store.undoDelete();
      expect((await store.getById(ev.id)) === null).assertFalse();
      expect(store.lastDeleted() === null).assertTrue();
    });

    it('favoritesAndNotes', 0, async () => {
      const ev = await store.add('BIRTHDAY', 'TestFav', '', '2015-01-09', true);
      added.push(ev.id);
      await store.setFavorite(ev.id, true);
      await store.setNotes(ev.id, 'Likes roses');
      const favs = await store.favorites();
      const mine = favs.filter((e: Event) => e.id === ev.id);
      expect(mine.length).assertEqual(1);
      expect(mine[0].notes).assertEqual('Likes roses');
    });

    it('searchesByTextAndType', 0, async () => {
      const a = await store.add('BIRTHDAY', 'TestZed', 'Alpha', '2001-07-14', true);
      const b = await store.add('NAME_DAY', 'TestZed', 'Beta', '2000-04-25', true);
      added.push(a.id, b.id);
      expect((await store.search('testzed', '')).length).assertEqual(2);
      expect((await store.search('zed alp', '')).length).assertEqual(1);
      const days = await store.search('TestZed', 'NAME_DAY');
      expect(days.length).assertEqual(1);
      expect(days[0].surname).assertEqual('Beta');
    });

    it('survivesANewStore', 0, async () => {
      const ev = await store.add('OTHER', 'TestKept', '', '1962-10-30', false);
      added.push(ev.id);
      const fresh = new EventStore();
      await fresh.init(context);
      const back = await fresh.getById(ev.id);
      expect(back === null).assertFalse();
      expect((back as Event).type).assertEqual('OTHER');
      expect((back as Event).yearMatter).assertFalse();
    });

    it('listsByNextOccurrence', 0, async () => {
      const today = Day.today();
      const soon = today.plusDays(1);
      const later = today.plusDays(40);
      const a = await store.add('BIRTHDAY', 'TestLater', '', `1990-${later.iso().substring(5)}`, true);
      const b = await store.add('BIRTHDAY', 'TestSoon', '', `1990-${soon.iso().substring(5)}`, true);
      added.push(a.id, b.id);
      const mine = (await store.search('Test', '')).filter((e: Event) => e.name === 'TestLater' || e.name === 'TestSoon');
      expect(mine[0].name).assertEqual('TestSoon');
      expect(mine[1].name).assertEqual('TestLater');
    });
  });

  describe('EventFormat', () => {
    it('nextDateAndAges', 0, () => {
      const today = new Day(2026, 12, 11);
      const anna = new Day(1990, 12, 20);
      expect(nextDate(anna, today).iso()).assertEqual('2026-12-20');
      expect(daysLeft(anna, today)).assertEqual(9);
      expect(yearsNow(anna, today)).assertEqual(35);
      expect(yearsNext(anna, today)).assertEqual(36);
      const luca = new Day(1978, 3, 2);
      expect(nextDate(luca, today).iso()).assertEqual('2027-03-02');
      expect(yearsNow(luca, today)).assertEqual(48);
      expect(daysLeft(new Day(2000, 12, 11), today)).assertEqual(0);
    });

    it('leapDayInACommonYear', 0, () => {
      const today = new Day(2027, 1, 10);
      // The original's default: a Feb 29 event falls on March 1st in a non-leap year
      expect(nextDate(new Day(2000, 2, 29), today).iso()).assertEqual('2027-03-01');
    });

    it('zodiacBoundaries', 0, () => {
      expect(zodiacIndex(new Day(1990, 12, 20))).assertEqual(0);
      expect(zodiacIndex(new Day(1990, 12, 22))).assertEqual(1);
      expect(zodiacIndex(new Day(1990, 3, 21))).assertEqual(4);
      expect(zodiacIndex(new Day(1990, 11, 22))).assertEqual(11);
    });

    it('chineseByLunarYear', 0, () => {
      expect(chineseIndex(new Day(1990, 12, 20))).assertEqual(6);
      expect(chineseIndex(new Day(2015, 1, 9))).assertEqual(6);
      expect(chineseIndex(new Day(2015, 3, 1))).assertEqual(7);
    });

    it('weekdayAndTexts', 0, () => {
      EventFormat.init(delegator.getAppContext());
      expect(new Day(1990, 12, 20).weekday()).assertEqual(4);
      expect(EventFormat.fullDate(new Day(1990, 12, 20))).assertEqual('Thursday, December 20, 1990');
      expect(EventFormat.longDate(new Day(1990, 12, 20))).assertEqual('December 20, 1990');
      expect(EventFormat.monthHeader(new Day(2026, 12, 20))).assertEqual('DECEMBER - 2026');
      expect(EventFormat.daysRemaining(9)).assertEqual('9 days left');
      expect(EventFormat.daysRemaining(0)).assertEqual('Today!');
    });

    it('dateField', 0, () => {
      expect(formatDateDigits('12201990')).assertEqual('12/20/1990');
      expect(formatDateDigits('122')).assertEqual('12/2');
      expect((parseDateField('12/20/1990') as Day).iso()).assertEqual('1990-12-20');
      expect(parseDateField('02/30/1990') === null).assertTrue();
      expect(parseDateField('12/20') === null).assertTrue();
    });
  });
}
