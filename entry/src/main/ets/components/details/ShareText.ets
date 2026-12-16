// The text of the share panel: the original's formatTextPreview (multiline, name first).
import { EventFormat, formatName, originalDay } from '../../common/EventFormat';
import { Event as BirdayEvent } from '../../model/Event';
import { EventStore } from '../../model/EventStore';

function typeEmoji(type: string): string {
  switch (type) {
    case 'ANNIVERSARY': return '\u{1F495}';
    case 'DEATH': return '\u{1FAA6}';
    case 'NAME_DAY': return '\u{1F607}';
    case 'OTHER': return '\u{1F7E2}';
    default: return '\u{1F973}';
  }
}

/** "Birday Reminder", the name with its type, the next date and, when the year matters, the original date. */
export function shareText(e: BirdayEvent): string {
  const original = e.yearMatter ? EventFormat.str('share_text_original', EventFormat.fullDate(originalDay(e))) : '';
  return EventFormat.str('share_text_multiline', typeEmoji(e.type), formatName(e), EventFormat.typeName(e.type),
    EventFormat.fullDate(EventStore.nextOf(e)), original);
}
